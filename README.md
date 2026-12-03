# p6sLinuxBash 🐧

A personalized Linux bash configuration setup featuring a beautiful Starship prompt with Gruvbox Dark theme, custom Neofetch display, and optimized bash environment for Arch Linux.

## ✨ Features

- **Custom Bash Configuration**: Optimized `.bashrc` with useful aliases and Flutter path
- **Starship Prompt**: Beautiful, fast, and customizable prompt with Gruvbox Dark theme
- **Neofetch Integration**: Custom ASCII art and system information display
- **Arch Linux Support**: Automated installation script for Arch-based systems
- **Developer-Friendly**: Includes support for multiple programming languages and tools

## 🖼️ Screenshots

### Terminal Appearance
![Terminal Screenshot](p6sbash.gif)
*Custom Starship prompt with Gruvbox Dark theme and system information*

### Neofetch Display
![Neofetch Screenshot](Neofetch.png)
*Custom ASCII art and system information display*

## 🚀 Quick Start

One command per platform. Each asks for the banner text first, then installs everything.

| Platform | Command | Default banner |
|---|---|---|
| **Linux** (Arch, Ubuntu/Debian, WSL, Fedora) | `curl -fsSL https://p6s.in/linux/archbash/install.sh \| bash` | `ZERO TO ONE` |
| **macOS** (Terminal.app, zsh or bash) | `curl -fsSL https://p6s.in/macos/archbash/install.sh \| bash` | `P6S` |
| **Windows** (PowerShell) | `irm https://p6s.in/windows/archbash/install.ps1 \| iex` | `P6S` |
| **Windows** (Command Prompt) | `powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://p6s.in/windows/archbash/install.ps1 \| iex"` | `P6S` |

Either Windows command sets up **both** PowerShell and CMD.

Before installing anything, the installer lists the tools that are missing (for example fastfetch, starship, toilet, lolcat, Clink, the Nerd Font, or Homebrew on a Mac) and asks **"Install them now? [Y/n]"**. Answer `n` and nothing is changed. To skip the question, add `--yes` (Linux/macOS: `| bash -s -- --yes`) or set `$env:P6S_YES = "1"` (Windows).

Skip the banner question:
```bash
# Linux / macOS
curl -fsSL https://p6s.in/linux/archbash/install.sh | bash -s -- --banner "YOUR TEXT"   # or --no-banner
```
```powershell
# Windows
$env:P6S_BANNER = "YOUR TEXT"; irm https://p6s.in/windows/archbash/install.ps1 | iex   # "none" = no banner
```

Change the banner later:
- Linux / macOS: re-run the installer, or `echo "NEW TEXT" > ~/.config/p6s/banner`
- Windows (PowerShell): `p6s-banner "NEW TEXT"`

All installers are safe to run again. Re-run to pull the latest config.

### 🗑️ Uninstall

| Platform | Remove the preset | Also remove the apps it installed |
|---|---|---|
| **Linux** | `curl -fsSL https://p6s.in/linux/archbash/uninstall.sh \| bash` | `... \| bash -s -- --purge` |
| **macOS** | `curl -fsSL https://p6s.in/macos/archbash/uninstall.sh \| bash` | `... \| bash -s -- --purge` |
| **Windows** (PowerShell) | `irm https://p6s.in/windows/archbash/uninstall.ps1 \| iex` | `$env:P6S_PURGE = "1"; irm https://p6s.in/windows/archbash/uninstall.ps1 \| iex` |
| **Windows** (Command Prompt) | `powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://p6s.in/windows/archbash/uninstall.ps1 \| iex"` | set `P6S_PURGE=1` first: `set P6S_PURGE=1` |

It asks before removing anything (add `--yes` on Linux/macOS, or set `$env:P6S_YES = "1"` on Windows, to skip that).

What it undoes:
- removes the preset lines from `~/.bashrc`, `~/.zshrc`, `~/.bash_profile` and the PowerShell profiles (backups are kept as `*.bak-<timestamp>`)
- removes the config links and puts back any config the installer had backed up
- unregisters the CMD script from Clink and sets Windows Terminal's font back
- deletes `~/.config/p6s` and the downloaded `~/p6s-ArchBash` (a clone you made yourself elsewhere is kept)
- with purge: uninstalls only the packages, apps and font **the installer added** (it keeps a list in `~/.config/p6s/installed`), and puts the Windows execution policy back

### What each installer does

**Linux / macOS (`install.sh`)**
- Linux: installs `neofetch`, `starship`, `toilet`, `lolcat` with pacman / apt / dnf (falls back to upstream for neofetch and starship)
- macOS: installs Homebrew if missing, then `fastfetch`, `starship`, `toilet`, `lolcat` and the JetBrainsMono Nerd Font, and sets Terminal.app's font
- clones/updates the repo in `~/p6s-ArchBash` and symlinks `~/.config/starship.toml` (+ `~/.config/neofetch` on Linux); anything in the way is backed up as `*.bak-<timestamp>`
- adds one line to your shell startup file: `~/.bashrc` (Linux bash), `~/.zshrc` (zsh) or `~/.bash_profile` (macOS bash)

**Windows (`windows/install.ps1`)**
- installs `fastfetch`, `starship` and [Clink](https://chrisant996.github.io/clink/) (makes CMD scriptable) with winget
- downloads the repo to `~\p6s-ArchBash`
- installs JetBrainsMono Nerd Font for your user and sets it as Windows Terminal's default font (settings are backed up first)
- adds one line to your PowerShell profiles (Windows PowerShell 5.1 and PowerShell 7) and sets the execution policy for your user to `RemoteSigned` so the profile can load
- registers the CMD script with Clink

> **Prompt icons:** the terminal app you look at needs a [Nerd Font](https://www.nerdfonts.com/font-downloads). The Windows and macOS installers set this up. For a Linux server you SSH into, set the font on your own computer's terminal.

### Or from a clone
```bash
git clone https://github.com/P6s-fx/p6s-ArchBash.git ~/p6s-ArchBash
~/p6s-ArchBash/install.sh
```
```powershell
powershell -ExecutionPolicy Bypass -File .\windows\install.ps1 -Banner "P6S"
```

## 📁 Repository Structure

```
p6s-ArchBash/
├── install.sh              # Linux + macOS installer
├── uninstall.sh            # Linux + macOS uninstaller
├── p6s.bash                # bash preset (neofetch/fastfetch, banner, starship)
├── p6s.zsh                 # zsh preset (macOS default shell)
├── windows/
│   ├── install.ps1         # Windows installer
│   ├── uninstall.ps1       # Windows uninstaller
│   ├── p6s.ps1             # PowerShell preset (loaded from $PROFILE)
│   ├── banner.ps1          # draws the banner like toilet | lolcat
│   └── clink/p6s.lua       # CMD preset (loaded by Clink)
├── fonts/ascii9.tlf        # toilet's default font, used by the Windows banner (WTFPL)
├── .config/
│   ├── starship.toml       # Starship prompt (all platforms)
│   ├── fastfetch/
│   │   └── config.jsonc    # fastfetch layout (Windows, macOS)
│   └── neofetch/
│       ├── config.conf     # neofetch configuration (Linux)
│       └── P6sAscii.txt    # Custom ASCII art (all platforms)
└── README.md               # This file
```

## ⚙️ Configuration Details

### Bash Preset (`p6s.bash`)
- Colorized `ls` and `grep` commands
- Flutter SDK path (only if `/opt/flutter/bin` exists)
- Neofetch on shell startup
- Rainbow banner with your own text (`toilet` + `lolcat`, text in `~/.config/p6s/banner`)
- Starship prompt initialization

### Starship Prompt (`starship.toml`)
- **Theme**: Gruvbox Dark color palette
- **Modules**: OS, username, directory, git status, programming languages, Docker, Conda, time
- **Features**: 
  - Truncated directory paths
  - Git branch and status indicators
  - Language version detection (C, C++, Rust, Go, Node.js, PHP, Java, Kotlin, Haskell, Python)
  - Docker context display
  - Conda/Pixi environment support

### Neofetch Configuration (`config.conf`)
- Custom ASCII art from `P6sAscii.txt`
- Comprehensive system information display
- Optimized for Arch Linux systems
- Custom color scheme

## 🎨 Customization

### Changing the ASCII Art
Replace the content in `.config/neofetch/P6sAscii.txt` with your preferred ASCII art.

### Modifying the Starship Theme
Edit `.config/starship.toml` to customize:
- Color palette
- Module order and appearance
- Add or remove modules
- Change symbols and formatting

### Bash Aliases
Add your custom aliases to `p6s.bash`.

## 🛠️ Dependencies

The installation script automatically installs:
- `neofetch` - System information display
- `starship` - Cross-shell prompt
- `toilet` + `lolcat` - Rainbow banner

## 📝 Manual Installation

```bash
# install neofetch starship toilet lolcat with your package manager, then:
git clone https://github.com/P6s-fx/p6s-ArchBash.git ~/p6s-ArchBash
mkdir -p ~/.config
ln -sfn ~/p6s-ArchBash/.config/starship.toml ~/.config/starship.toml
ln -sfn ~/p6s-ArchBash/.config/neofetch ~/.config/neofetch
echo '[ -f ~/p6s-ArchBash/p6s.bash ] && . ~/p6s-ArchBash/p6s.bash' >> ~/.bashrc
```

## 🤝 Contributing

Contributions are welcome! Feel free to:
- Report bugs
- Suggest new features
- Submit pull requests
- Improve documentation

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🙏 Acknowledgments

- [Starship](https://starship.rs/) - Cross-shell prompt
- [Neofetch](https://github.com/dylanaraps/neofetch) - System information tool
- [Gruvbox](https://github.com/morhetz/gruvbox) - Color scheme inspiration

---

**Note**: Made on Arch Linux; also set up on Ubuntu 24.04 (WSL), with installers for Windows and macOS. Some info fields (battery, GPU driver, resolution) are empty under WSL.
