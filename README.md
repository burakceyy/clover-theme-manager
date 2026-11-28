# clover-theme-manager
An interactive Bash CLI tool to automatically mount EFI, switch, install, and manage Clover EFI Bootloader themes on Linux.
# Clover Theme Manager (Linux CLI)

An interactive, distribution-agnostic Bash CLI tool to manage **Clover EFI Bootloader** themes directly from Linux without manually mounting partitions or editing `config.plist` by hand.

## Features

- **Auto EFI Detection & Safe Mounting:** Automatically finds your EFI System Partition (ESP), mounts it safely if unmounted, and unmounts it on exit.
- **One-Command Setup:** Installs the binary, sets up your local theme archive (`~/.clover-themes-archive`), and configures the `clover-theme` shell alias automatically.
- **Theme Archive System:** Keep dozens of themes on your Linux drive without filling up your small EFI partition, and copy them to EFI on demand.
- **Safe Theme Deletion & Fallback:** Delete unused themes from EFI. Deleting the active theme prompts you to switch to another installed theme or safely falls back to Clover's `embedded` theme.
- **Automatic Config Backup:** Saves a `config.plist.bak` before every modification.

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

3. Reload your shell configuration (or restart your terminal):
   ```bash
   source ~/.bashrc   # or source ~/.zshrc
   ```

## Usage

Run the manager from any directory simply by typing:

```bash
clover-theme
```

## License

MIT License
