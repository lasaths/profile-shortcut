---
name: profile-shortcut
description: >-
  Creates shell profile shortcuts that cd into a repo and run a README-derived
  command with forwarded args. Supports a simple one-function shortcut (Mode A)
  or an optional two-level personal CLI — my <group> <command> [args] (Mode B,
  PowerShell). Resolves repo paths from ~/GitHub or common folders, edits the
  user's default shell on Windows (PowerShell), macOS, and Linux (bash, zsh,
  fish). Use for terminal shortcuts, profile aliases, grouped personal commands,
  reload profile, or pass args to dotnet/npm/pnpm/cargo/docker.
metadata:
  author: lasaths
  version: "1.8.0"
  license: MIT
---

# Profile Shortcut

## Workflow checklist

```
- [ ] Simple shortcut (Mode A) OR extend `my` dispatcher (Mode B)?
- [ ] Mode A: command name + repo name | Mode B: group name + command name + target
- [ ] Resolve target path; verify it exists
- [ ] Detect platform and active shell
- [ ] Read target README → pick underlying command (or ask user)
- [ ] Mode A: add/replace flat function | Mode B: add switch branch + update help UI
- [ ] Reload profile in the same shell
- [ ] Test with a real invocation and flags (not only help / my / my <group>)
- [ ] If wrapping a .ps1 with param(), verify PositionalBinding=$false + ValueFromRemainingArguments
- [ ] Confirm: mode, shell, profile path, README source, usage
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
* Group multiple shortcuts under a personal CLI: `my <group> <command> [args]`
* Reload their shell profile
* Pass extra arguments to the underlying command

## Choose shortcut mode

| Mode | Use when |
|------|----------|
| **A — Simple shortcut** | One repo, one action, rarely grows |
| **B — `my` dispatcher** | Multiple repos/actions; user wants one entry point and grouped help |

**Decision rules:**

1. Read the profile first. If `function my` already exists → **extend Mode B** (add a group/command branch); do not add another top-level function for the same intent.
2. User asks for grouped, personal, or namespaced shortcuts → **Mode B**.
3. Single repo, single action, no existing `my` → offer both; default to **Mode A** unless the user prefers grouping.

Mode B is **PowerShell-only** today (colored help + `$args` forwarding). Mode A works on bash, zsh, fish, and PowerShell.

Concept for Mode B:

```text
my <group> <command> [args...]
```

- `my` — generic personal namespace (not user-specific)
- `<group>` — project family or area (e.g. framework, tooling, client work)
- `<command>` — short action (build, dev, migrate, test, …)
- `[args]` — forwarded to the real tool unchanged

User runs `my` alone for full help, `my <group>` for group-scoped help.

## Required first step

Gather fields based on mode. If the user already provided values, do not ask again.

### Mode A — Simple shortcut

1. **Command name** — the shortcut to type (e.g. `build-api`, `dev-site`).
2. **Repo name** — folder name (e.g. `MyApi`, `my-site`), not the full path.

```text
What should the shortcut be called, and which repo is it for?

Example:
Command name: build-api
Repo name: MyApi
```

### Mode B — `my` dispatcher

1. **Group name** — lowercase, short domain label (e.g. `api`, `web`, `tools`).
2. **Command name** — short verb/noun within that group (e.g. `build`, `dev`, `test`).
3. **Target** — repo folder name or full path (resolve like Mode A).

Group by **domain/intent**, not necessarily folder layout — a script inside repo A can live under group B if that matches how the user thinks about it.

If `AskQuestion` is available, use it to gather missing fields in one step (include mode choice when unclear).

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
   - **Mode A**: If a function/block with the same command name already exists, replace it entirely. Otherwise append at the end, preceded by one blank line if the file is not empty.
   - **Mode B**: If `function my` exists, read it and **extend** — add help entries plus outer/inner switch branches. Do not replace the whole dispatcher unless the user asks to restructure. If `my` does not exist, append the full skeleton (help helpers + dispatcher). Precede with one blank line if the file is not empty.
6. **Reload the profile** in the same shell (see Reloading below).
7. **Test the shortcut** by running a **real invocation with flags** in the shell (or explain if the agent's session cannot run it):
   - Mode A: e.g. `COMMAND_NAME -c Release`, not only bare `COMMAND_NAME` or `-?`
   - Mode B: e.g. `my GROUP COMMAND -flag value`, not only `my` or `my GROUP`
   - If the target is a `.ps1` with `param()` and subcommands, test a real subcommand — help can succeed while forwarding is broken.
8. **Confirm** what was added, which README snippet you used, profile path, shell, and mode used.

If profile editing fails (permissions, path not writable), show the snippet and manual steps as fallback.

## Preferred patterns by shell

Use the detected shell. Replace `COMMAND_NAME`, `REPO_PATH`, and `REPO_COMMAND`.

### PowerShell (Windows, or pwsh on macOS/Linux) — Mode A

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

## Personal subcommand CLI (`my`) — Mode B

PowerShell-only. Placeholders below — never bake real paths or commands into the skill.

### Naming conventions

| Piece | Rule | Examples |
|-------|------|----------|
| Dispatcher | Always `my` | `my` |
| Groups | lowercase, short | `api`, `web`, `tools`, `client` |
| Commands | short verbs/nouns | `build`, `dev`, `test`, `deploy`, `migrate` |

### UI guidelines

- Colored header with **`my`** highlighted (Cyan)
- Groups as section labels (Yellow or White)
- Rows: gray prefix + **cyan command** + gray description
- Usage line: `my <group> <command> [args]`
- Partial help: `my <group>` lists only that group's commands
- Unknown group/command: friendly `Write-Host` messages — avoid noisy `Write-Error`

### Skeleton template

Append or extend in `$PROFILE`. Replace `GROUP_NAME`, `COMMAND_NAME`, `REPO_PATH`, `REPO_COMMAND`, and description strings.

```powershell
function Write-MyCommand {
    param(
        [string] $Prefix,
        [string] $Command,
        [string] $Description
    )
    Write-Host $Prefix -NoNewline -ForegroundColor DarkGray
    Write-Host $Command -NoNewline -ForegroundColor Cyan
    Write-Host " $Description" -ForegroundColor DarkGray
}

function Show-MyGroupHelp {
    param([string] $Group)
    Write-Host ""
    Write-Host "  my " -NoNewline -ForegroundColor DarkGray
    Write-Host $Group -NoNewline -ForegroundColor Yellow
    Write-Host " — commands" -ForegroundColor DarkGray
    Write-Host ""
    switch ($Group) {
        'GROUP_NAME' {
            Write-MyCommand "    my GROUP_NAME " "COMMAND_NAME" "Short description"
            # Add more Write-MyCommand lines per command in this group
        }
    }
    Write-Host ""
    Write-Host "  Usage: my <group> <command> [args]" -ForegroundColor DarkGray
    Write-Host ""
}

function Show-MyHelp {
    Write-Host ""
    Write-Host "  " -NoNewline
    Write-Host "my" -NoNewline -ForegroundColor Cyan
    Write-Host " — personal shortcuts" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  GROUP_NAME" -ForegroundColor Yellow
    Write-MyCommand "    my GROUP_NAME " "COMMAND_NAME" "Short description"
    # Repeat group label + Write-MyCommand rows for each group
    Write-Host ""
    Write-Host "  Usage: my <group> <command> [args]" -ForegroundColor DarkGray
    Write-Host "         my <group>              group help" -ForegroundColor DarkGray
    Write-Host ""
}

function my {
    $RemainingArgs = @($args)

    if ($RemainingArgs.Count -eq 0) {
        Show-MyHelp
        return
    }

    switch ($RemainingArgs[0]) {
        'GROUP_NAME' {
            if ($RemainingArgs.Count -lt 2) {
                Show-MyGroupHelp 'GROUP_NAME'
                return
            }
            switch ($RemainingArgs[1]) {
                'COMMAND_NAME' {
                    $SubArgs = @($RemainingArgs | Select-Object -Skip 2)
                    Push-Location "REPO_PATH"
                    REPO_COMMAND @SubArgs
                    Pop-Location
                }
                default {
                    Write-Host "Unknown command: $($RemainingArgs[1])" -ForegroundColor Yellow
                    Show-MyGroupHelp 'GROUP_NAME'
                }
            }
        }
        default {
            Write-Host "Unknown group: $($RemainingArgs[0])" -ForegroundColor Yellow
            Show-MyHelp
        }
    }
}
```

### Register a new group or command

1. Add a `Write-MyCommand` row in `Show-MyHelp` under the group section label.
2. Add matching rows in `Show-MyGroupHelp` for that group.
3. Add an outer `switch` branch for the group (if new group) or an inner `switch` branch for the command.
4. Read the target README → set `REPO_PATH` and `REPO_COMMAND` in the branch body.

### Forward args to underlying tools

Inside a command branch, after `$SubArgs = @($RemainingArgs | Select-Object -Skip 2)`:

| Target | Pattern |
|--------|---------|
| dotnet / cargo / python | `dotnet build @SubArgs` (etc.) |
| npm / pnpm / yarn script | `npm run build -- @SubArgs` |
| docker | `docker compose up @SubArgs` |
| `.ps1` with `param()` | `& "REPO_PATH\scripts\tool.ps1" @SubArgs` — use `[CmdletBinding(PositionalBinding=$false)]` + `ValueFromRemainingArguments` on a **wrapper function**, not on `my` itself |

Always `Push-Location` / `Pop-Location` around the repo command when the tool expects to run from the repo root.

### PowerShell pitfalls (dispatcher)

These apply to **`my` itself** — different rules than Mode A `.ps1` wrappers:

1. **Use `$args`, not `param(ValueFromRemainingArguments)`** on `my` — otherwise flags like `-v` bind to common parameters instead of forwarding.
2. **No `[CmdletBinding]` on `my`** — same binding issue.
3. **Sub-args via `Select-Object -Skip 2`**, not array slicing like `$RemainingArgs[2..($RemainingArgs.Count - 1)]` — slicing breaks when an arg starts with `-`.
4. **`.ps1` wrappers** (when a branch calls a script directly): keep the existing Mode A pattern — `PositionalBinding = $false` + `ValueFromRemainingArguments` on a dedicated helper or inline before `& script.ps1`.
5. **No blank lines after backticks** in profile continuations — PowerShell line continuation breaks.

### Deprecated pattern

Flat per-repo functions (`build-api`, `dev-site`, …) remain valid for **Mode A** simple cases. If the user already has `my`, register new shortcuts under the dispatcher instead of adding more top-level functions — unless the user explicitly wants a standalone command.

### bash / zsh / fish

Mode B is not defined for Unix shells in this skill. Use Mode A per shell, or ask the user if they want a future `my()` dispatcher for their shell.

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

**Mode A** — show usage with the user's chosen command name:

```text
build-api
build-api -c Release
build-api --watch
```

**Mode B** — show grouped usage:

```text
my
my GROUP_NAME
my GROUP_NAME COMMAND_NAME
my GROUP_NAME COMMAND_NAME -c Release
my GROUP_NAME COMMAND_NAME --watch
```

## Style

Keep the answer practical and copy-paste friendly.

Use short explanations.

Assume the user wants the profile edited and the shortcut working immediately in their default terminal.

Always use the user's mode (A or B), command/group names, repo name, resolved path, README-derived command, detected shell, and profile path in the final summary.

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

**PowerShell — `my` drops flags or binds them incorrectly**

The dispatcher likely uses `param()` or `[CmdletBinding]` on `function my`. Remove both; use bare `$args` and `@($RemainingArgs | Select-Object -Skip 2)` for sub-args. Retest with `my GROUP COMMAND -flag value`.

**PowerShell — `my` fails when an forwarded arg starts with `-`**

Sub-args were probably collected with array slicing (`[2..$n]`). Switch to `@($RemainingArgs | Select-Object -Skip 2)`.

## Examples

**Windows (PowerShell) — Mode A**

User: Add shortcut `build-api` for repo `MyApi`.

1. Resolve `MyApi` → repo path under `GitHub\MyApi`
2. Read README → `dotnet build`
3. Edit `$PROFILE`, append function, run `. $PROFILE`
4. Test: `build-api -c Release`

**Windows (PowerShell) — Mode B**

User: Add `my api build` for repo `MyApi`.

1. Read `$PROFILE` — no existing `my`; use full skeleton
2. Group `api`, command `build`, resolve repo path
3. Read README → `dotnet build`
4. Add help rows + switch branches, reload `. $PROFILE`
5. Test: `my api build -c Release` (not only `my` or `my api`)

**Windows (PowerShell) — extend existing `my`**

User: Add `my web dev` for repo `my-site`.

1. Read `$PROFILE` — `function my` exists; extend, do not replace
2. Add `web` group (or new command under existing group) in help + switches
3. Read README → `pnpm dev`
4. Test: `my web dev --host`

**macOS (zsh) — Mode A**

User: Add shortcut `dev-site` for repo `my-site`.

1. Resolve `my-site` → `~/GitHub/my-site`
2. Read README → `pnpm dev`
3. Edit `~/.zshrc`, append function (helper + alias if name has hyphens), run `source ~/.zshrc`
4. Test: `dev-site`

**No README**

Ask the user which command to run, then proceed with profile edit.
