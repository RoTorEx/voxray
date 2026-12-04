# Voxray

Voxray is a macOS command-line tool for people who record sales calls, interviews,
and other conversations. It files recordings in a local call library, transcribes
audio or video, and can generate English coaching feedback for a selected speaker.

## Install

Install the latest GitHub Release on Apple Silicon macOS.

```sh
curl -fsSL https://raw.githubusercontent.com/RoTorEx/voxray/main/scripts/install.sh | sh
```

The installer verifies the pinned archive and candidate version and adds the
selected home's `bin/` to your shell's `PATH`. The public default is `~/.voxray`.
Pass `--dir "$HOME/.toolbelt/voxray"` on a Mac with a Toolbelt installation.
`--dir` takes precedence over `VOXRAY_INSTALL_DIR`. These first commands work
before configuration.

```sh
voxray --version
voxray --help
```

Use `voxray update` to install the stable release into its active home. Runtime
selection uses `VOXRAY_HOME` or the installation found through the executable.
Existing custom installations also retain the home derived from their executable.
Updates preserve configuration, capture jobs, credentials and shell settings.

## Quickstart

On a fresh installation, create a starter configuration.

```sh
voxray setup-config
```

Set `calls_dir` in the `[default]` section of the selected home's `config.toml`
to an absolute directory path such as `/Users/you/Documents/Calls`. Replace
`/path/to/call.m4a` with the absolute path to a local audio file.

```sh
voxray inbox --profile default --recording "/path/to/call.m4a" \
  --name "First call" --copy --no-google-drive --non-interactive
```

Voxray prints the path of the local copy and keeps the original recording.
To transcribe the copy, put the MacWhisper CLI (`mw`) on your PATH and pass the
recording path printed by `inbox`.

```sh
voxray transcribe --profile default --recording "/path/to/stored/record.m4a" \
  --no-google-drive --non-interactive
```

The transcript is saved next to the recording. Video import uses `ffmpeg`.
Coaching feedback uses an OpenAI API key and the selected analysis modules.

## Documentation

- [Configuration, profiles, and API token setup](docs/cli-reference.md#configuration)
- [Workflow commands, pipelines, and output files](docs/cli-reference.md#workflows)
- [Feedback inputs and output contract](docs/features/feedback.md)
- [Google Drive setup, synchronization, and transcript-only retention](docs/features/google-drive.md)
- [Native recorder integration and job recovery](docs/contracts/capture-jobs.md)
- [Local usage logs and privacy](docs/usage-logging.md)
- [Changelog](CHANGELOG.md) · [Product roadmap](ROADMAP.md)

## Development and CI

From a checkout with Rust and Cargo, run the locked release build and project
checks. The checks also use `ffmpeg` and `ffprobe`.

```sh
make build
make check
```

Make writes build artifacts to `~/construction_side/<checkout-name>/target`.
Use `make install-local` to install the binary built from this checkout.

CI runs `make check` on pushes to `main` and pull requests. See the
[CI workflow](.github/workflows/ci.yml).

Pushing a release tag builds and publishes the Apple Silicon macOS archive,
SHA-256 checksum, and installer. See the [release workflow](.github/workflows/release.yml)
and the [maintainer release procedure](AGENTS.md#release-execution).
