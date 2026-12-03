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

Works on **Arch**, **Ubuntu/Debian (including WSL)** and **Fedora**.

### One-line install (fresh machine)
```bash
curl -fsSL https://p6s.in/linux/archbash/install.sh | bash
```

It asks for the text of the rainbow banner (default `ZERO TO ONE`). To skip the question:
```bash
curl -fsSL https://p6s.in/linux/archbash/install.sh | bash -s -- --banner "YOUR TEXT"
curl -fsSL https://p6s.in/linux/archbash/install.sh | bash -s -- --no-banner
```
Change it later by re-running the installer, or `echo "NEW TEXT" > ~/.config/p6s/banner`.

### Or from a clone
```bash
git clone https://github.com/P6s-fx/p6s-ArchBash.git ~/p6s-ArchBash
~/p6s-ArchBash/install.sh
```

Then open a new terminal (or `source ~/.bashrc`).

The installer:
- installs `git`, `curl`, `neofetch`, `starship`, `toilet`, `lolcat` with your distro's package manager (falls back to upstream for neofetch/starship)
- clones/updates the repo in `~/p6s-ArchBash`
- symlinks `~/.config/starship.toml` and `~/.config/neofetch` (existing ones are backed up as `*.bak-<timestamp>`)
- adds one line to `~/.bashrc` that loads `p6s.bash` (your distro's own `.bashrc` is kept)

It is safe to run again. Re-run it to pull the latest config.

> **Prompt icons:** install a [Nerd Font](https://www.nerdfonts.com/font-downloads) (e.g. JetBrainsMono Nerd Font) on the machine whose terminal you look at and select it in the terminal settings (Windows Terminal → profile → Appearance → Font face).

## 📁 Repository Structure

```
p6s-ArchBash/
├── install.sh              # Cross-distro installer
├── p6s.bash                # Preset loaded from ~/.bashrc (neofetch, banner, starship)
├── .config/
│   ├── starship.toml       # Starship prompt configuration
│   └── neofetch/
│       ├── config.conf     # Neofetch configuration
│       └── P6sAscii.txt    # Custom ASCII art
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

**Note**: Made on Arch Linux, also set up on Ubuntu 24.04 (WSL). Some neofetch fields (battery, GPU driver, resolution) are empty under WSL.
