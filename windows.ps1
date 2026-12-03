# Standalone first-run launcher. Contains no credentials or machine configuration.
# Run from the public homelab-install repository or its raw GitHub URL.
[CmdletBinding()]
param(
    [ValidateSet('opencode','hermes','both')][string]$Install = 'opencode',
    [switch]$Check,
    [string]$Profile
)

function Refresh-SetupPath {
    # Keep this process's entries, including tools supplied by a calling shell.
    $paths = @($env:Path, [Environment]::GetEnvironmentVariable('Path','Machine'),
        [Environment]::GetEnvironmentVariable('Path','User'))
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if (-not $root) { continue }
        $paths += Join-Path $root 'Git\cmd'
        $paths += Join-Path $root 'GitHub CLI'
    }
    $paths += Join-Path $env:USERPROFILE 'bin'
    $env:Path = (($paths -join ';') -split ';' | Where-Object { $_ } | Select-Object -Unique) -join ';'
}

function Install-SetupTool([string]$Command, [string]$Package) {
    Refresh-SetupPath
    if (Get-Command $Command -CommandType Application -ErrorAction SilentlyContinue) { return }
    if (-not (Get-Command winget -CommandType Application -ErrorAction SilentlyContinue)) {
        throw 'Windows App Installer (winget) is missing. Install App Installer from Microsoft Store, then rerun this same command.'
    }
    Write-Host "Installing $Package..." -ForegroundColor Cyan
    & winget install --id $Package --exact --source winget --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "$Package installation failed (exit $LASTEXITCODE). Rerun this command after resolving the installer error." }
    Refresh-SetupPath
    if (-not (Get-Command $Command -CommandType Application -ErrorAction SilentlyContinue)) {
        throw "$Package installed but its command could not be found. Close and reopen your terminal, then rerun this command."
    }
}

function Test-SetupAuthentication {
    # Windows PowerShell turns redirected native stderr into terminating errors
    # under Stop. A signed-out gh is an expected result, not a fatal setup error.
    $previous = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & gh auth status --hostname github.com *> $null
        return $LASTEXITCODE -eq 0
    } finally { $ErrorActionPreference = $previous }
}

function Start-HomeLabSetup {
    $ErrorActionPreference = 'Stop'
    Install-SetupTool 'git' 'Git.Git'
    Install-SetupTool 'gh' 'GitHub.cli'
    if (-not (Test-SetupAuthentication)) {
        Write-Host 'Sign in to GitHub in your browser. Your account needs access to the HomeLab repository.' -ForegroundColor Cyan
        & gh auth login --hostname github.com --git-protocol https --web
        if ($LASTEXITCODE -ne 0) { throw 'GitHub sign-in was cancelled or failed. Rerun this command to try again.' }
    }
    $repo = 'AlexSkellington/opencode-homelab'
    $sha = & gh api "repos/$repo/commits/main" --jq .sha
    if ($LASTEXITCODE -ne 0 -or "$sha" -notmatch '^[0-9a-f]{40}$') {
        throw 'Cannot access the HomeLab repository. Sign in with an account that has been granted access.'
    }
    $content = & gh api "repos/$repo/contents/install.ps1?ref=$sha" -H 'Accept: application/vnd.github.raw+json'
    if ($LASTEXITCODE -ne 0 -or -not $content) { throw 'GitHub installer download failed. No installer was started.' }
    $folder = Join-Path ([IO.Path]::GetTempPath()) ('homelab-setup-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $folder | Out-Null
    $file = Join-Path $folder 'install.ps1'
    try {
        [IO.File]::WriteAllText($file, ($content -join "`n"), [Text.UTF8Encoding]::new($false))
        $tokens = $null; $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($file, [ref]$tokens, [ref]$errors)
        if ($errors) { throw 'GitHub returned an invalid installer script. No installer was started.' }
        # Use the commit that supplied this script. Follow main on later updates.
        $arguments = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$file,'-Repository',$repo,
            '-Ref','main','-BundleCommit',$sha,'-Install',$Install,'-Update','-NoPause')
        if ($Check) { $arguments += '-Check' }
        if ($Profile) { $arguments += @('-Profile',$Profile) }
        & powershell.exe @arguments
        $code = $LASTEXITCODE
        if ($code -notin @(0,2)) { throw "HomeLab installation failed (exit $code)." }
    } finally {
        if ([IO.File]::Exists($file)) { [IO.File]::Delete($file) }
        [IO.Directory]::Delete($folder)
    }
    Refresh-SetupPath
    Write-Host 'Setup complete. You can now use: homelab-install -Install opencode -Update' -ForegroundColor Green
    $global:LASTEXITCODE = $code
}

# A pasted launcher must not terminate the user's PowerShell session with exit.
Start-HomeLabSetup
