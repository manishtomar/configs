#!/usr/bin/env bash
# macOS preferences captured from the office laptop. Idempotent: only writes
# values that differ, and only restarts Dock/Finder if something changed.
set -euo pipefail

changed_dock=0
changed_finder=0

# usage: set_default <domain> <key> <type> <value> [dock|finder]
set_default() {
  local domain=$1 key=$2 type=$3 value=$4 restart=${5:-}
  local want=$value current
  [[ $type == bool ]] && { [[ $value == true ]] && want=1 || want=0; }
  current=$(defaults read "$domain" "$key" 2>/dev/null || echo "__unset__")
  if [[ "$current" != "$want" ]]; then
    echo "  set $domain $key = $value (was: $current)"
    defaults write "$domain" "$key" "-$type" "$value"
    [[ $restart == dock ]] && changed_dock=1
    [[ $restart == finder ]] && changed_finder=1
  fi
  return 0
}

echo "==> macOS defaults"
# Keyboard
set_default NSGlobalDomain KeyRepeat int 2
set_default NSGlobalDomain InitialKeyRepeat int 15
# Appearance: dark mode
set_default NSGlobalDomain AppleInterfaceStyle string Dark
# Trackpad: natural scrolling off, tap to click on
set_default NSGlobalDomain com.apple.swipescrolldirection bool false
set_default com.apple.AppleMultitouchTrackpad Clicking bool true
set_default com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking bool true
set_default NSGlobalDomain com.apple.mouse.tapBehavior int 1
# Dock
set_default com.apple.dock autohide bool true dock
set_default com.apple.dock tilesize int 64 dock
# Finder: path bar, list view
set_default com.apple.finder ShowPathbar bool true finder
set_default com.apple.finder FXPreferredViewStyle string Nlsv finder

(( changed_dock ))   && killall Dock   || true
(( changed_finder )) && killall Finder || true
echo "  (keyboard/trackpad changes may need a logout to fully apply)"
