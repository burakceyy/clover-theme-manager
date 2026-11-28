# Clover Theme Manager (Linux CLI)

An interactive, distribution-agnostic Bash CLI tool to automatically mount EFI, switch, install, and manage **Clover EFI Bootloader** themes directly from Linux without manually mounting partitions or editing `config.plist` by hand.

## Features

- **Auto EFI Detection & Safe Mounting:** Automatically finds your EFI System Partition (ESP) via GPT GUID, mounts it safely if unmounted, and unmounts it upon exit.
- **One-Command Setup & Cleanup:** Installs the binary, configures the `clover-theme` shell alias automatically for Bash/Zsh, and optionally removes the cloned installer directory when finished.
- **Official Theme Collection Support:** Optionally downloads and extracts the official `CloverHackyColor/CloverThemes` repository (~200MB) into your local archive (`~/.clover-themes-archive`) during installation so you don't fill up your small EFI partition.
- **Safe Theme Deletion & Fallback:** Delete unused themes from EFI. Deleting the active theme prompts you to switch to another installed theme or safely falls back to Clover's `embedded` theme.
- **Automatic Config Backup:** Saves a `config.plist.bak` backup before every modification.
- **Built-in Uninstaller:** Remove the tool, shell aliases, and optionally your local theme archive directly from the main menu or via `uninstall.sh`.

## Prerequisites

- `bash`, `util-linux` (`lsblk`, `mount`), `awk`, `sed` (Pre-installed on almost all Linux distributions)
- `git` (Required if you want the installer to automatically download the official `CloverThemes` collection)

## Quick Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/burakceyy/clover-theme-manager
   cd clover-theme-manager
   ```

2. Run the automated installer:
   ```bash
   chmod +x install.sh
   sudo ./install.sh
   ```
   *(During setup, you will be asked if you want to download the official CloverThemes collection and whether to delete the cloned installer folder afterward.)*

3. Reload your shell configuration (or restart your terminal):
   ```bash
   source ~/.bashrc   # or source ~/.zshrc
   ```

## Usage

Run the manager from any directory simply by typing:

```bash
clover-theme
```

### Menu Options
1. **Select an installed theme from EFI** — Switch between themes currently located in `EFI/CLOVER/themes/`.
2. **Install a new theme from local archive** — Copy a theme from `~/.clover-themes-archive` to EFI and optionally activate it immediately.
3. **Delete a theme from EFI** — Remove a theme folder from your EFI partition.
4. **Reset to default (embedded) theme** — Revert `config.plist` to Clover's built-in fallback theme.
5. **Uninstall Clover Theme Manager** — Cleanly remove the installed script, aliases, and optionally the local archive.

## Uninstallation

You can uninstall the tool in two ways:

- **Option A (From the CLI Menu):** Run `clover-theme` and select **5) Uninstall Clover Theme Manager**.
- **Option B (Using `uninstall.sh`):** If you kept the cloned repository, run:
  ```bash
  chmod +x uninstall.sh
  sudo ./uninstall.sh
  ```

## License

This project is open-source and available under the [MIT License](LICENSE).
