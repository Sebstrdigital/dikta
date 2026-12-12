# Changelog

All notable changes to Dikta will be documented in this file.

- 2026-09-28: `build-release.sh` and macOS CI now abort the release/job if `DiktaTests` didn't actually execute (zero matched tests or a non-zero exit) — closing tech debt carried unresolved for 14 sprints.
- 2026-09-28: `ConfigService.save()` now uses a single atomic-write strategy (temp file + `replaceItemAt`), removing the duplicate approach that had carried as unresolved tech debt for 14 sprints.
- 2026-04-17: DiagnosticLogger (Windows) now correctly gated behind `[Conditional("DIAGNOSTICS")]` compile flag — release builds produce no log output

## [1.5.10] - 2026-12-12 — Live Recording Waveform

### Added

- Dikta now shows a live microphone waveform while you dictate or record a Debrief. The frosted overlay appears near the bottom of the display under your pointer and disappears as soon as recording stops.
- The overlay is click-through and never takes keyboard focus, so dictation still pastes into the app you were using. In call Debrief, the waveform shows only your microphone.

### Compatibility

- Requires macOS 15 or later on Apple Silicon.

## [1.5.9] - 2026-10-20 — Reliable Push-to-Talk

### Fixed

- Push-to-talk remembers releases received while the microphone is starting, so releasing the hotkey cannot leave recording running without producing output. Repeated presses during startup no longer launch duplicate recording starts.
- Holding an additional modifier no longer prematurely ends a push-to-talk hold. Key-based push-to-talk also stops correctly when its modifier is released before the regular key.
- Removed Slack's unsafe automatic mute keystrokes, which could insert an M into a message composer when dictation started or stopped.

### Changed

- Automatic Slack microphone muting is disabled until a verified call-control path is available. Mute Slack manually during Huddles when needed.

## [1.5.8] - 2026-10-14 — Reliable Voice Downloads

### Fixed

- Native Read Aloud setup now accepts the observed, exact Hugging Face CDN redirect host `us.aws.cdn.hf.co` while continuing to require HTTPS, no explicit port, and a pinned host. Downloaded asset size and SHA-256 verification are unchanged.

## [1.5.7] - 2026-10-14 — Reliable Read Aloud

### Fixed

- Long Read Aloud selections now recover from explicitly overlong audio by splitting unplayed chunks without dropping or replaying text. Nicole at 1.25× uses smaller planned chunks; all reads preserve the captured voice and speed while generation overlaps playback.
- Fixed an intermittent crash in terminal-selection clipboard fallback when a copy deadline passed between clock reads. Sleep conversion and timing inputs are guarded against negative, non-finite, and unrepresentable values.
- Read Aloud playback completion is correlated with the generating helper session, preventing stale completions from draining replacement-session audio during recovery.

### Changed

- Read Aloud plays its start cue when playback is scheduled, not while selecting text or generating speech.
- About offers “Check for Updates…” when no pending update is known.

- Multi-line output, including Debrief summaries, snapshots and restores supported clipboard representations only while Dikta retains ownership. A changed or unsupported clipboard skips the paste and leaves the output in History.
- Debrief completion messaging distinguishes a requested paste from an available result with processing warnings or a skipped paste.

### Removed

- Format Selection and its formatter hotkey, menu surface, and clipboard action. Cmd-Shift-F is no longer reserved and can be assigned to Record, Push-to-Talk, or Read Aloud.

### Compatibility

- Older `hotkeys.format_selection` settings are ignored, including malformed values, and are omitted by a normal subsequent settings save.

### Notes

- Requires macOS 15 or later. Native Read Aloud remains unavailable on macOS 26.4–26.5.

## [1.5.6] - 2026-10-11 — Faster Read Aloud

### Changed

- Read Aloud immediately shows its preparation phase, from selecting text and checking assets through generating speech. Playback is labelled as scheduled, not asserted to be physically audible.
- Medium selections with a short opening sentence can begin playback sooner without omitting text or increasing generation concurrency.
- Added content-free, request-correlated timing from the matched Read Aloud hotkey through selection, preparation, synthesis and playback scheduling.

### Fixed

- Pressing the Read Aloud hotkey again can cancel while selection or preparation is pending. Cancelled and stale requests cannot update or interrupt a newer read.

### Notes

- Requires macOS 15 or later. Native Read Aloud remains unavailable on macOS 26.4–26.5.
- Cold-start latency varies; this release does not claim to resolve every previously reported long first-read delay.

## [1.5.5] - 2026-10-11 — Read Aloud, Simplified

### Changed

- Read Aloud now uses native Kokoro synthesis after one-time base setup. The bundled Heart (`af_heart`), Nicole (`af_nicole`), Adam (`am_adam`), and George (`bm_george`) voices are staged and verified locally; reading is fully offline after setup.
- Added persisted native reading speeds: Slow (0.75×), Normal (1×), Fast (1.25×), and Speedy (1.75×). Voice and speed are captured for a read, so changes apply to the next request, including during progressive reading.

### Removed

- Optional voice downloads and their installer controls. An existing Heart-only base setup upgrades locally with no additional base fetch.

### Notes

- Requires macOS 15 or later.

## [1.5.4] - 2026-10-09 — Simpler Dictation

### Changed

- Every macOS transcription path now uses Parakeet Ultra: dictation, imported audio, microphone Debrief, and call Debrief share one automatic experience.
- Removed the engine, model, and language controls and the language-switch hotkey. Ultra determines language from audio without a manual hint; formatting and Debrief infer language behavior from the actual resulting text.
- Legacy engine, model, language, and language-hotkey preferences remain readable compatibility data. Existing unrelated settings and dictation history are retained, and Dikta does not delete existing model caches.

### Removed

- Indonesian transcription support. Indonesian values in an older configuration remain readable, but Indonesian is no longer a supported transcription language.
- WhisperKit and bundled Whisper models from the app runtime and release archive. Comparison tooling retains its separate Whisper dependency.

### Notes

- Mixed English/Swedish transcription is best-effort, not reliable code-switching. In qualification, short English contributions could disappear from mixed-language takes.
- This release does not claim improved Swedish accuracy.
- Requires macOS 15 or later. The macOS app is Developer ID signed and notarized.

## [1.5.3] - 2026-10-07 — Read Aloud Polish

### Changed

- Read Aloud now has dedicated start and stop chirps, distinct from recording sounds. Both respect Mute Sounds; recording cues are unchanged.
- A stop cue plays on natural completion or user stop, without duplicate feedback.
- When Accessibility cannot read a selection, Read Aloud attempts Cmd+C, waits briefly, and reads usable clipboard text. This improves the fallback for terminal selections.

### Fixed

- Stopping while speech is being generated prevents playback from starting later. Cancelled or stale requests cannot interfere with newer speech or produce cancellation-error notifications.

### Notes

- If copying does not change the clipboard, Read Aloud may read text already on the clipboard, including when nothing is selected. Clipboard contents are not cleared or restored.
- Requires macOS 15 or later. The macOS app is Developer ID signed and notarized.

## [1.5.1] - 2026-09-29 — Cleanup

### Changed

- Removed the experimental Shadow Participant debrief source (built and merged as PR #24, reverted in PR #25 the same day). Meeting platforms ship their own notetakers and Slack huddles cannot be joined by a guest, so Dikta does not pursue it. Debrief keeps the Microphone and Microphone + system audio sources.

### Notes

- Whisper engines stay in this release; removing them in favour of Parakeet is planned for a later version once Swedish accuracy is confirmed from diagnostic-log evidence.

## [1.5] - 2026-09-28 — Parakeet

### Features
- **Parakeet transcription engine** — a new Engine submenu (Advanced menu) switches dictation
  between WhisperKit (unchanged default) and three FluidAudio-backed Parakeet variants: Redux
  (~210 MB), v3 (~460 MB, marked Recommended), and Ultra (~600 MB). Switching engines takes effect
  immediately, with a free-disk-space check before each new variant downloads; if a switch fails to
  load, the previously active engine is kept rather than leaving dictation stuck. Under the Whisper
  engine, Svenska still auto-selects KB-Whisper Small — every Parakeet variant benchmarked roughly
  3x worse than KB-Whisper on Swedish WER (see `docs/review-2026-09/parakeet-bench.md`), so that
  rule is unchanged. An explicitly chosen Parakeet engine applies to every language, including
  Svenska; language switches no longer trigger a model reload while Parakeet is active.
- FLEURS sv+en benchmark of Parakeet Redux/v3/Ultra against Whisper Turbo and KB-Whisper, run via
  `DiktaBench --engine parakeet` (`dikta-macos/bench/`); results and methodology in
  `docs/review-2026-09/parakeet-bench.md`.

### Fixes
- **Call Debrief recorded a silent "Them" track.** The built app's Info.plist lacked
  `NSAudioCaptureUsageDescription`, so macOS never showed the System Audio prompt and the tap
  delivered digital silence while reporting success. The key is now in the real Info.plist, and a
  watchdog warns once per call if the system-audio track stays silent for 20 s.
- **Debrief de-duplication never used the sentence-embedding model.** The MiniLM model is compiled to
  `.mlmodelc` in the bundle but was looked up as `.mlpackage`, so every call silently fell back to a
  word-overlap heuristic since v1.2. Paraphrased decisions and action items now collapse properly.
- **Whisper model reloads release the previous model.** Each language-driven reload (Svenska ↔ other)
  now unloads the outgoing WhisperKit models explicitly instead of leaving them to be collected.
- **Diagnostic log lines carry engine, model, language and memory.** Every `START` / `RESULT` line
  now shows which engine and model handled the take and the app's resident memory, so a report of
  quality drifting over a long session can be checked against the log instead of guessed at.

### Platform
- **macOS deployment target raised from 14.2 to 15.0** — Parakeet Redux's 2-bit Core ML weights need
  macOS 15 (FluidAudio itself runs on 14). This is a floor for the whole app, not only that engine.
- Swift package manifest moves to tools-version 6.0 for the FluidAudio dependency while pinning
  Swift 5 language mode, matching the Xcode project, so `swift build` / `swift test` keep working.

### Internal (tech debt)
- **ConfigService now has one atomic-write strategy.** Config saves go through a single
  write-to-temp-file-then-`replaceItemAt` path (POSIX rename), replacing whatever mixed approach
  existed before, so a save is never left truncated if the app dies mid-write.
- **build-release.sh and macOS CI now gate on the unit tests actually having run.** Both abort the
  release/job if the test log has no `Executed N tests` line with `N > 0` (e.g. a build error before
  tests ran, or a silently-empty `-only-testing:` filter) or if the run failed — closing a
  green-looking-pipeline gap where a broken or empty test suite could still ship.

## [1.3] - 2026-09-16 — Svenska & Turbo

### Features
- Swedish dictation now uses KB-Whisper Small, the Swedish-tuned Whisper model from the National Library of Sweden, converted to CoreML by us and published at `sebastian-duadigital/whisperkit-kb-whisper-small`. It is selected automatically whenever the language is Svenska and released again for every other language. Measured word error rate on Swedish test speech dropped from 18.5% (Small) to 3.5%. Downloads once on first Swedish use (about 460 MB).
- New model option "Large v3 Turbo (Recommended)": better than Small in every language at about 650 MB. "Medium" stays available as Legacy.
- Switching models no longer requires a restart. Downloads show progress in the menu, and a free-space check refuses downloads that would not fit.
- WhisperKit updated to argmax-oss-swift 1.1.0.

### Fixes
- Release builds were failing since May because four source files were not registered in the Xcode project. Fixed, and CI now builds with both `swift build` and `xcodebuild`.
- If a model fails to load, the app falls back to the previously loaded model, and as a last resort to the bundled Small, instead of getting stuck.

### Internal
- Benchmark harness under `dikta-macos/bench/` (FLEURS clips, word error rate scoring, reproducible KB-Whisper conversion).
- Apple Dictation (macOS 26) was evaluated as an engine and dropped: worse accuracy than Turbo in both languages and no benefit over built-in dictation.
- 268 tests.

## [1.2] - 2026-03-31

### Features
- **Deterministic text formatter** — format dictated text with Cmd+Shift+F. Six-zone message extraction (greeting, opening pleasantry, body, closing pleasantry, sign-off, name) with automatic paragraph splitting and list detection
- **Embedding-based paragraph splitting (experimental)** — bundled MiniLM-L12-v2 (33MB CoreML model) detects semantic topic shifts in dictated messages using sentence embeddings and depth-score thresholding. Supplements heuristic transition-word detection for unmarked topic changes (e.g. work discussion → personal questions)
- **Language-aware model fallback** — embedding-based splitting used for English, Spanish, French, German, Portuguese, Italian, Dutch; heuristic-only fallback for Finnish, Norwegian, Danish, Indonesian, Swedish
- **Lazy model loading** — embedding model loads on first format hotkey press, not at app startup

### Fixes
- Greeting punctuation preserved — "Hello, Reino!" no longer becomes "Hello Reino,"
- Removed spurious markdown headings (## So, Some) from paragraph-split output
- FormatterTests.swift registered in Xcode test target — 215 tests now run (was 68)

### Tests
- 215 unit tests (129 formatter + 12 embedding splitter + 6 regression + 68 existing)

## [1.1] - 2026-03-27

### Features
- **12 languages** — added Spanish, French, German, Portuguese, Italian, Dutch, Finnish, Norwegian, and Danish alongside the existing English, Swedish, and Indonesian
- **Enable/disable languages** — each language in the Write In menu can be toggled on or off; only enabled languages appear in the hotkey carousel
- Language selection is a preference hint for Whisper — it improves accuracy when languages could be ambiguous (e.g. Norwegian vs Danish, Portuguese vs Spanish). Whisper always transcribes what it hears; the selector guides detection rather than restricting it.

## [1.0.2] - 2026-03-14

### Features
- Diagnostic logging feature flag — off by default, toggle in Advanced menu
- Auto-update toggle moved to About screen for better discoverability

### Fixes
- Sparkle XPC entitlements preserved during code signing — fixes "Update Error" when installing updates
- Appcast uses marketing version for version comparison — fixes "up to date" false positive
- Build script handles re-releases of same version tag

## [1.0.1] - 2026-03-14

### Fixes
- SparkleController init passes delegate via constructor (fixes build error with Sparkle 2.x)
- EdDSA public key set in Info.plist (replaces placeholder)

## [1.0] - 2026-03-14

### Features
- Auto-update via Sparkle 2.x — app checks for updates silently on launch; standard Sparkle dialog shown when new version is available
- "Check for Updates..." in Advanced menu — manual update check on demand
- "Automatically Check for Updates" toggle — opt out of launch-time checks
- Update Available badge — persistent "Update Available (vX.Y)" indicator at top of menu bar menu; disappears after install or skip
- Release pipeline automation — `build-release.sh` now generates `appcast.xml` with EdDSA signature, creates GitHub Release, and deploys to GitHub Pages in one command

## [0.6] - 2026-03-13

### Fixes
- Strip [BLANK_AUDIO] tokens before no_speech check — fixes false positive "No Speech" errors (11 confirmed false positives over 48h)
- Diagnostic file logger added for investigating transcription issues

## [0.5] - 2026-03-07

### Reliability
- Long-form transcription (30–120s) now works reliably — relaxed compressionRatioThreshold from 2.4 to 3.0
- Bluetooth headset retry with backoff (300/500/800ms) for HFP profile switching
- AVAudioConverter recreated on audio route changes mid-recording instead of silently dropping frames
- AVAudioConverter lifecycle fix — stored as instance property, explicitly released on stop to prevent memory leak
- Thread safety — audioConverter access synchronized with bufferLock across tap closure, config change handler, and stopRecording
- Segment-level diagnostic logging (text, avgLogprob, compressionRatio, noSpeechProb)
- Memory footprint logging before/after each transcription

### Features
- Mic Sensitivity replaces Mic Distance — simplified to Normal / Headset (removed Close preset)
- Smart segment filtering — valid text segments kept even when mixed with silence/empty segments
- Error notifications (No Speech, Transcription Timeout) always shown even when notifications are muted

### Fixes
- AVAudioConverter errors now logged instead of silently discarded
- Build script updated — Whisper model path moved out of iCloud-synced Documents folder

## [0.4] - 2026-02-26

### Features
- Menu bar language indicator — shows current language code (EN/SV/ID) next to the menu bar icon
- Start at Login toggle in Advanced menu
- Hotkey collision detection — warns when two modes share the same hotkey
- Silence auto-stop trims trailing silence before sending to Whisper for cleaner results

### Stability
- Audio feedback thread safety — engine health check now runs inside the lock-protected region
- TTS process lifecycle — checks `isRunning` before termination, reaps child processes, removes observers in `deinit`
- Safe Accessibility API casting — prevents crashes from unexpected CoreFoundation types
- Async Bluetooth audio route handling — non-blocking wait for HFP profile switch
- Audio buffer hard limit (5 minutes) — prevents unbounded memory growth on very long recordings
- HotkeyConfig `Hashable` conformance consistent with order-independent equality
- Atomic config file writes to prevent corruption on crash

### Improvements
- Model loading uses indeterminate spinner instead of fake percentage
- "No Speech" notification title changed from "Error" to "No Speech"
- Transcription timeout prevents stuck processing state
- LlamaSwift dependency removed (unused LLM pipeline cleanup)
- Unit tests for HotkeyConfig, AppConfig, and UpdateChecker (27 tests)

## [0.3] - 2026-02-26

### Features
- Mic Distance setting (Close / Normal / Far) — configurable speech detection sensitivity to fix "No Speech" with AirPods and headsets
- Language hotkey (Cmd+Ctrl) — cycle between languages without opening the menu
- Indonesian language support
- Menu restructured: Hotkeys, Audio, Write in, Advanced sections
- "Setup..." renamed to "About"

### Fixes
- Speech detection thresholds now dynamic instead of hardcoded (was causing false "No Speech" at normal distance)

## [0.2] - 2026-02-20

### Features
- Mute Notifications toggle in Advanced menu — suppresses routine notifications (Ready, Pasted, No Speech, etc.) while keeping error/important ones
- Mute Sounds and Mute Notifications are independent toggles

### Fixes
- AirPods Pro microphone not detected — AudioRecorder now retries when Bluetooth HFP profile switch causes a zero-sample-rate format
- AudioRecorder observes `AVAudioEngineConfigurationChange` during recording for better Bluetooth device handling
- TTS onboarding: green checkmark now only appears after the server is actually responding, not just after files are installed
- TTS error messages now distinguish "not set up" from "server still starting" when pressing the Read Aloud hotkey
- Accessibility and Microphone permission status now auto-updates in the onboarding window (polls every 5 seconds)
- Get Started button disabled while TTS installation is in progress

## [0.1] - 2026-02-19

Initial release (as "Dua Talk", renamed to "Dikta" in v0.2).

### Features
- Offline speech-to-text using WhisperKit (Small and Medium models)
- Menu bar app with global hotkey support
- Toggle mode and Push-to-Talk mode
- fn/Globe key support as hotkey modifier
- Auto-paste transcription to active app
- Text-to-Speech (Read Aloud) via Kokoro TTS
- Dictation history (last 5 items)
- Multi-language support (English, Swedish)
- Customizable hotkeys, Whisper model, TTS voice
- Onboarding setup screen with permission checks and version display
- Signed, notarized, and stapled DMG for distribution
