#!/usr/bin/env python3
"""Self-check: live chunked decoding of a growing file must equal one-shot decoding."""
import os
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import transcribe  # noqa: E402


class FakeRecognizer:
    """Text encodes each chunk's length and content, so any cut difference shows up."""

    class Stream:
        def accept_waveform(self, rate, samples):
            self.samples = samples

    def create_stream(self):
        return self.Stream()

    def decode_stream(self, stream):
        stream.result = type("R", (), {"text": f"{len(stream.samples)}:{float(np.sum(stream.samples)):.4f}"})()


rng = np.random.default_rng(1)
audio = (rng.standard_normal(16000 * 83) * 3000).astype("<i2")  # 83 s, several chunks
expected = transcribe.decode(FakeRecognizer(), audio.astype(np.float32) / 32768.0)

with tempfile.TemporaryDirectory() as directory:
    path = os.path.join(directory, "recording.pcm")
    session = transcribe.LiveSession(path)
    session.step(FakeRecognizer())  # file not created yet: must be a no-op
    assert session.error is None
    raw = audio.tobytes()
    with open(path, "wb") as out:
        for offset in range(0, len(raw), 12345):  # odd-sized writes split samples
            out.write(raw[offset:offset + 12345])
            out.flush()
            session.step(FakeRecognizer())
    assert session.error is None, session.error
    assert len(session.parts) >= 2, "chunks should be decoded before finish"
    got = session.finish(FakeRecognizer())
    session.close()

assert got == expected, (got, expected)
assert len(expected.split()) == 4
print("ok: live decode matches batch decode,", len(expected.split()), "chunks")
