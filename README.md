# Install HomeLab OpenCode on Windows

Paste this into PowerShell:

```powershell
& ([scriptblock]::Create((irm 'https://raw.githubusercontent.com/AlexSkellington/homelab-install/main/windows.ps1' -UseBasicParsing)))
```

The launcher uses Windows App Installer (`winget`) to install Git and GitHub CLI
if needed. If GitHub opens a browser, sign in with an account that has access to
`AlexSkellington/opencode-homelab`. Setup reuses your existing local machine settings.

Run `opencode` in the same console after setup. For future updates, use:

```powershell
homelab-install -Install opencode -Update
```

For local validation without running the full installer:

```powershell
& ./windows.ps1 -Check
```

That checks the downloaded bundle and registers the update command.
