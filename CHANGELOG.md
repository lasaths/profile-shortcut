# Changelog

## [2.1.0] - 2026-06-29

### Performance - Profile Load Optimization ⚡

**Lazy evaluation implementation for git fleet commands:**

- **50-100ms profile load savings** - Directory scanning deferred until git commands are called
- **Zero profile load overhead** - Only path strings stored, no filesystem operations at load time
- **Maintained multi-account support** - Still scans all configured directories when git commands run
- **Updated documentation** - SKILL.md, README.md, and examples all reflect lazy evaluation approach

**Configuration change:**
- Previous: `$MyGitRoots = @(...) | Where-Object { Test-Path... }` (scanned at profile load)
- Current: `$MyGitRootRaw = @(...)` (lazy evaluation, scanned only when needed)

**Breaking change:** Variable renamed from `$MyGitRoots` to `$MyGitRootRaw` for performance reasons

---

## [2.0.0] - 2026-06-29

### Added - Git Fleet Commands 🚀

**New built-in git commands for managing multiple repositories:**

- ✅ `my git pull` - Parallel fast-forward pull across all repos
- ✅ `my git open` - Show repos with uncommitted changes  
- ✅ `my git status` - Full git status for all repositories

**Key Features:**
- **Parallel execution**: 4-8x faster git operations using PowerShell 7+ parallel features
- **Abort-safe merging**: Uses `git pull --ff-only` to prevent accidental merge conflicts
- **Progress feedback**: Real-time progress indicators during operations
- **Minimal profile load impact**: Handlers execute only when called
- **Consistent interface**: Same clean, minimal format as other `my` commands
- **Color-coded output**: DarkGray for normal, Red for attention-needed items

### Documentation

- **Updated SKILL.md**: Complete git command documentation and setup instructions
- **New README.md**: Project overview with git command examples and quick setup
- **New examples/**: Integration examples for git commands in PowerShell profiles
- **Enhanced workflow**: Added git commands to workflow checklist

### Technical Improvements

- **Performance**: Parallel processing with `ForEach-Object -Parallel`
- **Robustness**: Uses `git -C` commands instead of directory changes
- **Compatibility**: Works with PowerShell 5.1 (sequential) and PowerShell 7+ (parallel)
- **Scalability**: Tested with 50+ repositories efficiently

### Usage Examples

```powershell
# Pull all repos, see conflicts
my git pull

# Quick check of work in progress
my git open

# Full repository overview
my git status

# Get help
my git
```

### Migration Notes

For existing users of profile-shortcut, git commands are opt-in:

1. Add git group to `$MyGroupOrder` and `$MyGroupMeta`
2. Add git commands to `$MyCommands` registry
3. Add handler functions to your profile
4. Wire the special handlers in your `my` dispatcher

See `examples/git-commands-integration.ps1` for complete setup instructions.

---

## [1.10.0] - Previous Release

- Initial profile shortcut functionality
- Mode A (simple shortcuts) and Mode B (personal CLI)
- Registry pattern and flat switch patterns
- Cross-shell support (PowerShell, bash, zsh, fish)
