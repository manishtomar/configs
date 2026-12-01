# Setting up a new Mac

Everything needed to rebuild my personal Mac. Config files here are **copies**:
`setup.sh` copies them into `$HOME` (no symlinks). Editing a file in `$HOME`
does not change this repo, and editing this repo does not change `$HOME`.

| File | Purpose |
|---|---|
| `setup.sh` | Run on the **new** Mac. Installs everything and copies the configs. Idempotent: safe to re-run. |
| `snapshot.sh` | Run on the **old** Mac to refresh the copies in this repo (zshrc, vimrc, .vim, ghostty, iTerm2 prefs). |
| `Brewfile` | CLI tools, apps (casks) and Mac App Store apps. Edited by hand. |
| `macos.sh` | macOS preferences (keyboard, trackpad, Dock, Finder, auto light/dark appearance). Called by `setup.sh`. |
| `.gitconfig` | Git aliases/settings. Name/email go in `~/.gitconfig.local` (created by `setup.sh`). |
| `.zshrc`, `.vimrc`, `.vim/` | Shell and editor configs. |
| `zsh/manish.zsh` | Personal zsh customisations (spaceship prompt, PATH, aliases, functions). Installed to `~/.oh-my-zsh/custom/`. Curated by hand; work-only parts removed. |
| `bin/` | Personal scripts. Copied to `~/bin` (on `PATH`). |
| `ghostty/config` | Ghostty config. |
| `iterm2/com.googlecode.iterm2.plist` | iTerm2 prefs and profiles, with machine-specific state removed. |

Replaced files are backed up to `~/.config-backups/<timestamp>/` before being overwritten.

> This repo is **public**. Never commit secrets, SSH keys, tokens or work settings.
> Run `git diff` after `snapshot.sh` and check it before committing.

---

## On the new Mac

### 1. macOS first-run
1. Sign in with the **personal** Apple ID during setup (iCloud).
2. System Settings → General → Software Update: install updates.
3. Open the **App Store** app and sign in. This is needed for the `mas` entries in the Brewfile.
   The App Store sign-in can't be scripted.

### 2. Get this repo
Open **Terminal.app**, not iTerm2, and run:
```bash
xcode-select --install          # click Install in the dialog and wait for it to finish
mkdir -p ~/src && git clone https://github.com/manishtomar/configs.git ~/src/configs
```

### 3. Run the setup script
```bash
cd ~/src/configs
./setup.sh             # as your normal user; do NOT use sudo
# or skip the prompts: GIT_NAME="Manish Tomar" GIT_EMAIL="you@personal.com" ./setup.sh
```
It installs, in order: Command Line Tools check, Homebrew, everything in the `Brewfile`, oh-my-zsh and
the spaceship theme, copies of the dotfiles, `zsh/manish.zsh`, `bin/` scripts and the ghostty config, `~/.gitconfig.local`, Vim plugins
(Vundle), iTerm2 preferences and macOS preferences.

You will be asked for your password for Homebrew and some casks.
If anything fails (network, App Store not signed in, iTerm2 running), fix it and **re-run `./setup.sh`**.
Steps that are already done are skipped.

### 4. Manual sign-ins (these can't be automated)
- [ ] **1Password**: sign in to the **personal** account. Enable Settings → Developer →
      "Integrate with 1Password CLI" and, if wanted, the "SSH agent".
- [ ] **Firefox**: sign in to Firefox Sync (bookmarks, extensions, settings, history).
- [ ] **Chrome**: sign in with the personal Google account.
- [ ] **Raycast**: import the settings exported from the old Mac
      (old Mac: Raycast Settings → Advanced → Export; new Mac: Import).
- [ ] **GoLand**: JetBrains account → Settings Sync, or import settings exported from the old Mac.
- [ ] **Obsidian**: open the vault from Dropbox/iCloud/Obsidian Sync.
- [ ] **Dropbox**, **Google Drive**, **Spotify**, **WhatsApp**: sign in.
- [ ] Grant permissions as prompted: Accessibility (Raycast), Full Disk Access (iTerm2/Ghostty, if needed).

### 5. SSH key and GitHub
Create a **new** key. Don't copy keys from the work laptop.
```bash
ssh-keygen -t ed25519 -C "you@personal.com"     # or generate/store it in 1Password
gh auth login                                     # choose SSH, upload the new key
ssh -T git@github.com
```
`.gitconfig` rewrites `https://github.com/` to SSH, so GitHub clones need this key.

### 6. Finish
- Restart iTerm2 if it was open, then check Settings → Profiles.
- Log out and back in so the keyboard/trackpad settings fully apply.
- Microsoft keyboard: the Cmd/Option swap is already set by `macos.sh`. It applies once that keyboard is
  connected (unplug/replug it, or log out and back in). Check it in System Settings → Keyboard →
  Keyboard Shortcuts → Modifier Keys (pick the Microsoft keyboard). If it isn't swapped, set it there.
  A different receiver or Bluetooth can report a different product ID.
- Set the default browser: System Settings → Desktop & Dock → Default web browser.

---

## Updating this repo later (from either Mac)
```bash
./snapshot.sh          # refresh copies from the current machine
git diff               # review: no secrets, no work-specific settings
git commit -am "update configs" && git push
```
`snapshot.sh` does not touch `.gitconfig`, `Brewfile`, `macos.sh`, `zsh/manish.zsh` or `bin/`, because those
are curated to keep work-specific content out. Edit those by hand.
To see packages installed since the last update, run `brew leaves` and `brew list --cask`.

## Legacy files
`.bashrc`, `.bash_profile`, `.gvimrc`, `.screenrc`, `.pythonrc`, `git-completion.bash`, `git-prompt.sh`,
`gitparse.sh`, `python.vim`, `itermprofile.json` are from the older bash-based setup. `setup.sh` doesn't
install them.
