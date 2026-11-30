#!/usr/bin/env bash
# Run on the OLD (office) Mac to refresh the copies in this repo.
# Safe to re-run: it just overwrites the copies with the current versions.
# This repo is public, so review `git diff` before committing.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO"

echo "==> zshrc (hardcoded \$HOME path replaced with \$HOME)"
sed "s|$HOME|\$HOME|g" "$HOME/.zshrc" > .zshrc

echo "==> vimrc + ~/.vim (without plugin bundle)"
cp "$HOME/.vimrc" .vimrc
rsync -a --delete --exclude 'bundle/' --exclude '.DS_Store' "$HOME/.vim/" .vim/

echo "==> ghostty"
mkdir -p ghostty
cp "$HOME/Library/Application Support/com.mitchellh.ghostty/config" ghostty/config

echo "==> iTerm2 preferences (machine-specific/state keys stripped)"
mkdir -p iterm2
defaults export com.googlecode.iterm2 - | /usr/bin/python3 -c '
import plistlib, sys, datetime
d = plistlib.loads(sys.stdin.buffer.read())
drop_prefixes = ("NoSync", "NSWindow Frame", "NSNav", "NSSplitView", "NSToolbar", "SU", "iTerm Version")
out = {k: v for k, v in d.items()
       if not k.startswith(drop_prefixes) and not isinstance(v, datetime.datetime)}
sys.stdout.buffer.write(plistlib.dumps(out, sort_keys=True))
' > iterm2/com.googlecode.iterm2.plist

echo
echo "Not auto-copied (maintained by hand): .gitconfig, Brewfile, macos.sh, zsh/manish.zsh, bin/"
echo "  compare: diff ~/.gitconfig $REPO/.gitconfig"
echo "           diff ~/.oh-my-zsh/custom/manish.zsh $REPO/zsh/manish.zsh"
echo "  new brew packages: brew leaves; brew list --cask"
echo
git -C "$REPO" status --short
