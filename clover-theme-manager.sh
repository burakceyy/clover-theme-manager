#!/bin/bash

cd /tmp 2>/dev/null || exit 1
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
ARCHIVE_DIR="$REAL_HOME/.clover-themes-archive"
INSTALL_PATH="/usr/local/bin/clover-theme-manager"

TEMP_MOUNT="/tmp/clover-efi-mount"
MOUNT_POINT=""
AUTO_MOUNTED=0

if [ "$EUID" -ne 0 ]; then
  echo "Error: Please run this script with 'sudo' (or use the 'clover-theme' alias)."
  exit 1
fi

cleanup() {
  if [ "$AUTO_MOUNTED" -eq 1 ] && [ -n "$MOUNT_POINT" ]; then
    umount "$MOUNT_POINT" 2>/dev/null
    rmdir "$MOUNT_POINT" 2>/dev/null
    echo "Info: EFI partition safely unmounted."
  fi
}
trap cleanup EXIT

# Locate EFI System Partition
EFI_PART=$(lsblk -lnpo NAME,PARTTYPE | grep -i "c12a7328-f81f-11d2-ba4b-00a0c93EC93B" | awk '{print $1}' | head -n 1)
if [ -z "$EFI_PART" ]; then
  EFI_PART=$(lsblk -lnpo NAME,FSTYPE | grep -iE "vfat|fat32" | awk '{print $1}' | head -n 1)
fi

if [ -z "$EFI_PART" ]; then
  echo "Error: No EFI System Partition found!"
  exit 1
fi

EXISTING_MOUNT=$(lsblk -lnpo MOUNTPOINT "$EFI_PART" | grep -v "^$" | head -n 1)

if [ -n "$EXISTING_MOUNT" ]; then
  MOUNT_POINT="$EXISTING_MOUNT"
else
  MOUNT_POINT="$TEMP_MOUNT"
  mkdir -p "$MOUNT_POINT"
  if mount "$EFI_PART" "$MOUNT_POINT"; then
    AUTO_MOUNTED=1
  else
    echo "Error: Failed to mount $EFI_PART!"
    exit 1
  fi
fi

CLOVER_DIR="$MOUNT_POINT/EFI/CLOVER"
THEMES_DIR="$CLOVER_DIR/themes"
CONFIG_FILE="$CLOVER_DIR/config.plist"

if [ ! -d "$THEMES_DIR" ] || [ ! -f "$CONFIG_FILE" ]; then
  echo "Error: Clover directory or config.plist not found at $CLOVER_DIR."
  exit 1
fi

if [ ! -d "$ARCHIVE_DIR" ]; then
  mkdir -p "$ARCHIVE_DIR"
  chown "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"
fi

apply_theme() {
  local target_theme="$1"
  cp "$CONFIG_FILE" "${CONFIG_FILE}.bak"
  sed -i "/<key>Theme<\/key>/{n;s|<string>.*</string>|<string>$target_theme</string>|}" "$CONFIG_FILE"
  echo "------------------------------------------"
  echo "Success! Active theme set to '$target_theme'."
  echo "Backup saved at: ${CONFIG_FILE}.bak"
  echo "=========================================="
}

pause_return() {
  echo ""
  read -p "Press Enter to return to the main menu..."
}

while true; do
  clear
  CURRENT_THEME=$(awk '/<key>Theme<\/key>/{getline; gsub(/.*<string>|<\/string>.*/, ""); print; exit}' "$CONFIG_FILE" | xargs)

  echo "=========================================="
  echo "        CLOVER THEME MANAGER"
  echo "=========================================="
  echo "Current Active Theme : $CURRENT_THEME"
  echo "EFI Mount Point      : $MOUNT_POINT"
  echo "Theme Archive Path   : $ARCHIVE_DIR"
  echo "------------------------------------------"
  echo "  1) Select an installed theme from EFI"
  echo "  2) Install a new theme from local archive"
  echo "  3) Delete a theme from EFI"
  echo "  4) Reset to default (embedded) theme"
  echo "  5) Uninstall Clover Theme Manager"
  echo "  0) Exit"
  echo "------------------------------------------"
  read -p "Enter your choice: " main_choice

  case "$main_choice" in
    1)
      echo "------------------------------------------"
      echo "Installed Themes in EFI:"
      themes=()
      i=1
      for dir in "$THEMES_DIR"/*/; do
        if [ -d "$dir" ] && [ -f "${dir}theme.plist" ]; then
          theme_name=$(basename "$dir")
          themes+=("$theme_name")
          if [ "$theme_name" == "$CURRENT_THEME" ]; then
            echo "  $i) $theme_name [ACTIVE]"
          else
            echo "  $i) $theme_name"
          fi
          ((i++))
        fi
      done

      if [ ${#themes[@]} -eq 0 ]; then
        echo "No valid themes found in EFI!"
        pause_return
        continue
      fi

      echo "------------------------------------------"
      read -p "Select theme number to apply (0 to cancel): " choice
      [[ "$choice" == "0" ]] && continue

      if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt ${#themes[@]} ]; then
        echo "Invalid selection!"
        pause_return
        continue
      fi

      apply_theme "${themes[$((choice-1))]}"
      pause_return
      ;;

    2)
      echo "------------------------------------------"
      echo "Available Themes in Archive ($ARCHIVE_DIR):"
      archive_themes=()
      i=1
      for dir in "$ARCHIVE_DIR"/*/; do
        if [ -d "$dir" ] && [ -f "${dir}theme.plist" ]; then
          theme_name=$(basename "$dir")
          archive_themes+=("$theme_name")
          echo "  $i) $theme_name"
          ((i++))
        fi
      done

      if [ ${#archive_themes[@]} -eq 0 ]; then
        echo "No valid themes found in your archive!"
        echo "Tip: Place extracted Clover theme folders inside $ARCHIVE_DIR"
        pause_return
        continue
      fi

      echo "------------------------------------------"
      read -p "Select theme number to copy to EFI (0 to cancel): " choice
      [[ "$choice" == "0" ]] && continue

      if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt ${#archive_themes[@]} ]; then
        echo "Invalid selection!"
        pause_return
        continue
      fi

      SELECTED_ARCHIVE="${archive_themes[$((choice-1))]}"

      cp -r "$ARCHIVE_DIR/$SELECTED_ARCHIVE" "$THEMES_DIR/"
      echo "Info: '$SELECTED_ARCHIVE' copied to EFI/CLOVER/themes/."

      read -p "Do you want to activate this theme now? (y/n): " activate_now
      if [[ "$activate_now" =~ ^[yY]$ ]]; then
        apply_theme "$SELECTED_ARCHIVE"
      else
        echo "Theme installed to EFI. Active theme ($CURRENT_THEME) unchanged."
      fi
      pause_return
      ;;

    3)
      echo "------------------------------------------"
      echo "Installed Themes in EFI:"
      themes=()
      i=1
      for dir in "$THEMES_DIR"/*/; do
        if [ -d "$dir" ] && [ -f "${dir}theme.plist" ]; then
          theme_name=$(basename "$dir")
          themes+=("$theme_name")
          if [ "$theme_name" == "$CURRENT_THEME" ]; then
            echo "  $i) $theme_name [ACTIVE]"
          else
            echo "  $i) $theme_name"
          fi
          ((i++))
        fi
      done

      if [ ${#themes[@]} -eq 0 ]; then
        echo "No themes available to delete!"
        pause_return
        continue
      fi

      echo "------------------------------------------"
      read -p "Select theme number to delete (0 to cancel): " choice
      [[ "$choice" == "0" ]] && continue

      if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt ${#themes[@]} ]; then
        echo "Invalid selection!"
        pause_return
        continue
      fi

      TARGET_DEL="${themes[$((choice-1))]}"

      if [ "$TARGET_DEL" == "$CURRENT_THEME" ]; then
        echo "Warning: '$TARGET_DEL' is currently active! Deleting it will revert Clover to the embedded fallback theme."
      fi

      read -p "Are you sure you want to permanently delete '$TARGET_DEL' from EFI? (y/n): " confirm_del
      if [[ "$confirm_del" =~ ^[yY]$ ]]; then
        rm -rf "${THEMES_DIR:?}/$TARGET_DEL"
        echo "------------------------------------------"
        echo "Success! '$TARGET_DEL' removed from EFI."

        if [ "$TARGET_DEL" == "$CURRENT_THEME" ]; then
          remaining_theme=$(find "$THEMES_DIR" -mindepth 1 -maxdepth 1 -type d -exec test -f "{}/theme.plist" \; -print | head -n 1)
          if [ -n "$remaining_theme" ]; then
            rem_name=$(basename "$remaining_theme")
            read -p "Active theme deleted. Switch to '$rem_name' instead? (y/n): " switch_rem
            if [[ "$switch_rem" =~ ^[yY]$ ]]; then
              apply_theme "$rem_name"
            else
              apply_theme "embedded"
            fi
          else
            apply_theme "embedded"
          fi
        fi
        echo "=========================================="
      else
        echo "Deletion canceled."
      fi
      pause_return
      ;;

    4)
      apply_theme "embedded"
      pause_return
      ;;

    5)
      echo "------------------------------------------"
      read -p "Are you sure you want to uninstall Clover Theme Manager? (y/n): " confirm_uninst
      if [[ "$confirm_uninst" =~ ^[yY]$ ]]; then
        if [ -d "$ARCHIVE_DIR" ]; then
          read -p "Do you also want to delete your local theme archive ($ARCHIVE_DIR)? (y/n): " del_arch
          if [[ "$del_arch" =~ ^[yY]$ ]]; then
            rm -rf "$ARCHIVE_DIR"
            echo "[✓] Deleted theme archive: $ARCHIVE_DIR"
          else
            echo "[i] Kept theme archive: $ARCHIVE_DIR"
          fi
        fi

        for rc_file in "$REAL_HOME/.bashrc" "$REAL_HOME/.zshrc"; do
          if [ -f "$rc_file" ] && grep -q "clover-theme" "$rc_file"; then
            sed -i '/# Clover Theme Manager Alias/d' "$rc_file"
            sed -i '/alias clover-theme=/d' "$rc_file"
            chown "$REAL_USER":"$REAL_USER" "$rc_file"
            echo "[✓] Removed alias from $rc_file"
          fi
        done

        rm -f "$INSTALL_PATH"
        echo "[✓] Removed $INSTALL_PATH"
        echo "------------------------------------------"
        echo "Uninstallation complete! Restart your terminal or run 'unalias clover-theme'."
        exit 0
      else
        echo "Uninstallation canceled."
        pause_return
      fi
      ;;

    0)
      echo "Exiting..."
      exit 0
      ;;

    *)
      echo "Invalid option!"
      pause_return
      ;;
  esac
done
