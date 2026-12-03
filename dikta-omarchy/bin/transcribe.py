#!/usr/bin/env python3
"""Transcribe a mono 16 kHz PCM recording with Parakeet Ultra on the CPU."""
import json
import os
from pathlib import Path
import select
import sys
import time
import wave

timing = {"failure_stage": "audio"}

def elapsed_ms(start):
    return (time.perf_counter_ns() - start) / 1_000_000


def model_files():
    timing["failure_stage"] = "model_files"
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    model = data_home / "dikta/models/parakeet-ultra-int8"
    files = [model / name for name in (
        "encoder.int8.onnx", "decoder.int8.onnx", "joiner.int8.onnx", "tokens.txt"
    )]
    missing = [str(path) for path in files if not path.is_file()]
    if missing:
        raise RuntimeError("Parakeet Ultra model is missing: " + ", ".join(missing))
    return files


def load_audio(path):
    import numpy as np

    timing["failure_stage"] = "audio"
    with wave.open(path, "rb") as audio:
        if (audio.getnchannels(), audio.getsampwidth(), audio.getframerate()) != (1, 2, 16000):
            raise ValueError("Recording must be mono 16-bit PCM at 16 kHz")
        return np.frombuffer(audio.readframes(audio.getnframes()), dtype="<i2").astype(np.float32) / 32768.0


def load_recognizer(files):
    timing["failure_stage"] = "model_init"
    started = time.perf_counter_ns()
    try:
        import numpy  # Check both runtime dependencies during worker initialization.
        import sherpa_onnx

        return sherpa_onnx.OfflineRecognizer.from_transducer(
            *(str(path) for path in files), num_threads=min(4, os.cpu_count() or 1),
            sample_rate=16000, feature_dim=128, model_type="nemo_transducer",
            provider="cpu", decoding_method="greedy_search",
        )
    finally:
        timing["model_init_ms"] = elapsed_ms(started)


def transcribe(recognizer, samples):
    timing["failure_stage"] = "decode"
    started = time.perf_counter_ns()
    try:
        return decode(recognizer, samples)
    finally:
        timing["decode_ms"] = elapsed_ms(started)


def main():
    if len(sys.argv) not in (2, 3):
        raise ValueError("Usage: dikta-transcribe recording.wav [timing.json]")
    files = model_files()
    samples = load_audio(sys.argv[1])
    if not samples.size:
        return
    recognizer = load_recognizer(files)
    print(transcribe(recognizer, samples))
    timing.pop("failure_stage", None)


CHUNK = 25 * 16000


def chunk_end(samples):
    """End of the first chunk; it depends only on the first CHUNK samples."""
    import numpy as np

    if len(samples) <= CHUNK:
        return len(samples)
    # Cut at the quietest 100 ms in the final three seconds of a chunk.
    rms = np.mean(samples[CHUNK - 3 * 16000:CHUNK].reshape(-1, 1600) ** 2, axis=1)
    return CHUNK - 3 * 16000 + (int(np.argmin(rms)) + 1) * 1600


def decode_chunks(recognizer, samples, parts, final):
    """Decode chunks into parts; unless final, keep audio that may still grow. Returns the rest."""
    while len(samples) > (0 if final else CHUNK):
        end = chunk_end(samples)
        stream = recognizer.create_stream()
        stream.accept_waveform(16000, samples[:end])
        recognizer.decode_stream(stream)
        text = stream.result.text.strip()
        if text:
            parts.append(text)
        samples = samples[end:]
    return samples


def decode(recognizer, samples):
    parts = []
    decode_chunks(recognizer, samples, parts, final=True)
    return " ".join(parts)


class LiveSession:
    """Decodes complete chunks of a raw s16le 16 kHz mono file while it is still being recorded."""

    def __init__(self, path):
        import numpy as np

        self.path = path
        self.file = None
        self.tail = b""
        self.pending = np.zeros(0, dtype=np.float32)
        self.parts = []
        self.error = None
        self.live_decode_ms = 0.0

    def read(self):
        import numpy as np

        timing["failure_stage"] = "audio"
        if self.file is None:
            self.file = open(self.path, "rb")
        data = self.tail + self.file.read()
        usable = len(data) - len(data) % 2
        self.tail = data[usable:]
        if usable:
            samples = np.frombuffer(data[:usable], dtype="<i2").astype(np.float32) / 32768.0
            self.pending = np.concatenate((self.pending, samples))

    def step(self, recognizer):
        """Decode what is complete so far; errors are kept for the finish reply."""
        if self.error:
            return
        started = time.perf_counter_ns()
        try:
            if self.file is None and not os.path.exists(self.path):
                return  # ffmpeg has not created it yet
            self.read()
            timing["failure_stage"] = "decode"
            self.pending = decode_chunks(recognizer, self.pending, self.parts, final=False)
        except Exception as exc:
            self.error = (str(exc), timing["failure_stage"])
        finally:
            self.live_decode_ms += elapsed_ms(started)

    def finish(self, recognizer):
        if self.error:
            timing["failure_stage"] = self.error[1]
            raise RuntimeError(self.error[0])
        self.read()
        timing["failure_stage"] = "decode"
        decode_chunks(recognizer, self.pending, self.parts, final=True)
        return " ".join(self.parts)

    def close(self):
        if self.file:
            self.file.close()


def worker():
    # Keep native library output away from the protocol pipe as well as Python output.
    protocol = os.fdopen(os.dup(sys.stdout.fileno()), "w", encoding="utf-8", buffering=1)
    os.dup2(sys.stderr.fileno(), sys.stdout.fileno())

    def send(message):
        print(json.dumps(message, ensure_ascii=True), file=protocol, flush=True)

    try:
        recognizer = load_recognizer(model_files())
    except Exception as exc:
        send({"type": "init_error", "error": str(exc), "failure_stage": timing["failure_stage"]})
        return 1

    send({"type": "ready", "model_init_ms": timing["model_init_ms"]})
    # Protocol: {"type": "start", "pcm_path": ...} and {"type": "cancel"} get no reply;
    # {"type": "finish"} gets exactly one "result" or "error".
    stdin = sys.stdin.fileno()
    buffered = b""
    session = None
    while True:
        idle = session is None or session.error is not None
        if not select.select([stdin], [], [], None if idle else 0.25)[0]:
            session.step(recognizer)
            continue
        data = os.read(stdin, 65536)
        if not data:
            break
        buffered += data
        while b"\n" in buffered:
            line, buffered = buffered.split(b"\n", 1)
            timing["failure_stage"] = "audio"
            try:
                request = json.loads(line)
                kind = request.get("type") if isinstance(request, dict) else None
                if kind == "start":
                    if not isinstance(request.get("pcm_path"), str) or not request["pcm_path"]:
                        raise ValueError("start must contain a nonempty pcm_path string")
                    if session:
                        session.close()
                    session = LiveSession(request["pcm_path"])
                elif kind == "cancel":
                    if session:
                        session.close()
                    session = None
                elif kind == "finish":
                    if session is None:
                        raise ValueError("finish without a started recording")
                    current, session = session, None
                    started = time.perf_counter_ns()
                    try:
                        text = current.finish(recognizer)
                    finally:
                        current.close()
                    send({"type": "result", "text": text, "decode_ms": elapsed_ms(started),
                          "live_decode_ms": current.live_decode_ms})
                else:
                    raise ValueError("Unknown request type")
            except Exception as exc:
                send({"type": "error", "error": str(exc), "failure_stage": timing["failure_stage"]})
    return 0


if __name__ == "__main__":
    if sys.argv[1:] == ["--worker"]:
        sys.exit(worker())
    try:
        main()
    except Exception as exc:
        print(f"Transcription failed: {exc}", file=sys.stderr)
        sys.exit(1)
    finally:
        if len(sys.argv) == 3:
            try:
                Path(sys.argv[2]).write_text(json.dumps(timing), encoding="utf-8")
            except (OSError, ValueError):
                pass
