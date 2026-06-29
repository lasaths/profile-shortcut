# Example: Integrating Git Commands into your PowerShell Profile
# Add this to your Microsoft.PowerShell_profile.ps1

# ============================================
# 1. Multi-Account Configuration (add at top of profile)
# ============================================
#
# PERFORMANCE NOTE: This uses lazy evaluation to minimize profile load impact.
# Path strings are stored here; directory scanning only occurs when git commands run.

$MyGitHub = Join-Path $env:USERPROFILE 'GitHub'

# Multiple git account directories for fleet commands (lazy evaluation)
# Only scanned when git commands are actually called
$MyGitRootRaw = @(
    $MyGitHub,                              # Primary GitHub account
    Join-Path $env:USERPROFILE 'Projects',  # Projects directory  
    Join-Path $env:USERPROFILE 'Developer', # Developer directory
    Join-Path $env:USERPROFILE 'repos'      # repos directory
)

# ============================================
# 2. Git Handler Functions (add before function my)
# ============================================

function Invoke-GitPullAll {
    Write-Host 'Pulling all repos...' -ForegroundColor Cyan
    
    # Collect all repos from all git root directories (lazy evaluation)
    $allRepoPaths = @()
    foreach ($root in $MyGitRootRaw) {
        if (Test-Path $root -PathType Container) {
            $allRepoPaths += Get-ChildItem -Path $root -Directory
        }
    }
    
    $totalRepos = $allRepoPaths.Count
    $results = @()
    $skipped = @()
    $checkedRepos = 0
    
    foreach ($repo in $allRepoPaths) {
        $checkedRepos++
        $name = $repo.Name
        $path = $repo.FullName
        
        # Skip if not a git repo
        if (-not (Test-Path (Join-Path $path '.git'))) { continue }
        
        # Show progress
        $progress = [math]::Round(($checkedRepos / $totalRepos) * 100)
        Write-Progress -Activity 'Pulling repositories' -Status "Processing $checkedRepos of $totalRepos" -PercentComplete $progress

        $out = git -C $path pull --ff-only 2>&1
        $status = if ($LASTEXITCODE -ne 0) { 'skipped' }
                  elseif ($out -match 'Already up to date') { 'up to date' }
                  else { 'updated' }
        $results += [pscustomobject]@{ Name = $name; Status = $status }
    }
    
    # Complete the progress display
    Write-Progress -Activity 'Pulling repositories' -Completed
    
    Write-Host ''
    foreach ($r in ($results | Sort-Object Name)) {
        Write-Host ("  {0,-36} " -f $r.Name) -NoNewline
        switch ($r.Status) {
            'updated'    { Write-Host 'updated' -ForegroundColor Green }
            'up to date' { Write-Host 'up to date' -ForegroundColor DarkGray }
            'skipped'    { Write-Host 'SKIPPED (not fast-forward)' -ForegroundColor Red; $skipped += $r.Name }
        }
    }
    if ($skipped.Count -gt 0) {
        Write-Host ("  {0} repo(s) need manual attention:" -f $skipped.Count) -ForegroundColor Red
        $skipped | ForEach-Object { Write-Host ("    - {0}" -f $_) -ForegroundColor Yellow }
    }
    Write-Host ''
}

function Invoke-GitOpenChanges {
    Write-Host 'Scanning repos for changes...' -ForegroundColor Cyan
    
    $reposWithChanges = @{}
    
    # Collect all repos from all git root directories (lazy evaluation)
    $allRepoPaths = @()
    foreach ($root in $MyGitRootRaw) {
        if (Test-Path $root -PathType Container) {
            $allRepoPaths += Get-ChildItem -Path $root -Directory
        }
    }
    
    # Fast parallel scan of all repos
    $allRepos = $allRepoPaths | ForEach-Object -Parallel {
        $repoName = $_.Name
        $repoPath = $_.FullName
        $gitDir = Join-Path $repoPath '.git'
        
        if (Test-Path $gitDir) {
            $changes = git -C $repoPath status --porcelain 2>$null
            if ($changes) {
                $changeCount = ($changes -split '\n').Count
                $branch = git -C $repoPath rev-parse --abbrev-ref HEAD 2>$null
                @{
                    Repo = $repoName
                    Changes = $changeCount
                    Branch = $branch
                }
            }
        }
    } | Where-Object { $_ -ne $null }
    
    if ($allRepos.Count -eq 0) {
        Write-Host 'No repos with open changes' -ForegroundColor DarkGray
    } else {
        Write-Host "Found $($allRepos.Count) repos with changes:" -ForegroundColor Cyan
        Write-Host ""
        
        foreach ($repo in ($allRepos | Sort-Object { $_.Repo })) {
            Write-Host ("  {0,-36} " -f $repo.Repo) -NoNewline
            if ($repo.Changes -lt 10) {
                Write-Host "$($repo.Changes) file(s)" -ForegroundColor DarkGray
            } else {
                Write-Host "$($repo.Changes) file(s)" -ForegroundColor Red
            }
        }
        Write-Host ""
    }
}

function Invoke-GitStatusAll {
    Write-Host 'Getting git status for all repos...' -ForegroundColor Cyan
    
    # Collect all repos from all git root directories (lazy evaluation)
    $allRepoPaths = @()
    foreach ($root in $MyGitRootRaw) {
        if (Test-Path $root -PathType Container) {
            $allRepoPaths += Get-ChildItem -Path $root -Directory
        }
    }
    
    $allStatus = @()
    
    # Fast parallel scan of all repos
    $allRepos = $allRepoPaths | ForEach-Object -Parallel {
        $repoName = $_.Name
        $repoPath = $_.FullName
        $gitDir = Join-Path $repoPath '.git'
        
        if (Test-Path $gitDir) {
            $status = git -C $repoPath status --porcelain 2>$null
            $branch = git -C $repoPath rev-parse --abbrev-ref HEAD 2>$null
            @{
                Repo = $repoName
                Branch = $branch
                Status = $status
                HasChanges = (-not [string]::IsNullOrWhiteSpace($status))
            }
        }
    } | Where-Object { $_ -ne $null }
    
    $withChanges = $allStatus | Where-Object { $_.HasChanges }
    $noChanges = $allStatus | Where-Object { -not $_.HasChanges }
    
    if ($withChanges.Count -eq 0) {
        Write-Host 'All repos clean' -ForegroundColor Green
    } else {
        Write-Host "Repos with changes ($($withChanges.Count)):" -ForegroundColor Yellow
        foreach ($repo in ($withChanges | Sort-Object { $_.Repo })) {
            Write-Host "  $($repo.Repo) [$($repo.Branch)]" -ForegroundColor Yellow
        }
        Write-Host ""
    }
    
    Write-Host "Clean repos ($($noChanges.Count)):" -ForegroundColor Green
    foreach ($repo in ($noChanges | Sort-Object { $_.Repo })) {
        Write-Host "  $($repo.Repo) [$($repo.Branch)]" -ForegroundColor Gray
    }
    Write-Host ""
}

# ============================================
# 2. Update $MyGroupOrder and $MyGroupMeta
# ============================================

$MyGroupOrder = @('your-existing-groups', 'git')  # Add 'git' to your existing groups

$MyGroupMeta = @{
    # your existing groups...
    git = @{ Tagline = 'repo maintenance'; SingleAction = $false }
}

# ============================================  
# 3. Add git commands to $MyCommands
# ============================================

git = @{
    pull   = @{ Desc = 'Fast-forward pull every repo'; Special = 'pullall' }
    open   = @{ Desc = 'Show repos with uncommitted changes'; Special = 'gitopen' }
    status = @{ Desc = 'Show git status for all repos'; Special = 'gitstatus' }
}

# ============================================
# 4. Wire special handlers in function my
# ============================================

# Inside your function my, add these handler checks:
# (Add them before the final Invoke-MyRegistryCommand call)

if ($entry.Special -eq 'pullall') { 
    Invoke-GitPullAll
    return 
}
if ($entry.Special -eq 'gitopen') { 
    Invoke-GitOpenChanges
    return 
}
if ($entry.Special -eq 'gitstatus') { 
    Invoke-GitStatusAll
    return 
}

# ============================================
# 5. Test your new commands
# ============================================

# Reload your profile
. $PROFILE

# Test the commands
my git pull      # Should pull all repos
my git open      # Should show repos with changes
my git status    # Should show full git status
my git           # Should show git group help
