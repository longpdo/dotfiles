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
  local response computer_name local_host_name
  read -r -p "Change computer and local host name? [y/N] " response || return 0
  case "$response" in
    [yY]|[yY][eE][sS]) ;;
    *) return 0 ;;
  esac
  read -r -p "Computer name (empty to keep): " computer_name || return 0
  if [[ -n "$computer_name" ]]; then
    apply_admin scutil --set ComputerName "$computer_name"
  fi
  read -r -p "Local host name (empty to keep): " local_host_name || return 0
  if [[ -n "$local_host_name" ]]; then
    if [[ ${#local_host_name} -le 63 && "$local_host_name" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]]; then
      apply_admin scutil --set LocalHostName "$local_host_name"
    else
      warn "Invalid local host name; skipped"
    fi
  fi
}

configure_boot() {
  log "Disabling startup sound"
  apply_admin nvram StartupMute=%01
}

configure_general() {
  log "Changing General settings..."

  log "Changing scrollbars to Always"
  apply_setting defaults write NSGlobalDomain AppleShowScrollBars -string "Always"

  log "Disabling automatic termination of inactive apps"
  apply_setting defaults write NSGlobalDomain NSDisableAutomaticTermination -bool true

  log "Saving to disk (not to iCloud) by default"
  apply_setting defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false
}


# Remote Apple Events and Remote Login require Full Disk Access
# for the terminal application executing this script.
configure_security() {
  log "Changing Security settings..."

  log "Enabling Firewall"
  apply_admin /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on

  #log "Blocking all incoming connections"
  #sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setblockall on || fail ""

  #log "Restarting automatically if the computer freezes"
  #sudo systemsetup -setrestartfreeze on || fail ""

  log "Disabling remote apple events"
  apply_admin systemsetup -setremoteappleevents off

  log "Disabling remote login"
  apply_admin systemsetup -f -setremotelogin off

  log "Disabling wake-on LAN"
  apply_admin systemsetup -setwakeonnetworkaccess off
}

configure_keyboard() {
  log "Changing Keyboard settings..."

  log "Enabling full keyboard access for all controls"
  apply_setting defaults write NSGlobalDomain AppleKeyboardUIMode -int 3

  log "Disabling press-and-hold for keys in favor of key repeat"
  apply_setting defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

  log "Setting fast keyboard repeat rate"
  apply_setting defaults write NSGlobalDomain KeyRepeat -int 2

  apply_setting defaults write NSGlobalDomain InitialKeyRepeat -int 12

  log "Disabling automatic capitalization"
  apply_setting defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false

  log "Disabling smart dashes"
  apply_setting defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

  log "Disabling automatic period substitution"
  apply_setting defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false

  log "Disabling smart quotes"
  apply_setting defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false

  log "Disabling auto-correct"
  apply_setting defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
}

configure_mouse() {
  log "Changing Mouse settings..."

  log "Setting mouse tracking speed"
  apply_setting defaults write -g com.apple.mouse.scaling -float 3.0
}

configure_trackpad() {
  log "Changing Trackpad settings..."

  log "Setting trackpad tracking speed"
  apply_setting defaults write -g com.apple.trackpad.scaling -float 2.0

  log "Enabling trackpad tap to click"
  apply_setting defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true

  apply_setting defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

  apply_setting defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

  log "Mapping trackpad bottom right corner to right-click"
  apply_setting defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 2

  apply_setting defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool true

  apply_setting defaults -currentHost write NSGlobalDomain com.apple.trackpad.trackpadCornerClickBehavior -int 1

  apply_setting defaults -currentHost write NSGlobalDomain com.apple.trackpad.enableSecondaryClick -bool true

  log "Disabling 'natural' scrolling"
  apply_setting defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
}

configure_printing() {
  log "Changing Printer & Scanner settings..."

  log "Expanding save and print panel by default"
  apply_setting defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true

  apply_setting defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true

  apply_setting defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true

  apply_setting defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true

  log "Automatically quit printer app once the print jobs complete"
  apply_setting defaults write com.apple.print.PrintingPrefs "Quit When Finished" -bool true
}

configure_time_machine() {
  log "Changing Time Machine settings..."

  log "Preventing Time Machine to use new hard drives as backup volume"
  apply_setting defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true
}

configure_login_window() {
  log "Disabling guest account login"
  apply_admin defaults write /Library/Preferences/com.apple.loginwindow GuestEnabled -bool false

  log "Showing language menu in the top right corner of the boot screen"
  apply_admin defaults write /Library/Preferences/com.apple.loginwindow showInputMenu -bool true
}

configure_screenshots() {
  log "Changing screenshot behaviour..."

  log "Saving screenshots to the desktop"
  apply_setting defaults write com.apple.screencapture location -string "${HOME}/Desktop"

  log "Changing screenshots to PNG format"
  apply_setting defaults write com.apple.screencapture type -string "png"
}

configure_dock() {
  log "Changing Dock settings..."

  log "Enabling autohiding"
  apply_setting defaults write com.apple.dock autohide -bool true

  log "Removing the auto-hiding Dock delay"
  apply_setting defaults write com.apple.dock autohide-delay -float 0

  log "Removing the animation when hiding/showing the Dock"
  apply_setting defaults write com.apple.dock autohide-time-modifier -float 0

  log "Enabling spring loading for all Dock items"
  apply_setting defaults write com.apple.dock enable-spring-load-infos-on-all-items -bool true

  log "Disabling opening apps animations from the Dock"
  apply_setting defaults write com.apple.dock launchanim -bool false

  log "Changing minimize window effect to scale"
  apply_setting defaults write com.apple.dock mineffect -string "scale"

  log "Minimizing windows into their application’s icon"
  apply_setting defaults write com.apple.dock minimize-to-application -bool true

  log "Enabling highlight hover effect for the grid view of a stack"
  apply_setting defaults write com.apple.dock mouse-over-hilite-stack -bool true

  log "Setting persistent apps"
  local app
  local -a tiles=()
  for app in \
    "/Applications/Ghostty.app" \
    "/Applications/Firefox Developer Edition.app" \
    "/Applications/Obsidian.app" \
    "/System/Applications/System Settings.app"; do
    if [[ -d "$app" ]]; then
      tiles+=("<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://${app// /%20}/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>file-tile</string></dict>")
    fi
  done
  if (( ${#tiles[@]} > 0 )); then
    apply_setting defaults write com.apple.dock persistent-apps -array "${tiles[@]}"
  fi

  log "Showing indicator lights for open application"
  apply_setting defaults write com.apple.dock show-process-indicators -bool true

  log "Removing recent applications"
  apply_setting defaults write com.apple.dock show-recents -bool false

  log "Making icons of hidden applications translucent"
  apply_setting defaults write com.apple.dock showhidden -bool true

  log "Setting the icon size of Dock items to 40 pixels"
  apply_setting defaults write com.apple.dock tilesize -int 40
}

configure_finder() {
  log "Changing Finder settings..."

  log "Avoiding creating .DS_Store files on network or USB volumes"
  apply_setting defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

  apply_setting defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

  log "Disabling window animations and Get Info animations"
  apply_setting defaults write com.apple.finder DisableAllAnimations -bool true

  log "Changing source for search to current folder"
  apply_setting defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

  log "Showing all hidden files"
  apply_setting defaults write com.apple.finder "AppleShowAllFiles" -bool "true"

  log "Disabling warning when changing file extensions"
  apply_setting defaults write com.apple.finder "FXEnableExtensionChangeWarning" -bool false

  log "Setting finder default view to list"
  apply_setting defaults write com.apple.finder "FXPreferredViewStyle" -string "Nlsv"

  log "Setting Downloads as the default location for new windows"
  apply_setting defaults write com.apple.finder "NewWindowTarget" -string "PfLo"

  apply_setting defaults write com.apple.finder "NewWindowTargetPath" -string "file://${HOME}/Downloads/"

  log "Showing path bar + status bar"
  apply_setting defaults write com.apple.finder "ShowPathbar" -bool true

  apply_setting defaults write com.apple.finder "ShowStatusBar" -bool true

  log "Hiding desktop drive/server icons"
  apply_setting defaults write com.apple.finder "ShowExternalHardDrivesOnDesktop" -bool false

  apply_setting defaults write com.apple.finder "ShowHardDrivesOnDesktop" -bool false

  apply_setting defaults write com.apple.finder "ShowMountedServersOnDesktop" -bool false

  apply_setting defaults write com.apple.finder "ShowRemovableMediaOnDesktop" -bool false

  log "Showing full POSIX path in title bar"
  apply_setting defaults write com.apple.finder "_FXShowPosixPathInTitle" -bool true

  log "Keeping folders on top when sorting by name"
  apply_setting defaults write com.apple.finder "_FXSortFoldersFirst" -bool true

  log "Enabling Finder → Quit in menu"
  apply_setting defaults write com.apple.finder "QuitMenuItem" -bool true

  log "Expanding the File Info panes"
  # “General”, “Open with”, and “Sharing & Permissions”
  apply_setting defaults write com.apple.finder FXInfoPanesExpanded -dict \
    General -bool true \
    OpenWith -bool true \
    Privileges -bool true

  log "Disabling the warning before emptying the Trash"
  apply_setting defaults write com.apple.finder WarnOnEmptyTrash -bool false

  log "Opening new window when a volume is mounted"
  apply_setting defaults write com.apple.frameworks.diskimages auto-open-ro-root -bool true

  apply_setting defaults write com.apple.frameworks.diskimages auto-open-rw-root -bool true

  apply_setting defaults write com.apple.finder OpenWindowForNewRemovableDisk -bool true

  log "Showing all filename extensions in Finder"
  apply_setting defaults write NSGlobalDomain AppleShowAllExtensions -bool true

  log "Setting Finder sidebar icon size to medium"
  apply_setting defaults write NSGlobalDomain NSTableViewDefaultSizeMode -int 2

  log "Showing the ~/Library folder"
  apply_setting chflags nohidden ~/Library

  log "Preventing opening Photos after plugging in devices"
  apply_setting defaults -currentHost write com.apple.ImageCapture disableHotPlug -bool true
}

restart_affected_apps() {
  log "Restarting affected applications..."
  local app
  for app in Dock Finder SystemUIServer; do
    killall "$app" >/dev/null 2>&1 || true
  done
}

main() {
  require_macos
  require_non_root

  log "Closing System Settings"
  killall "System Settings" >/dev/null 2>&1 || true

  # ----------------------------------------------------------
  # User settings (no administrator privileges required)
  # ----------------------------------------------------------
  configure_general
  configure_keyboard
  configure_mouse
  configure_trackpad
  configure_printing
  configure_time_machine
  configure_screenshots
  configure_dock
  configure_finder

  # ----------------------------------------------------------
  # System settings (administrator privileges required)
  # ----------------------------------------------------------
  sudo_init optional

  if sudo_available; then
    configure_hostname
    configure_boot
    configure_security
    configure_login_window
  else
    warn "Skipping administrator settings"
  fi

  # ----------------------------------------------------------
  # Apply changes
  # ----------------------------------------------------------
  restart_affected_apps

  # ----------------------------------------------------------
  # Summary
  # ----------------------------------------------------------
  if (( FAILED_SETTINGS > 0 )); then
    warn "macOS bootstrap complete with $FAILED_SETTINGS failed settings"
    return 1
  elif sudo_available; then
    ok "macOS bootstrap complete"
  else
    ok "macOS user settings complete (administrator settings skipped)"
  fi
}

main "$@"
