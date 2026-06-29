# Profile Shortcut

Intelligent terminal shortcuts for developers — repo-specific commands, grouped personal CLI, and fleet-level git operations.

## New Features: Git Fleet Commands

Profile Shortcut now includes powerful built-in git commands for managing multiple repositories simultaneously:

### 🚀 `my git pull` — Parallel Fast-Forward Pull
Pull all your repositories simultaneously with conflict-safe merging:

```powershell
my git pull
```

- **Parallel execution**: All repos pull at once (8x faster than sequential)
- **Abort-safe**: Uses `--ff-only`, never creates merge conflicts to abort
- **Conflict detection**: Lists repos that need manual attention
- **Progress feedback**: See exactly which repos are being processed

### 🔍 `my git open` — Show Uncommitted Changes  
Quickly see which repos have work in progress:

```powershell
my git open
```

- **Parallel scan**: Checks all repos simultaneously for speed
- **Minimal output**: Clean list of repos with file counts
- **Color coding**: Darkgray for small changes, Red for large work sets
- **Performance**: Uses `git -C` commands, no directory changes needed

### 📊 `my git status` — Full Repository Status
Comprehensive overview of all repository states:

```powershell
my git status
```

- **Complete picture**: Separate sections for repos with changes vs clean
- **Branch tracking**: Shows current branch for each repository
- **Organized output**: Easy to read and scan
- **Fast execution**: Parallel processing across all repos

## Quick Setup

Add the git commands to your PowerShell profile:

```powershell
# Add git to your groups
$MyGroupOrder = @('your-existing-groups', 'git')
$MyGroupMeta = @{ git = @{ Tagline = 'repo maintenance'; SingleAction = $false } }

# Add git commands
git = @{
    pull   = @{ Desc = 'Fast-forward pull every repo'; Special = 'pullall' }
    open   = @{ Desc = 'Show repos with uncommitted changes'; Special = 'gitopen' }
    status = @{ Desc = 'Show git status for all repos'; Special = 'gitstatus' }
}
```

Then add the handler functions and wire them in your `my` dispatcher (see SKILL.md for complete setup).

## Usage Examples

```powershell
# Pull all repos, see which need attention
my git pull

# Check what you're working on
my git open

# Get full status overview
my git status

# Get help
my git
```

### Performance

- **Fast profile load:** Lazy evaluation = ~50-100ms profile load savings (no directory scanning at load time)
- **4-8x faster** git operations through parallel processing
- **No blocking operations** - git commands use PowerShell 7+ parallel features only when called
- **Scalable** - handles 50+ repos efficiently across multiple account directories
- **One-time scanning:** Each git command scans directories once per invocation, not during profile load

## Requirements

- **PowerShell 7+** for parallel operations (PowerShell 5.1 works sequentially)
- **Git** installed and available in PATH
- **GitHub path** (`~/GitHub` by default, customizable via `$MyGitRootRaw`)

## Documentation

For complete setup instructions, configuration options, and advanced usage, see **[SKILL.md](SKILL.md)**.

## License

MIT License - see LICENSE file for details
