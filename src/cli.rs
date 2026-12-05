use clap::{Args, Parser, Subcommand, ValueEnum};
use std::path::PathBuf;

use crate::workflow::Stage;

#[derive(Debug, Parser)]
#[command(name = "voxray")]
#[command(version = env!("CARGO_PKG_VERSION"))]
#[command(about = "Store, transcribe, and review call recordings")]
#[command(
    disable_help_flag = true,
    arg(clap::Arg::new("help").long("help").global(true).action(clap::ArgAction::Help).help("Print help"))
)]
pub struct Cli {
    /// Show diagnostic context on stderr.
    #[arg(short = 'v', long, global = true)]
    pub verbose: bool,
    /// Never prompt or read stdin
    #[arg(long, global = true)]
    pub non_interactive: bool,

    /// Write exactly one JSON object to stdout
    #[arg(long, global = true)]
    pub json: bool,

    /// Prompt to edit every selected profile value for this run
    #[arg(long, global = true, conflicts_with = "non_interactive")]
    pub edit_profile: bool,

    /// Print resolved parameters before each command runs
    #[arg(long, global = true)]
    pub show_effective: bool,

    #[command(subcommand)]
    pub command: Commands,
}

#[derive(Debug, Subcommand)]
pub enum Commands {
    /// Connect this computer to Google Drive through browser OAuth
    #[command(subcommand)]
    GoogleAuth(GoogleAuthCommand),
    /// Print the installed CLI version
    Version,

    /// List recording destinations without invoking paid analysis
    Profiles,

    /// Synchronize existing call artifacts with the selected profile's Google Drive folder
    #[command(subcommand)]
    Sync(SyncCommand),

    /// Durable recording jobs for native capture applications
    #[command(subcommand)]
    Jobs(JobCommand),

    /// Install the latest GitHub Release
    Update,

    /// Securely save the OpenAI API token
    SetupAiToken,

    /// Create the starter configuration
    SetupConfig,

    /// Copy or move one recording into the calls library
    #[command(
        after_help = "Interactive: voxray inbox\nNon-interactive: voxray inbox --profile sales --recording /path/call.m4a --non-interactive"
    )]
    Inbox(InboxArgs),

    /// Create transcript.txt from one recording
    #[command(
        after_help = "Interactive: voxray transcribe\nNon-interactive: voxray transcribe --profile sales --recording /path/call.record.m4a --non-interactive"
    )]
    Transcribe(TranscribeArgs),

    /// Create one English feedback.txt from one transcript.txt
    #[command(
        after_help = "Interactive: voxray feedback\nNon-interactive: voxray feedback --profile sales --transcript /path/call.transcript.txt --non-interactive"
    )]
    Feedback(FeedbackArgs),
}

#[derive(Debug, Subcommand)]
pub enum SyncCommand {
    /// Upload call changes and apply explicit transcript-only retention
    Push(SyncArgs),
    /// Download call changes and apply explicit transcript-only retention
    Pull(SyncArgs),
}

#[derive(Debug, Args)]
pub struct SyncArgs {
    /// Explicit profile; its Google Drive integration must be enabled
    #[arg(short, long)]
    pub profile: String,
    /// Show planned changes without writing files or uploading
    #[arg(long)]
    pub dry_run: bool,
    /// Limit synchronization to this exact call name
    #[arg(long)]
    pub call: Option<String>,
}

#[derive(Debug, Subcommand)]
pub enum GoogleAuthCommand {
    /// Open Google consent in the browser and securely save this device's access
    Login,
    /// Remove local access without disconnecting other computers
    Logout,
    /// Verify the saved account and configured shared Drive destination
    Status,
}

#[derive(Debug, Clone, Args, Default)]
pub struct ProfileArgs {
    /// Upload the completed call to Google Drive
    #[arg(long, conflicts_with = "no_google_drive")]
    pub google_drive: bool,
    /// Disable the profile's Google Drive default for this run
    #[arg(long, conflicts_with = "google_drive")]
    pub no_google_drive: bool,
    /// Delete call media only after a verified transcript; never a profile default
    #[arg(long)]
    pub transcript_only: bool,

    /// Profile whose values prefill the effective settings
    #[arg(short, long)]
    pub profile: Option<String>,

    /// Override the profile inbox directory
    #[arg(long)]
    pub inbox_dir: Option<PathBuf>,

    /// Override the profile calls directory
    #[arg(long)]
    pub calls_dir: Option<PathBuf>,

    /// Override the strftime date prefix; use an empty value for no prefix
    #[arg(long)]
    pub date_format: Option<String>,

    /// Override file/folder storage mode
    #[arg(long, value_enum)]
    pub mode: Option<ModeArg>,

    /// Raw speaker ID for this call; repeat if diarization split one person
    #[arg(long = "target-speaker")]
    pub target_speakers: Vec<String>,

    /// Replace profile feedback modules; repeat for multiple modules
    #[arg(long = "module")]
    pub modules: Vec<String>,
}

#[derive(Debug, Args)]
pub struct InboxArgs {
    #[command(flatten)]
    pub profile: ProfileArgs,

    /// Audio or video recording to store
    #[arg(long)]
    pub recording: Option<PathBuf>,

    /// Human call name; defaults to the recording basename in non-interactive mode
    #[arg(long)]
    pub name: Option<String>,

    /// Remove the source only after the target is verified
    #[arg(long, conflicts_with = "copy")]
    pub r#move: bool,

    /// Keep the source (default)
    #[arg(long, conflicts_with = "move")]
    pub copy: bool,

    /// Retain the original video alongside extracted record.m4a
    #[arg(long, conflicts_with_all = ["discard_video", "transcript_only"])]
    pub keep_video: bool,

    /// Do not retain the original video, overriding the selected profile
    #[arg(long, conflicts_with = "keep_video")]
    pub discard_video: bool,

    /// Continue the pipeline through this stage
    #[arg(long, value_enum)]
    pub through: Option<InboxThroughArg>,

    /// Optional context used only if the pipeline reaches feedback
    #[arg(long)]
    pub context: Option<String>,
}

#[derive(Debug, Args)]
pub struct TranscribeArgs {
    #[command(flatten)]
    pub profile: ProfileArgs,

    /// Recording to transcribe
    #[arg(long)]
    pub recording: Option<PathBuf>,

    /// Safely replace an existing transcript.txt
    #[arg(long)]
    pub force: bool,

    /// Continue the pipeline through this stage
    #[arg(long, value_enum)]
    pub through: Option<TranscribeThroughArg>,

    /// Optional context used only if the pipeline reaches feedback
    #[arg(long)]
    pub context: Option<String>,
}

#[derive(Debug, Args)]
pub struct FeedbackArgs {
    #[command(flatten)]
    pub profile: ProfileArgs,

    /// Plain UTF-8 transcript to analyze
    #[arg(long)]
    pub transcript: Option<PathBuf>,

    /// Safely replace an existing feedback.txt
    #[arg(long)]
    pub force: bool,

    /// Optional situation or desired outcome supplied to feedback
    #[arg(long)]
    pub context: Option<String>,
}

#[derive(Clone, Copy, Debug, ValueEnum)]
pub enum ModeArg {
    Folder,
    File,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq, ValueEnum)]
pub enum InboxThroughArg {
    Transcribe,
    Feedback,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq, ValueEnum)]
pub enum TranscribeThroughArg {
    Feedback,
}

impl From<InboxThroughArg> for Stage {
    fn from(value: InboxThroughArg) -> Self {
        match value {
            InboxThroughArg::Transcribe => Self::Transcribe,
            InboxThroughArg::Feedback => Self::Feedback,
        }
    }
}

impl From<TranscribeThroughArg> for Stage {
    fn from(value: TranscribeThroughArg) -> Self {
        match value {
            TranscribeThroughArg::Feedback => Self::Feedback,
        }
    }
}

impl From<ModeArg> for crate::config::Mode {
    fn from(value: ModeArg) -> Self {
        match value {
            ModeArg::Folder => crate::config::Mode::Folder,
            ModeArg::File => crate::config::Mode::File,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_removed_process_command() {
        assert!(Cli::try_parse_from(["voxray", "process"]).is_err());
    }

    #[test]
    fn parses_update_command() {
        assert!(matches!(
            Cli::try_parse_from(["voxray", "update"]).unwrap().command,
            Commands::Update
        ));
    }

    #[test]
    fn parses_version_command() {
        assert!(matches!(
            Cli::try_parse_from(["voxray", "version"]).unwrap().command,
            Commands::Version
        ));
    }

    #[test]
    fn parses_setup_ai_token_command() {
        assert!(matches!(
            Cli::try_parse_from(["voxray", "setup-ai-token"])
                .unwrap()
                .command,
            Commands::SetupAiToken
        ));
    }

    #[test]
    fn parses_setup_config_command() {
        assert!(matches!(
            Cli::try_parse_from(["voxray", "setup-config"])
                .unwrap()
                .command,
            Commands::SetupConfig
        ));
    }

    #[test]
    fn profile_overrides_are_available_non_interactively() {
        let cli = Cli::try_parse_from([
            "voxray",
            "feedback",
            "--profile",
            "sales",
            "--transcript",
            "/tmp/call.transcript.txt",
            "--module",
            "sales",
            "--module",
            "english",
            "--target-speaker",
            "Speaker 1",
            "--context",
            "Prepare for a promotion conversation",
            "--non-interactive",
            "--json",
        ])
        .unwrap();
        assert!(cli.non_interactive);
        assert!(cli.json);
        let Commands::Feedback(args) = cli.command else {
            panic!("expected feedback")
        };
        assert_eq!(args.profile.modules, ["sales", "english"]);
        assert_eq!(args.profile.target_speakers, ["Speaker 1"]);
        assert_eq!(
            args.context.as_deref(),
            Some("Prepare for a promotion conversation")
        );
    }

    #[test]
    fn parses_interactive_diagnostic_flags() {
        let cli =
            Cli::try_parse_from(["voxray", "inbox", "--edit-profile", "--show-effective"]).unwrap();
        assert!(cli.edit_profile);
        assert!(cli.show_effective);
    }

    #[test]
    fn rejects_edit_profile_in_non_interactive_mode() {
        assert!(
            Cli::try_parse_from(["voxray", "inbox", "--edit-profile", "--non-interactive",])
                .is_err()
        );
    }

    #[test]
    fn parses_inbox_through_feedback() {
        let cli = Cli::try_parse_from([
            "voxray",
            "inbox",
            "--recording",
            "/tmp/call.m4a",
            "--through",
            "feedback",
            "--non-interactive",
        ])
        .unwrap();
        let Commands::Inbox(args) = cli.command else {
            panic!("expected inbox")
        };
        assert_eq!(args.through, Some(InboxThroughArg::Feedback));
    }

    #[test]
    fn parses_video_retention_overrides() {
        let keep = Cli::try_parse_from([
            "voxray",
            "inbox",
            "--recording",
            "/tmp/call.mov",
            "--keep-video",
            "--non-interactive",
        ])
        .unwrap();
        let Commands::Inbox(keep) = keep.command else {
            panic!("expected inbox")
        };
        assert!(keep.keep_video);
        assert!(!keep.discard_video);

        let discard = Cli::try_parse_from([
            "voxray",
            "inbox",
            "--recording",
            "/tmp/call.mov",
            "--discard-video",
            "--non-interactive",
        ])
        .unwrap();
        let Commands::Inbox(discard) = discard.command else {
            panic!("expected inbox")
        };
        assert!(discard.discard_video);
        assert!(!discard.keep_video);
    }

    #[test]
    fn rejects_conflicting_video_retention_overrides() {
        assert!(
            Cli::try_parse_from(["voxray", "inbox", "--keep-video", "--discard-video",]).is_err()
        );
    }

    #[test]
    fn parses_transcribe_through_feedback() {
        let cli = Cli::try_parse_from([
            "voxray",
            "transcribe",
            "--recording",
            "/tmp/call.m4a",
            "--through",
            "feedback",
            "--non-interactive",
        ])
        .unwrap();
        let Commands::Transcribe(args) = cli.command else {
            panic!("expected transcribe")
        };
        assert_eq!(args.through, Some(TranscribeThroughArg::Feedback));
    }

    #[test]
    fn rejects_backward_pipeline_at_cli_boundary() {
        assert!(Cli::try_parse_from(["voxray", "transcribe", "--through", "inbox"]).is_err());
    }

    #[test]
    fn rejects_removed_listen_command() {
        assert!(Cli::try_parse_from(["voxray", "listen"]).is_err());
    }

    #[test]
    fn rejects_removed_profile_context_flags() {
        for flag in [
            "--call-type",
            "--subject-name",
            "--subject-role",
            "--source-language",
            "--call-goal",
        ] {
            assert!(Cli::try_parse_from(["voxray", "feedback", flag, "value"]).is_err());
        }
    }
}

#[derive(Debug, Subcommand)]
pub enum JobCommand {
    /// Accept a JSON request and preserve a private source copy
    Submit {
        #[arg(long)]
        request: PathBuf,
    },
    /// Read saved state, including artifacts after a failed stage
    Status {
        #[arg(long)]
        id: String,
    },
    /// Execute or retry unfinished import and transcription stages
    Run {
        #[arg(long)]
        id: String,
    },
}
