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

# 2. Setup local theme archive and optionally download official CloverThemes
mkdir -p "$ARCHIVE_DIR"
chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"

if [ -d "./themes" ] && [ "$(ls -A ./themes 2>/dev/null)" ]; then
  cp -rn ./themes/* "$ARCHIVE_DIR/"
  chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"
  echo "[✓] Local bundled themes copied to $ARCHIVE_DIR"
else
  read -p "Do you want to download & extract the official CloverHackyColor/CloverThemes collection? (y/n): " dl_themes
  if [[ "$dl_themes" =~ ^[yY]$ ]]; then
    if ! command -v curl >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; then
      echo "[!] Error: 'curl' and 'unzip' are required to download and extract themes."
      echo "    Please install them (e.g., sudo apt install curl unzip) and re-run, or manually extract themes to $ARCHIVE_DIR."
    else
      echo "Downloading official CloverThemes ZIP archive..."
      TEMP_ZIP="/tmp/CloverThemes.zip"
      TEMP_EXTRACT="/tmp/CloverThemes-extract"
      rm -rf "$TEMP_ZIP" "$TEMP_EXTRACT"

      if curl -fSL "https://github.com/CloverHackyColor/CloverThemes.git" -o "$TEMP_ZIP"; then
        echo "Extracting themes..."
        mkdir -p "$TEMP_EXTRACT"
        unzip -q "$TEMP_ZIP" -d "$TEMP_EXTRACT"

        # Copy only valid theme folders (containing theme.plist) to archive
        count=0
        for dir in "$TEMP_EXTRACT"/CloverThemes-master/*/; do
          if [ -d "$dir" ] && [ -f "${dir}theme.plist" ]; then
            cp -rn "$dir" "$ARCHIVE_DIR/"
            ((count++))
          fi
        done

        chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"
        rm -rf "$TEMP_ZIP" "$TEMP_EXTRACT"
        echo "[✓] Extracted $count valid Clover themes into $ARCHIVE_DIR"
      else
        echo "[!] Failed to download archive. Check your internet connection."
        rm -rf "$TEMP_ZIP" "$TEMP_EXTRACT"
      fi
    fi
  else
    echo "[✓] Empty theme archive created at $ARCHIVE_DIR"
  fi
fi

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
