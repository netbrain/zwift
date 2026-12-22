#![cfg_attr(all(windows, not(debug_assertions)), windows_subsystem = "windows")]

use std::os::windows::process::CommandExt;

fn fail(message: impl Into<String>) -> Result<(), Box<dyn std::error::Error>> {
    Err(std::io::Error::other(message.into()).into())
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let exe = match std::fs::canonicalize("ZwiftApp.exe") {
        Ok(path) => path,
        Err(error) => return fail(format!("Failed to locate ZwiftApp.exe: {error}")),
    };

    let mut cmd = std::process::Command::new(exe);
    std::env::args().skip(1).for_each(|arg| {
        cmd.raw_arg(arg);
    });

    let status = match cmd.status() {
        Ok(status) => status,
        Err(error) => return fail(format!("Failed to launch ZwiftApp.exe: {error}")),
    };

    match status.code() {
        Some(0) => Ok(()),
        Some(code) => fail(format!("ZwiftApp.exe exited with code: {code}")),
        None => fail("ZwiftApp.exe terminated without an exit code"),
    }
}
