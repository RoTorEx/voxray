# Voxray CLI reference

## Configuration

Use `voxray setup-config` to create `~/.toolbelt/voxray/config.toml` for the
default installation. If the file exists, press Enter to keep it. Replacement
requires confirmation. The starter uses Desktop for both `[default]` paths,
leaves analysis and Drive disabled, and includes a `[profiles.dummy]` example
with placeholder paths. See the [example TOML](../config.example.toml) for
the available sections.

### Profiles

The CLI uses `[default]` when no other profile is selected. Each
`[profiles.<name>]` table supplies its own settings with the same fields.

| Option | Meaning and default | CLI override |
| --- | --- | --- |
| `inbox_dir` | Directory searched for source recordings | `--inbox-dir` |
| `calls_dir` | Library for recordings and derived files | `--calls-dir` |
| `date_format` | Call name prefix in `strftime` syntax. Defaults to `"%Y-%m-%d %H-%M"`. Use `""` for an unprefixed name. | `--date-format` |
| `mode` | Storage layout, `"folder"` (default) or `"file"` | `--mode` |
| `keep_video` | Retain original video alongside extracted `record.m4a`. Defaults to `false`. | `inbox --keep-video` / `--discard-video` |
| `modules` | Choose from `sales`, `interview`, `english`, and `communication`. Defaults to `[]` (analysis disabled). | `--module` (repeatable) |
| Top-level `sync_gogle_drive` | Drive mirroring for all profiles. Defaults to `false`. | `--google-drive` / `--no-google-drive` |

Every explicit profile table requires `inbox_dir` and `calls_dir`. CLI flags
override the selected profile for that run. Omitted optional settings use
built-in defaults. Voxray validates the full configuration before starting a
working command and reports the file and field when validation fails. The
[Drive reference](features/google-drive.md#configuration-and-mirrored-paths)
covers mirroring and credential settings.

### Transcription and analysis

| Option | Meaning and default |
| --- | --- |
| `transcription.model` | Model passed to MacWhisper CLI. Defaults to `whisperkit:openai_whisper-large-v3`. |
| `analysis.model` | Responses API model. Defaults to `gpt-5.6-terra`. |
| `analysis.reasoning_effort` | Optional reasoning effort. The starter and the built-in analysis configuration use `"medium"`. Leave the key out of an explicit `[analysis]` table to omit it from the request. |
| `analysis.api_url` | Responses API or compatible endpoint. Defaults to `https://api.openai.com/v1/responses`. |

Transcription detects the language automatically. Feedback reports are in English.
Existing configurations can use the legacy `feedback` profile key and `[feedback]`
table as aliases for `modules` and `[analysis]`. The legacy `common` module
resolves to `communication`.

### API token and logs

To generate feedback, enable analysis modules on the selected profile and supply
an OpenAI API key. Inbox and transcription can run before key setup. Save the
key locally with the interactive setup command.

```sh
voxray setup-ai-token
```

The prompt hides input and asks you to confirm the key. Voxray saves it as
`~/.toolbelt/voxray/openai-api-key` with mode `0600`. If a saved key exists, Enter
keeps it. Voxray checks `OPENAI_API_KEY` in the environment first, then the saved
key, then `OPENAI_API_KEY` in the legacy `~/.toolbelt/voxray/.env` file.

`~/.toolbelt/voxray/voxray.log` contains local metadata events for troubleshooting.
See [usage logging](usage-logging.md) for what is recorded, privacy, and rotation.

## Workflows

Each command runs one stage by default. Select a later stage explicitly to run
a [pipeline](#pipelines).

### Interactive and scripted use

Run `voxray inbox`, `voxray transcribe`, or `voxray feedback` interactively to
choose the input. The launch screen opens when `--profile` is omitted. It
preselects `default` and lists named profiles in TOML declaration order. Where
available, `Through` preselects `none` or the stage supplied by `--through`.
Use the arrow keys to change a choice and Enter to accept it.

Use `--profile NAME` to bypass the launch screen. In the launch screen,
`Settings` → `review & edit` lets you review and override settings for one run.
With an explicit profile, `--edit-profile` opens that review directly. Explicit
CLI values are final for the run and skip their corresponding prompts.

For scripts, add `--non-interactive` to disable prompts and stdin reads, and
supply the input path. Add `--show-effective` for resolved parameters before each
stage, or `--json` for one JSON object on stdout with the result, effective
parameters, and artifact paths. A pipeline result includes its endpoint and
per-stage results. Diagnostics go to stderr.

### Store a recording

```sh
voxray inbox --profile default --recording "/path/to/call.m4a" \
  --name "Discovery call" --copy --no-google-drive --non-interactive
```

Use an absolute recording path or a path relative to `inbox_dir`. Interactive
inbox asks for a non-empty call name unless you supply `--name`. Non-interactive
inbox uses the recording basename when `--name` is omitted.

Copying is the default and preserves the source. `--move` removes the source
after the saved copy has been verified. Voxray rejects an occupied recording
destination. Video import uses `ffmpeg` to produce canonical audio `record.m4a`.
The profile's `keep_video` defaults to false and preselects the interactive
choice. Use `--keep-video` or `--discard-video` to choose explicitly. Retained
video is stored as `video.<ext>` in folder mode.

### Transcribe

```sh
voxray transcribe --profile default --recording "/path/to/stored/record.m4a" \
  --no-google-drive --non-interactive
```

`transcribe` uses the MacWhisper CLI (`mw`) and accepts audio or video. It writes
the transcript next to the recording and keeps the transcriber's speaker labels,
such as `Speaker 1`. Speaker mapping, coaching metrics, and `call.json` belong to
feedback. Use `--force` on this standalone stage to replace an existing transcript.

### Generate feedback

```sh
voxray feedback --profile default --transcript "/path/to/stored/transcript.txt" \
  --target-speaker "Speaker 1" --context "Focus on the next step" \
  --no-google-drive --non-interactive
```

The context and target speaker are per-call choices. Repeat `--target-speaker`
if more than one raw label represents the same person. Interactive feedback asks
for optional context immediately before analysis. Press Enter to leave it empty.
Use `--force` on this standalone stage to replace existing feedback. See the
[feedback contract](features/feedback.md) for transcript inputs, call metadata,
the analysis request, and the plain-text output.

### Pipelines

```sh
voxray inbox --through transcribe
voxray inbox --through feedback --context "Focus on the renewal decision"
voxray transcribe --recording "/path/to/stored/record.m4a" --through feedback \
  --context "Focus on the renewal decision"
```

Each stage passes its exact output path to the next. Pipelines stop at the first
error and keep artifacts created by successful stages. To intentionally replace
an existing derived artifact, run its standalone stage with `--force`.

The standalone examples above use `--no-google-drive` to keep them local. When
Drive is enabled for a run, Voxray archives the call after all requested stages
succeed. See [Drive synchronization and retention](features/google-drive.md) for
existing calls, one-run overrides, and the explicit `--transcript-only` option.

### Output files

Folder mode places the artifacts produced by the stages you run under one call
directory.

```text
Call Name/
  record.<audio ext>
  video.<ext>     # optional original video
  transcript.txt
  feedback.txt
  call.json
```

File mode uses the call name as a shared prefix.

```text
Call Name.record.<audio ext>
Call Name.video.<ext>     # optional original video
Call Name.transcript.txt
Call Name.feedback.txt
Call Name.call.json
```
