#!/usr/bin/env bash
# Dotfiles installer — run with: bash install.sh
# Do NOT pipe this script (curl ... | bash) — it uses interactive prompts.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Dotfiles: $DOTFILES"

# ── 1. Homebrew ────────────────────────────────────────────────────────────────
if command -v brew &>/dev/null; then
  brew_command="$(command -v brew)"
else
  echo "==> Installing Homebrew..."
  homebrew_installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  /bin/bash -c "$homebrew_installer"
  brew_command="/opt/homebrew/bin/brew"
fi
homebrew_env="$("$brew_command" shellenv)"
eval "$homebrew_env"
echo "==> Homebrew ready"

# ── 2. Profile selection ───────────────────────────────────────────────────────
while true; do
  read -rp "==> Profile [work/personal/agent]: " PROFILE
  [[ "$PROFILE" == "work" || "$PROFILE" == "personal" || "$PROFILE" == "agent" ]] && break
  echo "    Enter 'work', 'personal' or 'agent'"
done

# ── 3. Persist profile ─────────────────────────────────────────────────────────
echo "export DOTFILES_PROFILE=$PROFILE" > "$HOME/.dotfiles_profile"
echo "==> Profile '$PROFILE' saved to ~/.dotfiles_profile"

# ── 4. Homebrew packages ───────────────────────────────────────────────────────
echo "==> Installing packages from profiles/$PROFILE/Brewfile..."
if brew bundle --file="$DOTFILES/profiles/$PROFILE/Brewfile"; then
  echo "==> Packages installed."
else
  echo "==> Some packages failed to install; continuing setup."
  echo "    Re-run 'brewup' after setup."
fi

# ── 5. Oh My Zsh ───────────────────────────────────────────────────────────────
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  echo "==> Installing Oh My Zsh..."
  oh_my_zsh_installer="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  RUNZSH=no CHSH=no sh -c "$oh_my_zsh_installer"
else
  echo "==> Oh My Zsh already installed, skipping"
fi

# ── 6. ZSH_CUSTOM ─────────────────────────────────────────────────────────────
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# ── 7. Powerlevel10k ──────────────────────────────────────────────────────────
if [[ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
  echo "==> Installing Powerlevel10k..."
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
    "$ZSH_CUSTOM/themes/powerlevel10k"
else
  echo "==> Powerlevel10k already installed, skipping"
fi

# ── 8. Zsh plugins ────────────────────────────────────────────────────────────
if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]]; then
  echo "==> Installing zsh-autosuggestions..."
  git clone https://github.com/zsh-users/zsh-autosuggestions \
    "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
fi

if [[ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]]; then
  echo "==> Installing zsh-syntax-highlighting..."
  git clone https://github.com/zsh-users/zsh-syntax-highlighting \
    "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
fi

# ── 9. nvm directory ──────────────────────────────────────────────────────────
mkdir -p "$HOME/.nvm"

# ── 10. Symlink topics ────────────────────────────────────────────────────────
echo "==> Symlinking dotfiles..."
# ~/.zshrc is a real file that sources the repo's copy, so lines appended by
# other installers (Herd, DevRelay, ...) stay out of the repo.
zshrc_source='source "$DOTFILES/zsh/.zshrc"'
for topic in zsh git powerlevel10k; do
  for file in "$DOTFILES/$topic"/.*; do
    name="$(basename "$file")"
    [[ "$name" == "." || "$name" == ".." ]] && continue
    [[ -d "$file" ]] && continue   # skip conf.d and other subdirs
    target="$HOME/$name"
    if [[ "$name" == ".zshrc" && ! -L "$target" ]] && grep -qsxF "$zshrc_source" "$target"; then
      echo "  Keeping ~/.zshrc (already sources $file)"
      continue
    fi
    if [[ -e "$target" && ! -L "$target" ]]; then
      backup="${target}.backup"
      backup_index=0
      while [[ -e "$backup" || -L "$backup" ]]; do
        backup_index=$((backup_index + 1))
        backup="${target}.backup.$backup_index"
      done
      echo "  Backing up $target → $backup"
      mv "$target" "$backup"
    fi
    if [[ "$name" == ".zshrc" ]]; then
      rm -f "$target"   # an old symlink would send the write into the repo
      printf '%s\n' "# Machine-local, not in the dotfiles repo. Tools may append below." "$zshrc_source" > "$target"
      echo "  Created: ~/.zshrc (sources $file)"
      continue
    fi
    ln -sf "$file" "$target"
    echo "  Linked: ~/$name → $file"
  done
done

# ── 11. ~/.secrets ────────────────────────────────────────────────────────────
if [[ ! -f "$HOME/.secrets" ]]; then
  install -m 600 "$DOTFILES/.secrets.example" "$HOME/.secrets"
  echo "==> Created ~/.secrets from template — fill it in"
fi

# ── 12. ~/.gitconfig.local ────────────────────────────────────────────────────
if [[ ! -f "$HOME/.gitconfig.local" ]]; then
  cat > "$HOME/.gitconfig.local" <<'EOF'
[user]
  name = Your Name
  email = you@example.com
EOF
  echo "==> Created ~/.gitconfig.local — fill in your name and email"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo "✓ Done! Next steps:"
echo "  1. Open a new terminal (or: source ~/.zshrc)"
echo "  2. Edit ~/.gitconfig.local — add your name and email"
echo "  3. Edit ~/.secrets — add any API keys or tokens"
echo "  4. Run 'p10k configure' to set up your prompt"
