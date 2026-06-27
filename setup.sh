#!/usr/bin/env bash
set -eo pipefail

echo "======================================"
echo "  Ubuntu Desktop Setup"
echo "======================================"


# ── HELPERS ───────────────────────────────────────────────
ask()     { printf "  %s: " "$1"; }
confirm() { printf "  %s (y/N): " "$1"; read -r _ans < /dev/tty; [[ "$_ans" =~ ^[Yy]$ ]]; }


# ── DETECT EXISTING ENVIRONMENT ───────────────────────────
echo ""
echo "==> Detecting existing environment..."
echo ""

EXISTING_JAVA=$(java -version 2>&1 | head -1 || echo "")
[ -n "$EXISTING_JAVA" ] && echo "  ✓ Java   : $EXISTING_JAVA"   || echo "  ✗ Java   : not found"

EXISTING_MVN=$(mvn -version 2>/dev/null | head -1 || echo "")
[ -n "$EXISTING_MVN" ]  && echo "  ✓ Maven  : $EXISTING_MVN"    || echo "  ✗ Maven  : not found"

EXISTING_NODE=$(node -v 2>/dev/null || echo "")
[ -n "$EXISTING_NODE" ] && echo "  ✓ Node   : $EXISTING_NODE"   || echo "  ✗ Node   : not found"

[ -d "$HOME/.nvm" ]     && echo "  ✓ NVM    : installed"         || echo "  ✗ NVM    : not found"

EXISTING_DOCKER=$(docker -v 2>/dev/null || echo "")
[ -n "$EXISTING_DOCKER" ] && echo "  ✓ Docker : $EXISTING_DOCKER" || echo "  ✗ Docker : not found"

EXISTING_NG=$(ng version 2>/dev/null | grep "Angular CLI" | head -1 || echo "")
[ -n "$EXISTING_NG" ]   && echo "  ✓ $EXISTING_NG"               || echo "  ✗ Angular CLI: not found"

[ "$SHELL" = "$(which zsh 2>/dev/null)" ] \
  && echo "  ✓ Zsh    : default shell" || echo "  ✗ Zsh    : not default shell"

[ -d "$HOME/.oh-my-zsh" ] \
  && echo "  ✓ OMZ    : installed"     || echo "  ✗ OMZ    : not found"

EXISTING_GIT_NAME=$(git config --global user.name 2>/dev/null || echo "")
EXISTING_GIT_EMAIL=$(git config --global user.email 2>/dev/null || echo "")
[ -n "$EXISTING_GIT_NAME" ] \
  && echo "  ✓ Git    : $EXISTING_GIT_NAME <$EXISTING_GIT_EMAIL>" \
  || echo "  ✗ Git    : not configured"

EXISTING_SSH_HOST=$(grep -m1 "^Host " "$HOME/.ssh/config" 2>/dev/null | awk '{print $2}' || echo "")
EXISTING_SSH_USER=$(grep -m1 "^\s*User " "$HOME/.ssh/config" 2>/dev/null | awk '{print $2}' || echo "")
[ -n "$EXISTING_SSH_HOST" ] \
  && echo "  ✓ SSH    : $EXISTING_SSH_USER@$EXISTING_SSH_HOST" \
  || echo "  ✗ SSH    : not configured"

echo ""


# ── COLLECT USER INPUT ────────────────────────────────────
# Read from /dev/tty so input works even when piped via wget | bash
echo "==> Configuration"
echo ""

if [ -n "$EXISTING_GIT_NAME" ]; then
  echo "  Git already configured: $EXISTING_GIT_NAME <$EXISTING_GIT_EMAIL>"
  if confirm "Change Git config?"; then
    ask "Git name";  read -r GIT_NAME  < /dev/tty
    ask "Git email"; read -r GIT_EMAIL < /dev/tty
  else
    GIT_NAME="$EXISTING_GIT_NAME"
    GIT_EMAIL="$EXISTING_GIT_EMAIL"
  fi
else
  ask "Git name";  read -r GIT_NAME  < /dev/tty
  ask "Git email"; read -r GIT_EMAIL < /dev/tty
fi

EXISTING_GITHUB=$(git config --global github.user 2>/dev/null || echo "")
if [ -n "$EXISTING_GITHUB" ]; then
  echo "  GitHub username already set: $EXISTING_GITHUB"
  if confirm "Change GitHub username?"; then
    ask "GitHub username"; read -r GITHUB_USERNAME < /dev/tty
  else
    GITHUB_USERNAME="$EXISTING_GITHUB"
  fi
else
  ask "GitHub username"; read -r GITHUB_USERNAME < /dev/tty
fi

if [ -n "$EXISTING_SSH_HOST" ]; then
  echo "  SSH config already exists: $EXISTING_SSH_USER@$EXISTING_SSH_HOST"
  if confirm "Change SSH config?"; then
    ask "SSH hostname (e.g. ssh.example.com)"; read -r SSH_HOST < /dev/tty
    ask "SSH username (default: $USER)";       read -r SSH_USER < /dev/tty
    SSH_USER="${SSH_USER:-$USER}"
  else
    SSH_HOST="$EXISTING_SSH_HOST"
    SSH_USER="${EXISTING_SSH_USER:-$USER}"
  fi
else
  ask "SSH hostname (e.g. ssh.example.com)"; read -r SSH_HOST < /dev/tty
  ask "SSH username (default: $USER)";       read -r SSH_USER < /dev/tty
  SSH_USER="${SSH_USER:-$USER}"
fi

if [ -z "$EXISTING_JAVA" ]; then
  ask "JDK version to install (default: 24)"; read -r JDK_VERSION < /dev/tty
  JDK_VERSION="${JDK_VERSION:-24}"
else
  JDK_VERSION=""
fi

if [ -z "$EXISTING_NODE" ]; then
  ask "Node version to install (default: 22)"; read -r NODE_VERSION < /dev/tty
  NODE_VERSION="${NODE_VERSION:-22}"
else
  NODE_VERSION=""
fi

echo ""


# ── SECTION 1: SYSTEM UPDATE ──────────────────────────────
echo "==> [1/9] Updating system..."
sudo apt update && sudo apt upgrade -y


# ── SECTION 2: BASE PACKAGES ─────────────────────────────
echo ""
echo "==> [2/9] Installing base packages..."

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

# Auto-configure ibus-unikey input source so user doesn't need to do it manually
ibus restart 2>/dev/null || true
gsettings set org.gnome.desktop.input-sources sources \
  "[('xkb', 'us'), ('ibus', 'Unikey')]" 2>/dev/null || true
echo "  ✓ ibus-unikey configured"


# ── SECTION 3: ZSH + OH MY ZSH + POWERLEVEL10K ───────────
echo ""
echo "==> [3/9] Installing Zsh + Oh My Zsh + Powerlevel10k..."

if ! command -v zsh &>/dev/null; then
  sudo apt install -y zsh
fi

if [ ! -d "$HOME/.oh-my-zsh" ]; then
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
    "" --unattended
  echo "  ✓ Oh My Zsh installed"
else
  echo "  ✓ Oh My Zsh already installed, skipping"
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

if [ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
    "$ZSH_CUSTOM/themes/powerlevel10k"
  echo "  ✓ Powerlevel10k installed"
else
  echo "  ✓ Powerlevel10k already installed, skipping"
fi

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
  git clone https://github.com/zsh-users/zsh-autosuggestions \
    "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
  echo "  ✓ zsh-autosuggestions installed"
fi

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
  git clone https://github.com/zsh-users/zsh-syntax-highlighting \
    "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
  echo "  ✓ zsh-syntax-highlighting installed"
fi

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-completions" ]; then
  git clone https://github.com/zsh-users/zsh-completions \
    "$ZSH_CUSTOM/plugins/zsh-completions"
  echo "  ✓ zsh-completions installed"
fi

echo "  Installing MesloLGS Nerd Font (required for Powerlevel10k icons)..."
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
FONT_BASE="https://github.com/romkatv/powerlevel10k-media/raw/master"
for font in \
  "MesloLGS NF Regular.ttf" \
  "MesloLGS NF Bold.ttf" \
  "MesloLGS NF Italic.ttf" \
  "MesloLGS NF Bold Italic.ttf"; do
  if [ ! -f "$FONT_DIR/$font" ]; then
    wget -q --show-progress "$FONT_BASE/${font// /%20}" -O "$FONT_DIR/$font"
  fi
done
fc-cache -f -v "$FONT_DIR" > /dev/null 2>&1
echo "  ✓ MesloLGS Nerd Font installed"

# Always overwrite .zshrc — OMZ installer creates its own .zshrc first,
# so a "if [ ! -f .zshrc ]" guard would never trigger.
cat > "$HOME/.zshrc" << 'ZSHRC'
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

plugins=(
  git
  docker
  docker-compose
  node
  nvm
  npm
  zsh-autosuggestions
  zsh-syntax-highlighting
  zsh-completions
)

source $ZSH/oh-my-zsh.sh

# History — persist across sessions and share between terminal tabs
HISTSIZE=10000
SAVEHIST=10000
HISTFILE=~/.zsh_history
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt SHARE_HISTORY
setopt INC_APPEND_HISTORY

setopt NO_BEEP

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#666666"
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# Java
export JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java) 2>/dev/null)) 2>/dev/null || echo "")
[ -n "$JAVA_HOME" ] && export PATH="$JAVA_HOME/bin:$PATH"

# Maven
export M2_HOME=/usr/share/maven
export PATH="$M2_HOME/bin:$PATH"

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# Angular CLI tab completion — guard prevents error if ng is not yet in PATH
command -v ng &>/dev/null && source <(ng completion script)

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
ZSHRC
echo "  ✓ .zshrc written"

if [ "$SHELL" != "$(which zsh)" ]; then
  sudo chsh -s "$(which zsh)" "$USER"
  echo "  ✓ Default shell changed to Zsh (takes effect after re-login)"
fi


# ── SECTION 4: DOCKER ────────────────────────────────────
echo ""
echo "==> [4/9] Installing Docker..."

if [ -z "$EXISTING_DOCKER" ]; then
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

  # Add current user to docker group so docker can be run without sudo
  sudo usermod -aG docker "$USER"
  echo "  ✓ Docker installed"
else
  echo "  ✓ Docker already installed, skipping"
fi


# ── SECTION 5: JDK ───────────────────────────────────────
echo ""
echo "==> [5/9] Installing JDK..."

if [ -n "$JDK_VERSION" ]; then
  # Eclipse Temurin (OpenJDK) — more stable than Oracle, no license acceptance needed
  wget -q -O - https://packages.adoptium.net/artifactory/api/gpg/key/public \
    | sudo gpg --dearmor -o /etc/apt/keyrings/adoptium.gpg
  echo "deb [signed-by=/etc/apt/keyrings/adoptium.gpg] \
    https://packages.adoptium.net/artifactory/deb \
    $(. /etc/os-release && echo "$VERSION_CODENAME") main" \
    | sudo tee /etc/apt/sources.list.d/adoptium.list > /dev/null
  sudo apt update
  sudo apt install -y "temurin-${JDK_VERSION}-jdk"
  echo "  ✓ JDK $JDK_VERSION (Temurin) installed"
else
  echo "  ✓ Java already installed, skipping"
fi


# ── SECTION 6: MAVEN ─────────────────────────────────────
echo ""
echo "==> [6/9] Installing Maven..."

if [ -z "$EXISTING_MVN" ]; then
  sudo apt install -y maven
  echo "  ✓ Maven installed"
else
  echo "  ✓ Maven already installed, skipping"
fi


# ── SECTION 7: CLOUDFLARED ───────────────────────────────
echo ""
echo "==> [7/9] Installing Cloudflared..."

if ! command -v cloudflared &>/dev/null; then
  curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb \
    -o /tmp/cloudflared.deb
  sudo dpkg -i /tmp/cloudflared.deb
  rm /tmp/cloudflared.deb
  echo "  ✓ Cloudflared installed"
else
  echo "  ✓ Cloudflared already installed, skipping"
fi


# ── SECTION 8: VS CODE + DBEAVER + POSTMAN ───────────────
echo ""
echo "==> [8/9] Installing VS Code, DBeaver, Postman..."

# VS Code via Microsoft apt repo — faster startup than the Snap version
if ! command -v code &>/dev/null; then
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc \
    | sudo gpg --dearmor -o /etc/apt/keyrings/microsoft.gpg
  echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/microsoft.gpg] \
    https://packages.microsoft.com/repos/code stable main" \
    | sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null
  sudo apt update
  sudo apt install -y code
  echo "  ✓ VS Code installed"
else
  echo "  ✓ VS Code already installed, skipping"
fi

if ! snap list dbeaver-ce &>/dev/null; then
  sudo snap install dbeaver-ce
  echo "  ✓ DBeaver CE installed"
else
  echo "  ✓ DBeaver CE already installed, skipping"
fi

if ! snap list postman &>/dev/null; then
  sudo snap install postman
  echo "  ✓ Postman installed"
else
  echo "  ✓ Postman already installed, skipping"
fi


# ── SECTION 9: NVM + NODE + ANGULAR CLI ──────────────────
echo ""
echo "==> [9/9] Installing NVM + Node + Angular CLI..."

if [ ! -d "$HOME/.nvm" ]; then
  curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
  echo "  ✓ NVM installed"
fi

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

if ! command -v nvm &>/dev/null; then
  echo "  ! NVM failed to load — skipping Node and Angular CLI install"
else
  if [ -n "$NODE_VERSION" ]; then
    nvm install "$NODE_VERSION"
    nvm use "$NODE_VERSION"
    nvm alias default "$NODE_VERSION"
    echo "  ✓ Node $(node -v) installed"
  else
    echo "  ✓ Node already installed, skipping"
  fi

  if ! command -v ng &>/dev/null; then
    # Angular CLI 20 requires Node 20+ — compatible with Node 22
    npm install -g @angular/cli@20
    echo "  ✓ Angular CLI installed"
  else
    echo "  ✓ Angular CLI already installed, skipping"
  fi
fi


# ── GIT CONFIG ────────────────────────────────────────────
echo ""
echo "==> Setting up Git config..."

if [ -n "$GIT_NAME" ] && [ -n "$GIT_EMAIL" ]; then
  [ -f "$HOME/.gitconfig" ] && cp "$HOME/.gitconfig" "$HOME/.gitconfig.bak.$(date +%s)"
  cat > "$HOME/.gitconfig" << GITCONFIG
[user]
	name = $GIT_NAME
	email = $GIT_EMAIL
[github]
	user = $GITHUB_USERNAME
[credential]
	# Uses GNOME Keyring (libsecret) — credentials are NOT stored in plaintext
	helper = /usr/share/doc/git/contrib/credential/libsecret/git-credential-libsecret
[core]
	autocrlf = input
GITCONFIG
  echo "  ✓ .gitconfig written"
else
  echo "  ! Skipped (no Git name/email provided)"
fi


# ── SSH CONFIG ────────────────────────────────────────────
echo ""
echo "==> Setting up SSH config..."

if [ -n "$SSH_HOST" ]; then
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  [ -f "$HOME/.ssh/config" ] && cp "$HOME/.ssh/config" "$HOME/.ssh/config.bak.$(date +%s)"
  cat > "$HOME/.ssh/config" << SSHCONFIG
Host $SSH_HOST
  HostName $SSH_HOST
  User $SSH_USER
  IdentityFile ~/.ssh/id_ed25519
  ProxyCommand cloudflared access ssh --hostname %h
SSHCONFIG
  chmod 600 "$HOME/.ssh/config"
  echo "  ✓ SSH config written for $SSH_HOST"
else
  echo "  ! Skipped (no SSH hostname provided)"
fi


# ── VS CODE EXTENSIONS ────────────────────────────────────
echo ""
echo "==> Installing VS Code extensions..."

if [ -n "$GITHUB_USERNAME" ] && command -v code &>/dev/null; then
  EXT_URL="https://raw.githubusercontent.com/$GITHUB_USERNAME/Profile-Setup/main/vscode-extensions.txt"
  if curl -fsSL "$EXT_URL" -o /tmp/vscode-extensions.txt 2>/dev/null; then
    FAILED=0
    while IFS= read -r ext; do
      [ -z "$ext" ] && continue
      if ! code --install-extension "$ext" --force 2>/dev/null; then
        echo "  ! Failed: $ext"
        FAILED=$((FAILED + 1))
      fi
    done < /tmp/vscode-extensions.txt
    rm /tmp/vscode-extensions.txt
    [ "$FAILED" -eq 0 ] \
      && echo "  ✓ All extensions installed" \
      || echo "  ! $FAILED extension(s) failed to install"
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
echo "  1. Copy SSH private key:  cp id_ed25519 ~/.ssh/ && chmod 600 ~/.ssh/id_ed25519"
echo "  2. Re-login for Docker group and Zsh to take effect (no reboot needed)"
echo "  3. Set terminal font to 'MesloLGS NF' in GNOME Terminal preferences"
echo "  4. Run 'p10k configure' to set up your Powerlevel10k style"
echo "======================================"
echo ""

# Re-login (not reboot) is enough for Docker group and Zsh shell change to take effect
read -rp "Log out now to apply Docker group and Zsh changes? (y/N): " do_logout < /dev/tty
if [[ "$do_logout" =~ ^[Yy]$ ]]; then
  gnome-session-quit --logout --no-prompt
fi