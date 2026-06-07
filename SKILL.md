---
name: profile-shortcut
description: >-
  Creates shell profile shortcuts that cd into a repo and run a README-derived
  command with forwarded args. Asks for command name and repo name, resolves the
  repo path from ~/GitHub or common folders, then edits the user's default shell
  on Windows (PowerShell), macOS, and Linux (bash, zsh, fish). Use when the
  user wants a terminal shortcut, profile alias, build-api-style command,
  reload their shell profile, or pass extra args to dotnet/npm/pnpm/cargo/docker.
metadata:
  author: lasaths
  version: "1.7.0"
  license: MIT
---

# Profile Shortcut

## Workflow checklist

```
- [ ] Gather command name + repo name (AskQuestion if missing)
- [ ] Resolve repo name → folder path; verify it exists
- [ ] Detect platform and active shell
- [ ] Read repo README → pick command (or ask user)
- [ ] Edit the correct profile file (add or replace shortcut)
- [ ] Reload profile in the same shell
- [ ] Test the shortcut once (subcommand if .ps1 has param(), not only help)
- [ ] If shortcut wraps a .ps1 with param(), verify PositionalBinding=$false + ValueFromRemainingArguments
- [ ] Confirm: shell, profile path, README source, usage
```

## Purpose

Help the user create custom shell commands in their **default terminal profile** that jump into a specific repo folder and run a repo-dependent command.

Works on **Windows, macOS, and Linux** using whatever shell the user's terminal session uses (PowerShell, bash, zsh, or fish).

Examples of repo-dependent commands (typically found in README):

```text
dotnet build
npm run build
pnpm dev
python main.py
cargo build
docker compose up
```

## When to use this skill

Use this skill when the user wants to:

* Create a shortcut command in their terminal
* Add a function or alias to their shell profile
* Run a repo-specific command from a specific folder
* Make a command like `bapp`, `build-api`, `run-site`, or another custom name
* Reload their shell profile
* Pass extra arguments to the underlying command

## Required first step

Before writing the shortcut, ask the user for:

1. **Command name** — the shortcut to type in the terminal (e.g. `build-api`, `dev-site`).
2. **Repo name** — the folder name of the repo (e.g. `MyApi`, `my-site`), not the full path.

Example:

```text
What should the shortcut be called, and which repo is it for?

Example:
Command name: build-api
Repo name: MyApi
```

If the user already provided either value, do not ask again for that part.

If `AskQuestion` is available, use it to gather missing fields in one step.

## Resolve repo name to path

If the user gives a **full path** instead of a repo name, use it directly.

Otherwise resolve `REPO_NAME` by checking these locations **in order** (first match wins):

| Platform | Search paths |
|----------|--------------|
| Windows | `%USERPROFILE%\GitHub\REPO_NAME`, `%USERPROFILE%\Projects\REPO_NAME`, `%USERPROFILE%\Developer\REPO_NAME`, `%USERPROFILE%\repos\REPO_NAME` |
| macOS / Linux | `~/GitHub/REPO_NAME`, `~/Projects/REPO_NAME`, `~/Developer/REPO_NAME`, `~/repos/REPO_NAME` |

Run a directory check in the shell (e.g. `Test-Path` on Windows, `test -d` on Unix) before proceeding.

If no folder is found, ask the user for the full repo path.

After resolving the path, **verify the folder exists** before reading the README or editing any profile.

## Detect platform and shell

Run detection in the user's shell **before** choosing a profile file or function syntax.

### Windows

If the session is PowerShell (`$PSVersionTable` is set):

- Shell: **PowerShell**
- Profile: run `$PROFILE` to get the path
- Typical path: `~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1` (pwsh) or `~\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` (Windows PowerShell)

If the session is cmd or Git Bash on Windows, detect explicitly:

- **Git Bash / bash**: `~/.bashrc` or `~/.bash_profile`
- **PowerShell** is preferred when available; use bash only if that is the active shell

### macOS and Linux

Detect the **active shell** (not only login shell):

```bash
echo $0
# or
ps -p $$ -o comm=
```

Map to profile file:

| Shell | Profile file (check in order) |
|-------|-------------------------------|
| **zsh** | `~/.zshrc` (macOS default since Catalina) |
| **bash** | `~/.bashrc`; on macOS also check `~/.bash_profile` if `.bashrc` is missing or not sourced |
| **fish** | `~/.config/fish/config.fish` |

If `$SHELL` and the active shell disagree, use the **active shell** — that is what the user is running in their terminal.

Do not assume PowerShell on macOS/Linux unless the active session is PowerShell (`pwsh`).

## Determine the command from the README

After you have the resolved repo path, **read the repo README** to determine what command to run. Do not guess or assume a default like `dotnet build`.

1. Look for a README in the repo root, in this order:
   - `README.md`
   - `README.MD`
   - `readme.md`
   - `README`
   - `README.txt`
2. Read the file with the Read tool. If none exists, ask the user which command to run.
3. Extract candidate commands from common README sections:
   - Getting started / Quick start / Development / Running locally
   - Build / Compile / Test / Deploy
   - Code blocks in shell/bash/zsh/fish/powershell/cmd fences
   - Tables or bullet lists of npm/pnpm/yarn/dotnet/cargo/make/docker commands
4. Prefer commands that match the user's intent (e.g. "dev shortcut" → `pnpm dev`; "build shortcut" → `dotnet build`).
5. If multiple commands fit, pick the best match or ask the user to choose. Show what you found and which command you selected.
6. If the README has no runnable command, ask the user explicitly.

## Edit the profile directly

Do not only show a snippet — **edit the user's shell profile file** for them.

1. **Detect platform and shell** (see above).
2. **Resolve the profile path** for that shell.
3. **Create the profile if missing**:
   - PowerShell: `New-Item -ItemType File -Path $PROFILE -Force`
   - bash/zsh/fish: `mkdir -p "$(dirname PROFILE_PATH)"` then `touch PROFILE_PATH` if needed
4. **Read the existing profile** with the Read tool before editing.
5. **Add or update the shortcut**:
   - If a function/block with the same command name already exists, replace it entirely.
   - Otherwise append at the end, preceded by one blank line if the file is not empty.
6. **Reload the profile** in the same shell (see Reloading below).
7. **Test the shortcut** by running the command name once in the shell (or explain if the test cannot run in the agent's non-interactive session). If the target is a `.ps1` with `param()` and subcommands, test a real subcommand (e.g. `COMMAND_NAME build`), not only `-?` or `help` — help can succeed while subcommand forwarding is broken.
8. **Confirm** what was added, which README snippet you used, profile path, and shell used.

If profile editing fails (permissions, path not writable), show the snippet and manual steps as fallback.

## Preferred patterns by shell

Use the detected shell. Replace `COMMAND_NAME`, `REPO_PATH`, and `REPO_COMMAND`.

### PowerShell (Windows, or pwsh on macOS/Linux)

```powershell
function COMMAND_NAME {
    Push-Location "REPO_PATH"
    REPO_COMMAND @args
    Pop-Location
}
```

For npm scripts: `npm run build -- @args`

**Hyphenated names** (e.g. `build-api`): valid in PowerShell as-is.

**`.ps1` scripts with `param()`** (especially subcommand CLIs): use the call operator and explicit arg forwarding. A parameterless function with bare `@args` often passes `-?` / `help` but drops or mis-binds subcommand tokens.

```powershell
function COMMAND_NAME {
    [CmdletBinding(PositionalBinding = $false)]
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]] $RemainingArgs
    )
    Push-Location "REPO_PATH"
    & "REPO_PATH\path\to\script.ps1" @RemainingArgs
    Pop-Location
}
```

Read the script's `param()` block before choosing the wrapper. `PositionalBinding = $false` stops the function from consuming positional tokens; `ValueFromRemainingArguments` collects everything for `@RemainingArgs` splatting into the script.

### bash / zsh (macOS, Linux, Git Bash)

If `COMMAND_NAME` contains `-`, bash cannot define `build-api()` directly. Use a helper + alias:

```bash
__build_api() {
    ( cd "REPO_PATH" && REPO_COMMAND "$@" )
}
alias build-api='__build_api'
```

Replace `build-api` / `__build_api` with the user's command name and a valid helper name (hyphens → underscores in the helper).

If `COMMAND_NAME` has no hyphens:

```bash
COMMAND_NAME() {
    ( cd "REPO_PATH" && REPO_COMMAND "$@" )
}
```

For npm scripts: `npm run build -- "$@"`

Use absolute paths or `$HOME`-based paths. Quote paths that contain spaces.

### fish

```fish
function COMMAND_NAME
    cd "REPO_PATH"; and REPO_COMMAND $argv; cd -
end
```

For npm scripts: `npm run build -- $argv`

## Reloading the profile

After editing, reload in the **same shell type** you edited for. Do not only tell the user — run the reload command.

| Shell | Reload command |
|-------|----------------|
| PowerShell | `. $PROFILE` |
| bash | `source ~/.bashrc` or `source ~/.bash_profile` (whichever you edited) |
| zsh | `source ~/.zshrc` |
| fish | `source ~/.config/fish/config.fish` |

If reload fails, show the error and suggest opening a new terminal tab/window.

## Usage

Show usage with the user's chosen command name.

Example:

```text
build-api
build-api -c Release
build-api --watch
```

## Style

Keep the answer practical and copy-paste friendly.

Use short explanations.

Assume the user wants the profile edited and the shortcut working immediately in their default terminal.

Always use the user's command name, repo name, resolved path, README-derived command, detected shell, and profile path in the final summary.

Briefly cite which README section or snippet you used to pick the command.

## Common troubleshooting

**Command not found after edit**

Reload the profile (see table above) or open a new terminal.

**PowerShell — script execution blocked (Windows only)**

```powershell
Get-ExecutionPolicy
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Do not recommend system-wide policy changes unless the user explicitly asks.

**macOS — `.bashrc` not loaded**

macOS Terminal often sources `~/.bash_profile` instead. Edit whichever file is actually sourced, or add to `~/.bash_profile`:

```bash
[ -f ~/.bashrc ] && source ~/.bashrc
```

**Wrong shell detected**

Ask which terminal app and shell they use (Terminal.app/zsh, iTerm/zsh, Ubuntu/bash, Windows Terminal/PowerShell, etc.) and edit the matching profile.

**PowerShell — shortcut help works but subcommands fail**

The profile function likely uses bare `@args` without `PositionalBinding = $false` and `ValueFromRemainingArguments`. Replace with the `.ps1` wrapper pattern above, reload `$PROFILE`, then retest with a real subcommand — not only `-?` or `help`.

## Examples

**Windows (PowerShell)**

User: Add shortcut `build-api` for repo `MyApi`.

1. Resolve `MyApi` → `C:\Users\lasaths\GitHub\MyApi`
2. Read README → `dotnet build`
3. Edit `$PROFILE`, append function, run `. $PROFILE`
4. Test: `build-api -c Release`

**macOS (zsh)**

User: Add shortcut `dev-site` for repo `my-site`.

1. Resolve `my-site` → `~/GitHub/my-site`
2. Read README → `pnpm dev`
3. Edit `~/.zshrc`, append function (helper + alias if name has hyphens), run `source ~/.zshrc`
4. Test: `dev-site`

**No README**

Ask the user which command to run, then proceed with profile edit.
