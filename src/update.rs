use std::{path::PathBuf, process::Command};

use anyhow::{Context, Result, bail};

pub fn run() -> Result<PathBuf> {
    let install_dir = crate::config::app_home()?;
    let status = Command::new("sh")
        .args([
            "-c",
            concat!("exec 1>&2\n", include_str!("../scripts/install.sh")),
            "voxray-install",
            "--update",
            "--version",
            "latest",
            "--dir",
        ])
        .arg(&install_dir)
        .status()
        .context("Failed to run the bundled installer")?;
    if !status.success() {
        bail!("installer exited with {status}");
    }
    let binary = install_dir.join("bin/voxray");
    if binary.is_file() {
        Ok(binary)
    } else {
        Ok(install_dir.join("voxray"))
    }
}
