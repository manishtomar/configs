#!/usr/bin/env bash
# Bootstrap a new personal Mac from this repo.
# Idempotent: every step checks current state first, so it is safe to re-run.
# Config files are COPIED (not symlinked). If a target exists and differs, the old
# file is backed up to ~/.config-backups/<timestamp>/ before being replaced.
#
# Run it from Terminal.app (not iTerm2) so the iTerm2 preferences can be applied.
# Optional env vars: GIT_NAME, GIT_EMAIL (skip the git identity prompt).
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "Don't run this with sudo. Run it as your normal user: ./setup.sh" >&2
  echo "(Homebrew and some installers will ask for your password when needed.)" >&2
  exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
BACKUP_DIR="$HOME/.config-backups/$(date +%Y%m%d-%H%M%S)"

# Use a clean git config for clones done by this script, so the copied
# ~/.gitconfig (https -> ssh rewrite) doesn't break them before SSH keys exist.
export GIT_CONFIG_GLOBAL=/dev/null

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*"; }

# install_file <src-in-repo> <dest>: copy if missing or different (backing up the old one)
install_file() {
  local src=$1 dest=$2
  mkdir -p "$(dirname "$dest")"
  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    echo "  unchanged: $dest"
    return
  fi
  if [[ -e "$dest" ]]; then
    local bak="$BACKUP_DIR/${dest#"$HOME"/}"
    mkdir -p "$(dirname "$bak")"
    cp -p "$dest" "$bak"
    echo "  backed up: $dest -> $bak"
  fi
  cp "$src" "$dest"
  echo "  installed: $dest"
}

# ---------------------------------------------------------------------------
log "Xcode Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
  echo "  already installed"
else
  xcode-select --install || true
  warn "Finish the Command Line Tools installer dialog, then re-run: $0"
  exit 1
fi

# ---------------------------------------------------------------------------
log "Homebrew"
if [[ -x /opt/homebrew/bin/brew ]]; then
  echo "  already installed"
else
  # The installer in NONINTERACTIVE mode only uses `sudo -n` (it never prompts), so it
  # fails with "Insufficient permissions" unless sudo credentials are already cached.
  if ! id -Gn | tr ' ' '\n' | grep -qx admin; then
    warn "User '$USER' is not an Administrator. Enable it in System Settings > Users & Groups, then re-run."
    exit 1
  fi
  echo "  Homebrew needs your password (only to create /opt/homebrew):"
  sudo -v
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

if ! grep -qs 'brew shellenv' "$HOME/.zprofile"; then
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
  echo "  added brew shellenv to ~/.zprofile"
fi

# ---------------------------------------------------------------------------
log "Brew packages, apps and Mac App Store apps (Brewfile)"
if brew bundle check --file="$REPO/Brewfile" >/dev/null 2>&1; then
  echo "  everything already installed"
else
  brew bundle --file="$REPO/Brewfile" \
    || warn "Some Brewfile entries failed (Mac App Store apps need App Store sign-in). Re-run later."
fi

# ---------------------------------------------------------------------------
log "oh-my-zsh + spaceship theme"
if [[ -d "$HOME/.oh-my-zsh" ]]; then
  echo "  oh-my-zsh already installed"
else
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
if [[ -d "$ZSH_CUSTOM/themes/spaceship-prompt" ]]; then
  echo "  spaceship already installed"
else
  git clone --depth=1 https://github.com/spaceship-prompt/spaceship-prompt.git "$ZSH_CUSTOM/themes/spaceship-prompt"
fi
ln -sfn "$ZSH_CUSTOM/themes/spaceship-prompt/spaceship.zsh-theme" "$ZSH_CUSTOM/themes/spaceship.zsh-theme"

# ---------------------------------------------------------------------------
log "Dotfiles (copied)"
install_file "$REPO/.zshrc"            "$HOME/.zshrc"
install_file "$REPO/.vimrc"            "$HOME/.vimrc"
install_file "$REPO/.gitconfig"        "$HOME/.gitconfig"
install_file "$REPO/.gitignore_global" "$HOME/.gitignore_global"
while IFS= read -r -d '' f; do
  install_file "$f" "$HOME/.vim/${f#"$REPO/.vim/"}"
done < <(find "$REPO/.vim" -type f ! -name .DS_Store -print0)
install_file "$REPO/ghostty/config" "$HOME/Library/Application Support/com.mitchellh.ghostty/config"
install_file "$REPO/zsh/manish.zsh" "$HOME/.oh-my-zsh/custom/manish.zsh"
for f in "$REPO"/bin/*; do
  install_file "$f" "$HOME/bin/$(basename "$f")"
  chmod +x "$HOME/bin/$(basename "$f")"
done

# ---------------------------------------------------------------------------
log "Git identity (~/.gitconfig.local)"
if [[ -f "$HOME/.gitconfig.local" ]]; then
  echo "  already exists, leaving it alone"
else
  name=${GIT_NAME:-}
  email=${GIT_EMAIL:-}
  [[ -z $name ]]  && read -rp "  git user.name: "  name
  [[ -z $email ]] && read -rp "  git user.email (personal): " email
  printf '[user]\n    name = %s\n    email = %s\n' "$name" "$email" > "$HOME/.gitconfig.local"
  echo "  created ~/.gitconfig.local"
fi

# ---------------------------------------------------------------------------
log "Vim plugins (Vundle)"
if [[ -d "$HOME/.vim/bundle/Vundle.vim" ]]; then
  echo "  Vundle already installed"
else
  git clone --depth=1 https://github.com/VundleVim/Vundle.vim.git "$HOME/.vim/bundle/Vundle.vim"
fi
# Installs only missing plugins; no-op if all present.
vim -E -s -u "$HOME/.vimrc" +PluginInstall +qall </dev/null >/dev/null 2>&1 || true
echo "  plugins in sync"

# ---------------------------------------------------------------------------
log "iTerm2 preferences (merged into existing prefs)"
if pgrep -xq iTerm2; then
  warn "iTerm2 is running; quit it (and run this from Terminal.app) to apply its prefs. Skipping."
else
  /usr/bin/python3 - "$REPO/iterm2/com.googlecode.iterm2.plist" <<'PY'
import plistlib, subprocess, sys
domain = "com.googlecode.iterm2"
saved = plistlib.load(open(sys.argv[1], "rb"))
try:
    cur = plistlib.loads(subprocess.run(["defaults", "export", domain, "-"],
                                        check=True, capture_output=True).stdout)
except subprocess.CalledProcessError:
    cur = {}
if all(k in cur and cur[k] == v for k, v in saved.items()):
    print("  unchanged")
else:
    cur.update(saved)
    subprocess.run(["defaults", "import", domain, "-"], input=plistlib.dumps(cur), check=True)
    print("  applied %d keys" % len(saved))
PY
fi

# ---------------------------------------------------------------------------
log "macOS preferences"
bash "$REPO/macos.sh"

# ---------------------------------------------------------------------------
log "Done"
[[ -d "$BACKUP_DIR" ]] && echo "  Backups of replaced files: $BACKUP_DIR"
echo "  Continue with the manual steps in $REPO/README.md"
