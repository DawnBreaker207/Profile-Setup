#!/usr/bin/env bash
set -euo pipefail  # Stop script immediately if any command fails

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "======================================"
echo "  Ubuntu Desktop Setup"
echo "======================================"


# ── SECTION 1: SYSTEM UPDATE ──────────────────────────────
echo ""
echo "==> [1/8] Updating system..."

sudo apt update && sudo apt upgrade -y


# ── SECTION 2: BASE PACKAGES ─────────────────────────────
echo ""
echo "==> [2/8] Installing base packages..."

sudo apt install -y \
  curl \
  wget \
  git-all \
  ca-certificates \
  apt-transport-https \
  gnupg \
  unzip \
  gnome-tweaks \
  gnome-shell-extension-manager \
  gparted \
  copyq \
  vlc \
  libreoffice \
  ubuntu-restricted-addons \
  ibus-unikey


# ── SECTION 3: ZSH + OH MY ZSH + POWERLEVEL10K ───────────
echo ""
echo "==> [3/8] Installing Zsh + Oh My Zsh + Powerlevel10k..."

# Install Zsh and set as default shell
if ! command -v zsh &>/dev/null; then
  sudo apt install -y zsh
fi

# Install Oh My Zsh (unattended = no interactive prompts)
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  echo "  ✓ Oh My Zsh installed"
else
  echo "  ✓ Oh My Zsh already installed, skipping"
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# Install Powerlevel10k theme
if [ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
    "$ZSH_CUSTOM/themes/powerlevel10k"
  echo "  ✓ Powerlevel10k installed"
else
  echo "  ✓ Powerlevel10k already installed, skipping"
fi

# Install zsh-autosuggestions — suggests commands as you type (based on history)
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
  git clone https://github.com/zsh-users/zsh-autosuggestions \
    "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
  echo "  ✓ zsh-autosuggestions installed"
fi

# Install zsh-syntax-highlighting — colors commands green/red while typing
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
  git clone https://github.com/zsh-users/zsh-syntax-highlighting \
    "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
  echo "  ✓ zsh-syntax-highlighting installed"
fi

# Install zsh-completions — extra tab-completion for many tools
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-completions" ]; then
  git clone https://github.com/zsh-users/zsh-completions \
    "$ZSH_CUSTOM/plugins/zsh-completions"
  echo "  ✓ zsh-completions installed"
fi

# Install MesloLGS Nerd Font — required for Powerlevel10k icons to display correctly
echo "  Installing MesloLGS Nerd Font..."
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
FONT_BASE="https://github.com/romkatv/powerlevel10k-media/raw/master"
for font in \
  "MesloLGS NF Regular.ttf" \
  "MesloLGS NF Bold.ttf" \
  "MesloLGS NF Italic.ttf" \
  "MesloLGS NF Bold Italic.ttf"; do
  if [ ! -f "$FONT_DIR/$font" ]; then
    wget -q "$FONT_BASE/${font// /%20}" -O "$FONT_DIR/$font"
  fi
done
fc-cache -f "$FONT_DIR"
echo "  ✓ MesloLGS Nerd Font installed"

# Write .zshrc only if it does not exist yet
if [ ! -f "$HOME/.zshrc" ]; then
cat > "$HOME/.zshrc" << 'ZSHRC'
# Path to Oh My Zsh installation
export ZSH="$HOME/.oh-my-zsh"

# Theme — Powerlevel10k
ZSH_THEME="powerlevel10k/powerlevel10k"

# Plugins
plugins=(
  git                      # git aliases and info
  docker                   # docker aliases
  docker-compose           # docker-compose aliases
  node                     # node version info
  nvm                      # nvm integration
  npm                      # npm aliases
  zsh-autosuggestions      # suggests commands as you type
  zsh-syntax-highlighting  # colors commands while typing
  zsh-completions          # extra tab-completions
)

source $ZSH/oh-my-zsh.sh

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# Angular CLI autocompletion
source <(ng completion script)

# Powerlevel10k — run 'p10k configure' anytime to redo the wizard
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
ZSHRC
  echo "  ✓ .zshrc created"
fi

# Set Zsh as default shell
if [ "$SHELL" != "$(which zsh)" ]; then
  chsh -s "$(which zsh)"
  echo "  ✓ Default shell changed to Zsh (takes effect after re-login)"
fi


# ── SECTION 4: DOCKER ────────────────────────────────────
echo ""
echo "==> [4/8] Installing Docker..."

if ! command -v docker &>/dev/null; then
  # Add Docker's official GPG key to verify packages
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  sudo chmod a+r /etc/apt/keyrings/docker.gpg

  # Add Docker's official apt repository
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

  sudo apt update
  sudo apt install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

  # Allow running docker without sudo
  sudo usermod -aG docker "$USER"
  echo "  ✓ Docker installed"
else
  echo "  ✓ Docker already installed, skipping"
fi


# ── SECTION 5: JDK 24 ────────────────────────────────────
echo ""
echo "==> [5/8] Installing JDK 24..."

if ! command -v java &>/dev/null; then
  wget -q https://download.oracle.com/java/24/latest/jdk-24_linux-x64_bin.deb \
    -O /tmp/jdk-24.deb
  sudo dpkg -i /tmp/jdk-24.deb
  rm /tmp/jdk-24.deb
  echo "  ✓ JDK 24 installed"
else
  echo "  ✓ Java already installed: $(java -version 2>&1 | head -1)"
fi


# ── SECTION 6: CLOUDFLARED ───────────────────────────────
echo ""
echo "==> [6/8] Installing Cloudflared..."

if ! command -v cloudflared &>/dev/null; then
  curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb \
    -o /tmp/cloudflared.deb
  sudo dpkg -i /tmp/cloudflared.deb
  rm /tmp/cloudflared.deb
  echo "  ✓ Cloudflared installed"
else
  echo "  ✓ Cloudflared already installed, skipping"
fi


# ── SECTION 7: SNAP APPS ─────────────────────────────────
echo ""
echo "==> [7/8] Installing Snap apps..."

# Helper: install a snap package only if not already installed
install_snap() {
  local pkg="$1"
  local flag="${2:-}"  # optional flag e.g. --classic (see README)
  if ! snap list "$pkg" &>/dev/null; then
    sudo snap install "$pkg" $flag
    echo "  ✓ Installed: $pkg"
  else
    echo "  ✓ $pkg already installed, skipping"
  fi
}

install_snap code        --classic
install_snap dbeaver-ce
install_snap postman


# ── SECTION 8: NVM + NODE + ANGULAR CLI ──────────────────
echo ""
echo "==> [8/8] Installing NVM + Node + Angular CLI..."

if [ ! -d "$HOME/.nvm" ]; then
  curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
  echo "  ✓ NVM installed"
fi

# Load NVM into current shell session so we can use it right away
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

nvm install 22
nvm use 22
nvm alias default 22
echo "  ✓ Node $(node -v) installed"

if ! command -v ng &>/dev/null; then
  npm install -g @angular/cli@20
  echo "  ✓ Angular CLI installed"
fi


# ── DOTFILES: COPY CONFIG FILES ──────────────────────────
echo ""
echo "==> Copying config files..."

# Helper: copy a file, auto-backup if destination already exists
copy_file() {
  local src="$1"
  local dest="$2"
  if [ -f "$src" ]; then
    [ -f "$dest" ] && mv "$dest" "$dest.bak.$(date +%s)"
    cp "$src" "$dest"
    echo "  ✓ Copied: $dest"
  fi
}

copy_file "$DOTFILES_DIR/dotfiles/.gitconfig" "$HOME/.gitconfig"
copy_file "$DOTFILES_DIR/dotfiles/.zshrc"     "$HOME/.zshrc"

# Copy SSH config only (never copy private key from repo)
if [ -f "$DOTFILES_DIR/dotfiles/ssh_config" ]; then
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  cp "$DOTFILES_DIR/dotfiles/ssh_config" "$HOME/.ssh/config"
  chmod 600 "$HOME/.ssh/config"
  echo "  ✓ SSH config copied"
fi


# ── VS CODE EXTENSIONS ────────────────────────────────────
echo ""
echo "==> Installing VS Code extensions..."

if command -v code &>/dev/null && [ -f "$DOTFILES_DIR/vscode-extensions.txt" ]; then
  while IFS= read -r ext; do
    code --install-extension "$ext" --force 2>/dev/null
  done < "$DOTFILES_DIR/vscode-extensions.txt"
  echo "  ✓ Extensions installed"
else
  echo "  ! Skipping (VS Code not found or vscode-extensions.txt missing)"
fi


# ── CLEANUP ───────────────────────────────────────────────
echo ""
echo "==> Cleaning up..."
sudo apt autoremove -y
sudo apt autoclean


# ── DONE ──────────────────────────────────────────────────
echo ""
echo "======================================"
echo "  Setup complete!"
echo ""
echo "  Manual steps remaining:"
echo "  1. SSH private key: copy id_ed25519 to ~/.ssh/ manually"
echo "  2. Re-login for Docker to work without sudo + Zsh as default shell"
echo "  3. Set terminal font to 'MesloLGS NF' for Powerlevel10k icons"
echo "  4. Run 'p10k configure' to set up your Powerlevel10k style"
echo "======================================"
echo ""
read -rp "Reboot now? (y/N): " do_reboot
if [[ "$do_reboot" =~ ^[Yy]$ ]]; then
  sudo reboot
fi