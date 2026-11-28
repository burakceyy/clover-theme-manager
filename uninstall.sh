#!/bin/bash

cd /tmp 2>/dev/null || exit 1

# Detect the real user even when run with sudo
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
ARCHIVE_DIR="$REAL_HOME/.clover-themes-archive"
INSTALL_PATH="/usr/local/bin/clover-theme-manager"

if [ "$EUID" -ne 0 ]; then
  echo "Error: Please run the uninstaller with sudo."
  echo "Usage: sudo ./uninstall.sh"
  exit 1
fi

echo "=========================================="
echo "  Uninstalling Clover Theme Manager..."
echo "=========================================="

# 1. Remove installed script
if [ -f "$INSTALL_PATH" ]; then
  rm -f "$INSTALL_PATH"
  echo "[✓] Removed $INSTALL_PATH"
else
  echo "[i] Script not found at $INSTALL_PATH"
fi

# 2. Remove alias from Bash and Zsh configs
remove_alias_from_rc() {
  local rc_file="$1"
  if [ -f "$rc_file" ] && grep -q "clover-theme" "$rc_file"; then
    sed -i '/# Clover Theme Manager Alias/d' "$rc_file"
    sed -i '/alias clover-theme=/d' "$rc_file"
    chown "$REAL_USER":"$REAL_USER" "$rc_file"
    echo "[✓] Removed alias from $rc_file"
  fi
}

remove_alias_from_rc "$REAL_HOME/.bashrc"
remove_alias_from_rc "$REAL_HOME/.zshrc"

# 3. Ask before deleting local theme archive
if [ -d "$ARCHIVE_DIR" ]; then
  read -p "Do you also want to delete your local theme archive ($ARCHIVE_DIR)? (y/n): " del_archive
  if [[ "$del_archive" =~ ^[yY]$ ]]; then
    rm -rf "$ARCHIVE_DIR"
    echo "[✓] Deleted theme archive at $ARCHIVE_DIR"
  else
    echo "[i] Kept theme archive at $ARCHIVE_DIR"
  fi
fi

echo "------------------------------------------"
echo "Uninstallation complete!"
echo "Restart your terminal (or run 'unalias clover-theme') to clear the command."
echo "=========================================="
