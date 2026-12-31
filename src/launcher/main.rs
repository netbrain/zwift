#![cfg_attr(all(windows, not(debug_assertions)), windows_subsystem = "windows")]

use anyhow::{Context, Result, bail};
use std::os::windows::process::CommandExt;

fn main() -> Result<()> {
    let exe = std::fs::canonicalize("ZwiftApp.exe")
        .with_context(|| "Failed to locate Zwift executable")?;

    let mut cmd = std::process::Command::new(exe);
    std::env::args().skip(1).for_each(|arg| {
        cmd.raw_arg(arg);
    });

    let status = cmd.status().with_context(|| "Failed to launch Zwift")?;
    match status.code() {
        Some(0) => Ok(()),
        Some(code) => bail!("Zwift exited with code: {code}"),
        None => bail!("Zwift terminated without an exit code"),
    }
}
