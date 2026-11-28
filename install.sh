#!/bin/bash

# Detect the real user even when run with sudo
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
ARCHIVE_DIR="$REAL_HOME/.clover-themes-archive"
INSTALL_PATH="/usr/local/bin/clover-theme-manager"

if [ "$EUID" -ne 0 ]; then
  echo "Error: Please run the installer with sudo."
  echo "Usage: sudo ./install.sh"
  exit 1
fi

echo "=========================================="
echo "   Installing Clover Theme Manager..."
echo "=========================================="

# 1. Install main script to /usr/local/bin
if [ ! -f "./clover-theme-manager.sh" ]; then
  echo "Error: clover-theme-manager.sh not found in the current directory!"
  exit 1
fi

cp ./clover-theme-manager.sh "$INSTALL_PATH"
chmod +x "$INSTALL_PATH"
echo "[✓] Script installed to $INSTALL_PATH"

# 2. Setup local theme archive and copy bundled themes if available
mkdir -p "$ARCHIVE_DIR"
if [ -d "./themes" ] && [ "$(ls -A ./themes 2>/dev/null)" ]; then
  cp -rn ./themes/* "$ARCHIVE_DIR/"
  echo "[✓] Bundled theme archive copied to $ARCHIVE_DIR"
else
  echo "[✓] Empty theme archive created at $ARCHIVE_DIR"
fi
chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"

# 3. Automatically add 'clover-theme' alias to Bash and Zsh configs
ALIAS_CMD="alias clover-theme='sudo /usr/local/bin/clover-theme-manager'"

add_alias_to_rc() {
  local rc_file="$1"
  if [ -f "$rc_file" ]; then
    if ! grep -q "alias clover-theme=" "$rc_file"; then
      echo "" >> "$rc_file"
      echo "# Clover Theme Manager Alias" >> "$rc_file"
      echo "$ALIAS_CMD" >> "$rc_file"
      chown "$REAL_USER":"$REAL_USER" "$rc_file"
      echo "[✓] Alias 'clover-theme' added to $rc_file"
    else
      echo "[i] Alias already exists in $rc_file"
    fi
  fi
}

add_alias_to_rc "$REAL_HOME/.bashrc"
add_alias_to_rc "$REAL_HOME/.zshrc"

echo "------------------------------------------"
echo "Installation complete!"
echo "Restart your terminal (or run 'source ~/.bashrc' / 'source ~/.zshrc')"
echo "and simply type: clover-theme"
echo "=========================================="
