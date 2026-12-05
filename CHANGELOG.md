# Project Changelog

Tracks real product progress.

## [Unreleased]

## [0.7.3] - 2026-12-05

- Use -V for version, -v for diagnostics on stderr, and --help for help.

- Mark public and custom homes. The built-in updater verifies the pinned stable archive and native version before replacing the selected executable. Installer progress goes to stderr so JSON output can be parsed directly.
- Verify the exact stable or prerelease asset set and delivery channel on GitHub.

## [0.7.2] - 2026-11-03

- Preserve feedback uploads for calls whose audio has already been removed by
  synchronized Transcript only retention.

## [0.7.1] - 2026-11-03

- Make Transcript only converge locally and in Drive, including older uploaded
  media. Sync a versioned retention intent before cleanup so interrupted work
  resumes safely and stale devices cannot resurrect audio. Preserve transcript
  conflicts, changed media, ordinary files and existing checksum receipts.
- Explicitly release native job locks when tools inherit a descriptor briefly,
  allowing immediate retries after a worker finishes.

## [0.7.0] - 2026-11-03

- Mirror the existing calls_dir hierarchy literally in Google Drive with one
  global sync_gogle_drive switch; remove configured IDs and per-call routing.
  Preserve accepted legacy jobs, exact folder identities and safe sync previews.

- Add profile-scoped `sync push/pull` with preview, existing-call and text-only
  transfers, verified recovery, shared upload receipts, no deletion propagation
  and preservation of independently edited versions.
- Protect remotely edited artifacts during subsequent pipeline uploads.

## [0.6.3] - 2026-10-31

- Keep Desktop OAuth client configuration local to each device; never bundle it in builds or GitHub Actions.
- Add `google-auth login`, `logout`, and `status` with browser PKCE login,
  verified private credential replacement, and device-local logout without gcloud.

- Add bounded, metadata-only local product usage evidence; preserve business and recovery state.

## [0.6.2] - 2026-10-28

- Add a shared Google Drive destination with per-call and per-profile overrides, falling back to My Drive root.

- Expose profile video retention to recorder integrations and verify recording-only Drive archiving without transcription.

## [0.6.1] - 2026-10-28

- Toolbelt migration: use `~/.toolbelt/<name>` for custom installations and update project-path references where applicable.

## [0.6.0] - 2026-10-27

- Add optional personal Google Drive call archives with per-profile defaults,
  folder overrides, verified uploads and retry receipts. OAuth credentials can
  be configured later; service accounts are unsupported for personal Drive.
- Add explicit transcript-only CLI/native jobs with checksum-gated media removal
  after successful requested stages and uploads; preserve media by default.
- Advertise native integration capabilities and frozen Drive routing to recorders.

## [0.5.2] - 2026-10-13

- Preserve TOML profile declaration order in CLI selection and native discovery,
  including configuration serialization. Keep default first.

- Support per-recording keep_video in native jobs, retaining video alongside
  canonical audio without changing legacy requests or deleting originals.

## [0.5.1] - 2026-10-12

- Allow native recording jobs to import audio without transcription using a
  per-recording choice, preserving the default behavior of older requests.

- Install media-check dependencies in CI and resolve ffmpeg/ffprobe from PATH.

## [0.5.0] - 2026-10-10

- Added versioned profile discovery and durable native capture jobs with
  idempotent submission, import/transcription retry, stage errors and artifacts.
- Preserve recorder sources and a private import copy; refuse destination
  conflicts and damaged job state.
- Require the OpenAI token only for feedback and bound MacWhisper execution.


## [0.4.3] - 2026-09-08

### Changed

- Limited published binaries and the release installer to macOS on Apple
  Silicon; Intel macOS archives are no longer built.

### Fixed

- Made an explicit `--profile` bypass the interactive launch screen while
  preserving supplied `--through` and `--edit-profile` behavior.
- Stopped interactive menus and prompts from repeating values already supplied
  through CLI flags.
- Removed the hard 500-word rejection for rendered feedback so a complete
  report is saved instead of failing after analysis.

## [0.4.2] - 2026-08-31

### Fixed

- Reworked the interactive launch screen with a compact single-pane layout and
  explicit high-contrast colors that remain readable across terminal themes.
- Added an interactive `Settings` choice for reviewing and overriding all
  selected profile values before a run.
- Made video ingestion publish extracted audio as the canonical `record.m4a`
  without retaining the source video by default. Profiles, the interactive
  video prompt, and CLI flags can explicitly keep or discard the original.

## [0.4.1] - 2026-08-30

### Changed

- Removed profile-level call type, participant identity and role, transcription
  language, and call goal. Transcription now always uses automatic language
  detection, while feedback accepts optional per-call context interactively or
  through `--context`.
- Made startup reject unknown configuration keys and invalid values before
  opening the TUI, with errors that identify the exact field and reason.

## [0.4.0] - 2026-08-30

### Changed

- Routed direct Cargo and IDE build output to
  `~/construction_side/voxray/target`.
- Fixed video inbox processing with newer ffmpeg versions by explicitly
  selecting the M4A output container for derived audio temporary files.
- Added a compact single-pane launch screen to every interactive working
  command, with `default` profile and `none` pipeline continuation preselected;
  `--profile` and `--through` now preselect values instead of bypassing it.

## [0.3.4] - 2026-08-24

## [0.3.3] - 2026-08-24

### Changed

- Simplified interactive commands: profile values are edited only with
  `--edit-profile`, and verbose effective-parameter previews are printed only
  with `--show-effective`.
- Made the interactive call-name prompt require an explicit non-empty value so
  it reliably becomes the folder or sidecar basename.
- Reduced transcription to producing `transcript.txt` from media. Participant
  mapping, coaching metrics, and `call.json` now begin in `feedback`.
- Removed the unused `languages`, `transcription.timestamps`, and
  `transcription.speakers` configuration keys and their stale documentation.

## [0.3.2] - 2026-08-22

### Added

- Added `voxray version` to print the installed CLI version without requiring a
  config or API token; `voxray --version` remains supported.

## [0.3.1] - 2026-08-22

### Changed

- Made `setup-config` include a safe dummy profile with every supported profile
  field and documented the complete configuration interface.
- Removed persistent speaker mapping from profiles; speaker IDs are now selected
  for each call interactively or with repeated `--target-speaker` flags.
- Kept feedback within its 500-word contract by counting only rendered text and
  showing one highest-priority issue per module; extra findings remain in
  `call.json`.
- Rounded speaking-time percentages to one decimal and normalized evidence
  quotes so rendered reports contain exactly one quote pair.

## [0.3.0] - 2026-08-22

### Changed

- Added interactive `setup-config`; working commands now require an explicit
  root config, and configurations with analysis modules also require an API
  token at startup.
- Hardened `make release-push` to verify `main` and the current version tag
  before pushing.

## [0.2.3] - 2026-08-22

## [0.2.2] - 2026-08-22

## [0.2.1] - 2026-08-22

### Changed

- Added interactive `setup-ai-token` with hidden confirmation and atomic `0600`
  storage, plus automatic 30-day log retention.
- Renamed the recording-entry command and pipeline stage from `listen` to
  `inbox`; the removed `listen` spelling is no longer accepted.
- Made public GitHub Release installation token-free and documented the
  one-command installer, which stores the binary under
  `~/.x-cli-voxray/bin/voxray` and adds that directory to the user's shell
  `PATH`.

## [0.2.0] - 2026-08-22

### Added

- Added push/PR CI, checksum-verified GitHub Release installation, and
  `voxray update` for future releases.
- Added a guarded `make release` / `make release-push` flow with exact semantic
  version input, dedicated version commits and annotated tags, plus tag-driven
  GitHub Releases for macOS Apple Silicon and Intel archives.
- Added `--through` pipelines so `listen` can continue through `transcribe` or
  `feedback`, and `transcribe` can continue through `feedback` using exact
  artifacts produced by each preceding stage.
- Added matching interactive and non-interactive parameter surfaces: profiles
  prefill every effective value, while command-line flags can override each one.
- Added strict single-object JSON output with effective parameters and artifacts.
- Added both folder and file sidecar layouts with deterministic recording,
  transcript, feedback, and `call.json` names.
- Added conservative English/Russian filler metrics and a locally rendered ASCII
  call-statistics table.

### Changed

- Fixed feedback output language to English and removed the redundant profile
  setting and command-line override.
- Reduced the public product to three independent commands: `listen`,
  `transcribe`, and `feedback`.
- Made `feedback` accept only transcript TXT and produce one English plain-text
  `feedback.txt` from one GPT-5.6 Terra request with `store=false`.
- Made `transcribe` accept a recording directly and publish one readable
  `transcript.txt` plus one structured `call.json`.
- Moved OpenAI key loading to `OPENAI_API_KEY` or the local `.env` file.
- Made existing derived artifacts opt-in replaceable through `--force`, while
  recordings remain collision-safe.

### Removed

- Removed `process`, public stages/rebuild controls, glossary configuration,
  Markdown feedback, split analysis artifacts, and interactive key setup.
