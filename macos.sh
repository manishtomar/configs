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
# Appearance: Auto (light by day, dark at night). macOS manages AppleInterfaceStyle itself.
set_default NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically bool true
# Trackpad: natural scrolling off, tap to click on
set_default NSGlobalDomain com.apple.swipescrolldirection bool false
set_default com.apple.AppleMultitouchTrackpad Clicking bool true
set_default com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking bool true
set_default NSGlobalDomain com.apple.mouse.tapBehavior int 1
# Trackpad: three-finger drag (System Settings > Accessibility > Pointer Control > Trackpad Options).
# Enabling it frees up 3 fingers, so swipe between desktops / Mission Control move to 4 fingers
# (0 = off for 3 fingers, 2 = on for 4 fingers), matching what System Settings does.
for tp in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad; do
  set_default "$tp" TrackpadThreeFingerDrag bool true
  set_default "$tp" TrackpadThreeFingerHorizSwipeGesture int 0
  set_default "$tp" TrackpadThreeFingerVertSwipeGesture int 0
  set_default "$tp" TrackpadFourFingerHorizSwipeGesture int 2
  set_default "$tp" TrackpadFourFingerVertSwipeGesture int 2
done
if [[ "$(defaults -currentHost read -g com.apple.trackpad.threeFingerDragGesture 2>/dev/null)" != 1 ]]; then
  defaults -currentHost write -g com.apple.trackpad.threeFingerDragGesture -bool true
  echo "  set currentHost com.apple.trackpad.threeFingerDragGesture = true"
fi
# Dock
set_default com.apple.dock autohide bool true dock
set_default com.apple.dock tilesize int 64 dock
# Finder: path bar, list view
set_default com.apple.finder ShowPathbar bool true finder
set_default com.apple.finder FXPreferredViewStyle string Nlsv finder
# Screenshots: no floating thumbnail preview after taking one
set_default com.apple.screencapture show-thumbnail bool false

# Microsoft keyboard (vendor 1118, product 1957): swap Cmd <-> Option on both sides.
# macOS stores this per keyboard model, so it only affects that keyboard (the built-in
# keyboard is untouched) and only takes effect while it is connected. Same as
# System Settings > Keyboard > Keyboard Shortcuts > Modifier Keys for that keyboard.
# Key codes: 0x7000000E2/E3 = left Option/Cmd, 0x7000000E6/E7 = right Option/Cmd.
kbd_map() { echo "<dict><key>HIDKeyboardModifierMappingSrc</key><integer>$1</integer><key>HIDKeyboardModifierMappingDst</key><integer>$2</integer></dict>"; }
KBD_KEY=com.apple.keyboard.modifiermapping.1118-1957-0
KBD_MAP=(
  "$(kbd_map 30064771303 30064771302)"  # R-Cmd    -> R-Option
  "$(kbd_map 30064771299 30064771298)"  # L-Cmd    -> L-Option
  "$(kbd_map 30064771302 30064771303)"  # R-Option -> R-Cmd
  "$(kbd_map 30064771298 30064771299)"  # L-Option -> L-Cmd
)
# Compare by writing the wanted value to a scratch domain and diffing the read-back.
TMP_DOMAIN=com.manish.macos-sh.tmp
defaults write "$TMP_DOMAIN" v -array "${KBD_MAP[@]}"
if [[ "$(defaults -currentHost read -g "$KBD_KEY" 2>/dev/null)" != "$(defaults read "$TMP_DOMAIN" v)" ]]; then
  defaults -currentHost write -g "$KBD_KEY" -array "${KBD_MAP[@]}"
  echo "  set Microsoft keyboard Cmd<->Option swap (reconnect the keyboard or log out to apply)"
fi
defaults delete "$TMP_DOMAIN" >/dev/null 2>&1 || true

(( changed_dock ))   && killall Dock   || true
(( changed_finder )) && killall Finder || true
echo "  (keyboard/trackpad changes may need a logout to fully apply)"
