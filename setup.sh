#!/usr/bin/env bash
# ==============================================================
#  Ubuntu Desktop Setup Script
#  Usage: wget -qO- https://raw.githubusercontent.com/.../setup.sh | bash
#         curl -sSL https://raw.githubusercontent.com/.../setup.sh | bash
# ==============================================================
set -eo pipefail  # Stop on error, but allow unset variables (needed for pipe execution)

echo "======================================"
echo "  Ubuntu Desktop Setup"
echo "======================================"


# ── COLLECT USER INPUT ────────────────────────────────────
echo ""
echo "==> Configuration (press Enter to skip any field)"
echo ""

read -rp "  Git name        : " GIT_NAME
read -rp "  Git email       : " GIT_EMAIL
read -rp "  GitHub username : " GITHUB_USERNAME
read -rp "  SSH hostname    : " SSH_HOST
read -rp "  SSH username    : " SSH_USER

echo ""


# ── SECTION 1: SYSTEM UPDATE ──────────────────────────────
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

# Set Zsh as default shell using sudo to avoid PAM password prompt in pipe mode
if [ "$SHELL" != "$(which zsh)" ]; then
  sudo chsh -s "$(which zsh)" "$USER"
  echo "  ✓ Default shell changed to Zsh (takes effect after re-login)"
fi


# ── SECTION 4: DOCKER ────────────────────────────────────
echo ""
echo "==> [4/8] Installing Docker..."

if ! command -v docker &>/dev/null; then
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  sudo chmod a+r /etc/apt/keyrings/docker.gpg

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

install_snap() {
  local pkg="$1"
  local flag="${2:-}"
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


# ── GIT CONFIG ────────────────────────────────────────────
echo ""
echo "==> Setting up Git config..."

if [ -n "$GIT_NAME" ] && [ -n "$GIT_EMAIL" ]; then
  if [ -f "$HOME/.gitconfig" ]; then
    read -rp "  .gitconfig already exists. Overwrite? (y/N): " overwrite_git
    if [[ "$overwrite_git" =~ ^[Yy]$ ]]; then
      cp "$HOME/.gitconfig" "$HOME/.gitconfig.bak.$(date +%s)"
      WRITE_GIT=true
    else
      WRITE_GIT=false
    fi
  else
    WRITE_GIT=true
  fi

  if [ "${WRITE_GIT:-false}" = true ]; then
    cat > "$HOME/.gitconfig" << GITCONFIG
[user]
	name = $GIT_NAME
	email = $GIT_EMAIL
[credential]
	helper = store
[core]
	autocrlf = input
GITCONFIG
    echo "  ✓ .gitconfig created"
  fi
else
  echo "  ! Skipped (no Git name/email provided)"
fi


# ── SSH CONFIG ────────────────────────────────────────────
echo ""
echo "==> Setting up SSH config..."

if [ -n "$SSH_HOST" ] && [ -n "$SSH_USER" ]; then
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"

  if [ -f "$HOME/.ssh/config" ]; then
    read -rp "  SSH config already exists. Overwrite? (y/N): " overwrite_ssh
    if [[ "$overwrite_ssh" =~ ^[Yy]$ ]]; then
      cp "$HOME/.ssh/config" "$HOME/.ssh/config.bak.$(date +%s)"
      WRITE_SSH=true
    else
      WRITE_SSH=false
    fi
  else
    WRITE_SSH=true
  fi

  if [ "${WRITE_SSH:-false}" = true ]; then
    cat > "$HOME/.ssh/config" << SSHCONFIG
Host $SSH_HOST
  HostName $SSH_HOST
  User $SSH_USER
  IdentityFile ~/.ssh/id_ed25519
  ProxyCommand cloudflared access ssh --hostname %h
SSHCONFIG
    chmod 600 "$HOME/.ssh/config"
    echo "  ✓ SSH config created"
  fi
else
  echo "  ! Skipped (no SSH hostname/username provided)"
fi


# ── VS CODE EXTENSIONS ────────────────────────────────────
echo ""
echo "==> Installing VS Code extensions..."

if [ -n "$GITHUB_USERNAME" ] && command -v code &>/dev/null; then
  EXT_URL="https://raw.githubusercontent.com/$GITHUB_USERNAME/Profile-Setup/main/vscode-extensions.txt"
  if curl -fsSL "$EXT_URL" -o /tmp/vscode-extensions.txt 2>/dev/null; then
    while IFS= read -r ext; do
      code --install-extension "$ext" --force 2>/dev/null
    done < /tmp/vscode-extensions.txt
    rm /tmp/vscode-extensions.txt
    echo "  ✓ Extensions installed"
  else
    echo "  ! Could not fetch vscode-extensions.txt from GitHub"
  fi
else
  echo "  ! Skipped (no GitHub username provided or VS Code not found)"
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
echo "  2. Re-login for Docker + Zsh to take effect"
echo "  3. Set terminal font to 'MesloLGS NF' for Powerlevel10k icons"
echo "  4. Run 'p10k configure' to set up your Powerlevel10k style"
echo "======================================"
echo ""
read -rp "Reboot now? (y/N): " do_reboot
if [[ "$do_reboot" =~ ^[Yy]$ ]]; then
  sudo reboot
fi