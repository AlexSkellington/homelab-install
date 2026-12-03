# HomeLab setup launcher — prepared for publication

Only `windows.ps1` and a copy of this README belong in the proposed public
`AlexSkellington/homelab-install` repository. Do not copy the parent repository,
its history, profiles, installer assets, or credentials into that repository.

The public launcher contains generic Windows setup code and the GitHub repository
name. It installs Git and GitHub CLI through winget, opens GitHub sign-in only
when needed, downloads the private installer, and runs OpenCode setup. Windows
may request elevation while installing prerequisites. Existing machine settings
remain managed by the private installer.

**Not published yet.** Once the two-file launcher repository is published, the
first-run command will be:

```powershell
& ([scriptblock]::Create((irm 'https://raw.githubusercontent.com/AlexSkellington/homelab-install/main/windows.ps1')))
```

No separate prerequisite commands, clone commands, or terminal restart are needed
on a normal Windows installation with App Installer. The launcher updates the
current console's PATH as well as relying on the installer's saved user PATH.

The source repository stays private. A first-time user must sign in to a GitHub
account with access. Publishing this launcher does **not** make private code
available without authentication. An entirely login-free install would require
a separately reviewed public distribution of the installable bundle.

For local validation without running the full installer:

```powershell
& ./windows.ps1 -Check
```

That checks the downloaded bundle and registers the update command; prerequisites
and browser sign-in can still run if needed. The integration tests in the private
repository use stubs and do not install prerequisites or authenticate.
