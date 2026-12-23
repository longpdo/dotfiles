#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

FAILED_SETTINGS=0

apply_setting() {
  if "$@"; then
    return 0
  else
    warn "Could not apply: $*"
    FAILED_SETTINGS=$((FAILED_SETTINGS + 1))
  fi
  return 0
}

apply_admin() {
  if sudo_available; then
    apply_setting sudo -n "$@"
  else
    warn "Administrator setting skipped: $*"
  fi
}

configure_hostname() {
  sudo_available || return 0

  local response host_name

  read -r -p "Change hostname? [y/N] " response || return 0
  case "$response" in
    [yY]|[yY][eE][sS]) ;;
    *) return 0 ;;
  esac

  read -r -p "Hostname (empty to keep): " host_name || return 0

  if [[ -n "$host_name" ]]; then
    if [[ ${#host_name} -le 63 && "$host_name" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]]; then
      apply_admin hostnamectl set-hostname "$host_name"
    else
      warn "Invalid hostname; skipped"
    fi
  fi
}

configure_general() {
  log "Changing General settings..."

  log "Reducing animation duration"
  apply_setting kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 0.5

  log "Opening files and folders with double click"
  apply_setting kwriteconfig6 --file kdeglobals --group KDE --key SingleClick false
}

configure_keyboard() {
  log "Changing Keyboard settings..."

  log "Setting fast keyboard repeat rate"
  apply_setting kwriteconfig6 --file kcminputrc --group Keyboard --key RepeatRate 30

  log "Setting short keyboard repeat delay"
  apply_setting kwriteconfig6 --file kcminputrc --group Keyboard --key RepeatDelay 180
}

configure_input_devices() {
  local device_type="$1"
  local pointer_speed="$2"
  local event properties vendor product name
  local found=0
  local -a config

  if [[ "${XDG_SESSION_TYPE:-}" != "wayland" ]]; then
    warn "Not running Wayland; skipping input device settings"
    return 0
  fi

  for event in /sys/class/input/event*; do
    [[ -e "$event" ]] || continue

    properties="$(udevadm info --query=property --path="$event" 2>/dev/null)" || continue

    grep -Fxq "ID_INPUT_${device_type^^}=1" <<< "$properties" || continue

    if [[ "$device_type" == "mouse" ]] &&
      grep -Fxq "ID_INPUT_TOUCHPAD=1" <<< "$properties"; then
      continue
    fi

    vendor="$(cat "$event/device/id/vendor" 2>/dev/null)" || continue
    product="$(cat "$event/device/id/product" 2>/dev/null)" || continue
    name="$(cat "$event/device/name" 2>/dev/null)" || continue

    [[ "$vendor" =~ ^[[:xdigit:]]+$ && "$product" =~ ^[[:xdigit:]]+$ ]] || continue
    [[ -n "$name" ]] || continue

    vendor="$((16#$vendor))"
    product="$((16#$product))"

    config=(kwriteconfig6 --file kcminputrc --group Libinput
      --group "$vendor" --group "$product" --group "$name")

    log "Configuring $device_type: $name"

    apply_setting "${config[@]}" --key PointerAcceleration "$pointer_speed"
    apply_setting "${config[@]}" --key NaturalScroll false

    if [[ "$device_type" == "touchpad" ]]; then
      apply_setting "${config[@]}" --key TapToClick true
      apply_setting "${config[@]}" --key ClickMethod 1
    fi

    found=$((found + 1))
  done

  if (( found == 0 )); then
    log "No $device_type devices found"
  fi
}

configure_mouse() {
  log "Changing Mouse settings..."

  configure_input_devices mouse 0.6
}

configure_trackpad() {
  log "Changing Trackpad settings..."

  configure_input_devices touchpad 0.4
}

configure_screenshots() {
  log "Changing screenshot behaviour..."

  have spectacle || return 0

  local desktop_dir="${HOME}/Desktop"

  if have xdg-user-dir; then
    desktop_dir="$(xdg-user-dir DESKTOP)"
  fi

  log "Saving screenshots to the desktop"
  apply_setting kwriteconfig6 --file spectaclerc --group Save --key saveLocation "file://${desktop_dir}/"

  log "Changing screenshots to PNG format"
  apply_setting kwriteconfig6 --file spectaclerc --group Save --key preferredImageFormat PNG
}

configure_panel() {
  log "Changing Plasma Panel settings..."

  local qdbus_cmd

  if have qdbus6; then
    qdbus_cmd="qdbus6"
  elif have qdbus; then
    qdbus_cmd="qdbus"
  else
    warn "QDBus not available; skipping panel settings"
    return 0
  fi

  log "Enabling auto-hiding and setting panel height"

  apply_setting "$qdbus_cmd" org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript '
      var allPanels = panels();
      for (var i = 0; i < allPanels.length; i++) {
        if (allPanels[i].location === "bottom") {
          allPanels[i].height = 40;
          allPanels[i].hiding = "autohide";
        }
      }
    '
}

configure_dolphin() {
  log "Changing Dolphin settings..."

  have dolphin || return 0

  local downloads_dir="${HOME}/Downloads"
  local view_dir="${XDG_DATA_HOME:-${HOME}/.local/share}/dolphin/view_properties/global"

  if have xdg-user-dir; then
    downloads_dir="$(xdg-user-dir DOWNLOAD)"
  fi

  log "Setting Downloads as the default location"
  apply_setting kwriteconfig6 --file dolphinrc --group General --key HomeUrl "file://${downloads_dir}/"
  apply_setting kwriteconfig6 --file dolphinrc --group General --key RememberOpenedTabs false

  log "Showing full path in title bar"
  apply_setting kwriteconfig6 --file dolphinrc --group General --key ShowFullPath true

  log "Using global view properties"
  apply_setting kwriteconfig6 --file dolphinrc --group General --key GlobalViewProps true

  if mkdir -p "$view_dir"; then
    log "Setting details view as default"
    apply_setting kwriteconfig6 --file "$view_dir/.directory" --group Dolphin --key ViewMode 1

    log "Showing hidden files"
    apply_setting kwriteconfig6 --file "$view_dir/.directory" --group Dolphin --key HiddenFilesShown true

    log "Keeping folders on top"
    apply_setting kwriteconfig6 --file "$view_dir/.directory" --group Dolphin --key SortFoldersFirst true
  else
    warn "Could not create Dolphin view properties directory"
    FAILED_SETTINGS=$((FAILED_SETTINGS + 1))
  fi

  log "Disabling confirmation when emptying the Trash"
  apply_setting kwriteconfig6 --file kiorc --group Confirmations --key ConfirmEmptyTrash false
}

configure_krunner() {
  log "Changing KRunner settings..."

  log "Setting Meta+Space as application launcher shortcut"
  apply_setting kwriteconfig6 --file kglobalshortcutsrc --group org.kde.krunner.desktop \
    --key _launch $'Meta+Space\tAlt+Space\tAlt+F2,Alt+Space\tAlt+F2,KRunner'
}

configure_kwin() {
  log "Changing KWin settings..."

  local -a config=(kwriteconfig6 --file kglobalshortcutsrc --group kwin)

  log "Setting window tiling shortcuts"
  apply_setting "${config[@]}" --key "Window Quick Tile Left" "Meta+Left,Meta+Left,Quick Tile Window to the Left"
  apply_setting "${config[@]}" --key "Window Quick Tile Right" "Meta+Right,Meta+Right,Quick Tile Window to the Right"

  log "Removing conflicting vertical tiling shortcuts"
  apply_setting "${config[@]}" --key "Window Quick Tile Top" "none,Meta+Up,Quick Tile Window to the Top"
  apply_setting "${config[@]}" --key "Window Quick Tile Bottom" "none,Meta+Down,Quick Tile Window to the Bottom"

  log "Setting maximize and minimize shortcuts"
  apply_setting "${config[@]}" --key "Window Maximize" "Meta+Up,Meta+PgUp,Maximize Window"
  apply_setting "${config[@]}" --key "Window Minimize" "Meta+Down,Meta+PgDown,Minimize Window"
}

configure_shell() {
  log "Changing default shell..."

  require_cmd zsh

  local zsh_path
  zsh_path="$(command -v zsh)"

  if [[ "$(getent passwd "$(id -un)" | cut -d: -f7)" == "$zsh_path" ]]; then
    ok "Zsh is already the default shell"
    return 0
  fi

  if ! grep -Fxq "$zsh_path" /etc/shells; then
    warn "Zsh is not registered in /etc/shells"
    FAILED_SETTINGS=$((FAILED_SETTINGS + 1))
    return 0
  fi

  apply_admin chsh -s "$zsh_path" "$(id -un)"
}

configure_security() {
  log "Changing Security settings..."

  if [[ -z "${SSH_CONNECTION:-}" && -z "${SSH_TTY:-}" ]]; then
    local service

    for service in sshd.service sshd.socket; do
      if [[ "$(systemctl show --property=LoadState --value "$service" 2>/dev/null)" == "loaded" ]]; then
        log "Disabling $service"
        apply_admin systemctl disable --now "$service"
      fi
    done
  else
    warn "Remote SSH session detected; preserving SSH services"
  fi

  log "Checking firewall status"

  if systemctl is-active --quiet firewalld.service; then
    ok "Firewalld is active"
  elif have ufw; then
    apply_admin ufw status
  elif systemctl is-active --quiet nftables.service; then
    ok "Nftables service is active"
  else
    warn "No known active firewall service detected"
  fi
}

main() {
  require_linux
  require_non_root

  log "Changing Linux settings..."

  # ----------------------------------------------------------
  # User settings (no administrator privileges required)
  # ----------------------------------------------------------
  if [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] && have kwriteconfig6; then
    configure_general
    configure_keyboard
    configure_mouse
    configure_trackpad
    configure_screenshots
    configure_panel
    configure_dolphin
    configure_krunner
    configure_kwin
  else
    warn "KDE Plasma 6 session not detected; skipping desktop settings"
  fi

  # ----------------------------------------------------------
  # System settings (administrator privileges required)
  # ----------------------------------------------------------
  sudo_init optional

  if sudo_available; then
    configure_hostname
    configure_shell
    configure_security
  else
    warn "Skipping administrator settings"
  fi

  # ----------------------------------------------------------
  # Apply changes
  # ----------------------------------------------------------
  log "Log out and back in to apply desktop settings"

  # ----------------------------------------------------------
  # Summary
  # ----------------------------------------------------------
  if (( FAILED_SETTINGS > 0 )); then
    warn "Linux configuration complete with $FAILED_SETTINGS failed settings"
    return 1
  elif sudo_available; then
    ok "Linux configuration complete"
  else
    ok "Linux user settings complete (administrator settings skipped)"
  fi
}

main "$@"
