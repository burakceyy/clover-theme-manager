#!/bin/bash

# Detect the real user even when run with sudo
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
ARCHIVE_DIR="$REAL_HOME/.clover-themes-archive"
INSTALL_PATH="/usr/local/bin/clover-theme-manager"
REPO_DIR="$(pwd)"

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

# 2. Setup local theme archive and optionally clone official CloverThemes
mkdir -p "$ARCHIVE_DIR"
chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"

if [ -d "./themes" ] && [ "$(ls -A ./themes 2>/dev/null)" ]; then
  cp -rn ./themes/* "$ARCHIVE_DIR/"
  chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"
  echo "[✓] Local bundled themes copied to $ARCHIVE_DIR"
else
  read -p "Do you want to download the official CloverHackyColor/CloverThemes collection (~200MB)? (y/n): " dl_themes
  if [[ "$dl_themes" =~ ^[yY]$ ]]; then
    if ! command -v git >/dev/null 2>&1; then
      echo "[!] Error: 'git' is required to download the theme collection."
      echo "    Please install git and re-run, or manually extract themes to $ARCHIVE_DIR."
    else
      echo "Cloning official CloverThemes repository (this may take a moment)..."
      TEMP_CLONE="/tmp/CloverThemes-clone"
      rm -rf "$TEMP_CLONE"

      if git clone --depth 1 "https://github.com/CloverHackyColor/CloverThemes.git" "$TEMP_CLONE"; then
        count=0
        for dir in "$TEMP_CLONE"/*/; do
          if [ -d "$dir" ] && [ -f "${dir}theme.plist" ]; then
            cp -rn "$dir" "$ARCHIVE_DIR/"
            ((count++))
          fi
        done

        chown -R "$REAL_USER":"$REAL_USER" "$ARCHIVE_DIR"
        rm -rf "$TEMP_CLONE"
        echo "[✓] Downloaded $count valid Clover themes into $ARCHIVE_DIR"
      else
        echo "[!] Failed to clone CloverThemes repository. Check your internet connection."
        rm -rf "$TEMP_CLONE"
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

# 4. Ask to delete cloned installation directory
if [ -f "$REPO_DIR/clover-theme-manager.sh" ] && [ "$REPO_DIR" != "$REAL_HOME" ] && [ "$REPO_DIR" != "/" ]; then
  echo ""
  read -p "Do you want to remove the cloned installer folder ($REPO_DIR)? (y/n): " del_repo
  if [[ "$del_repo" =~ ^[yY]$ ]]; then
    cd /tmp && rm -rf "$REPO_DIR"
    echo "[✓] Removed cloned folder: $REPO_DIR"
    echo "[i] Important: Run 'cd ~' to return to your home directory."
  fi
fi
