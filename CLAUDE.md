# CLAUDE.md

macOS dotfiles repo — Zsh, Git, Homebrew, dev tools across `work`, `personal`, and `agent` profiles.

## Setup

`./install.sh` — prompts for profile, installs, symlinks dotfiles to `$HOME`. Profile in `~/.dotfiles_profile`. Idempotent.

## Architecture

```
.gitignore
.secrets.example      # template for ~/.secrets
install.sh
hooks/                # brewup hooks shared by every profile
  before-brewup/      # *.zsh run by brewup before its brew steps
  after-brewup/       # *.zsh run by brewup after all brew steps succeed
zsh/
  .zshenv             # derives $DOTFILES, sources ~/.dotfiles_profile, inits Homebrew
  .zshrc              # Oh My Zsh + Powerlevel10k + sources conf.d/*.zsh
  conf.d/
    aliases.zsh       # shell aliases + brewup, reload
    exports.zsh       # PATH setup (mise, nvm, bun, uv, gcloud)
    functions.zsh     # utility fns + claude-plugin/claude-setup helpers
git/
  .gitconfig          # includes ~/.gitconfig.local for user-specific overrides
  .gitignore_global
powerlevel10k/
  .p10k.zsh           # Pure-style prompt config
profiles/
  work/Brewfile       # work machine packages
  work/hooks/         # brewup hooks for the work profile only (same layout as hooks/)
  personal/Brewfile   # personal machine packages
  agent/Brewfile      # agent machine packages
```

## Design Notes

- **$DOTFILES derived dynamically** — `.zshenv` resolves symlink to find repo root
- **nvm sourced manually** — OMZ nvm plugin skipped; Homebrew installs to non-standard path
- **mise activated in `exports.zsh`** — `mise activate zsh` eval'd under a `command -v mise` guard so shims/completions wire up on every interactive shell; its shim dir is prepended to PATH so it wins over nvm/bun at lookup time without any source-order coordination
- **`~/.zshrc` is a real file, not a symlink** — `install.sh` creates it to source `zsh/.zshrc`, so lines appended by installers (Herd, DevRelay) stay out of the repo
- **Local files never committed** — `~/.zshrc`, `~/.secrets`, `~/.zshrc.local`, `~/.gitconfig.local`, `~/.dotfiles_profile`
- **Brewfiles declare packages, not exact versions** — Homebrew Bundle has no version-pinning lock files. Commit Brewfile edits; use project-local mise version configuration for reproducible runtimes, not Homebrew apps or formulae.
- **patchark/casks tap (work and personal)** — patched apps from a private tap. Casks are tap-prefixed (`patchark/casks/<app>`) to avoid clashing with upstream homebrew-cask. Needs `HOMEBREW_GITHUB_API_TOKEN` (classic PAT, repo scope) in `~/.secrets` to clone the tap (via the `credential "https://github.com/patchark"` helper in `git/.gitconfig`) and download private release assets; without it `brew bundle` fails at the tap step. For first install, export the token in the launching shell or fill in `~/.secrets` after setup and retry `brewup` from a new terminal.

## Working With This Repo

- Modify aliases/functions/exports in `zsh/conf.d/` — one file per concern
- Brewfiles use Bundle syntax: `brew`, `cask`, `tap`, `mas`
- `brewup` — runs `brew bundle` for active profile (`$DOTFILES_PROFILE`), wrapped by `{before,after}-brewup/*.zsh` hooks: shared ones in `hooks/`, profile ones in `profiles/<name>/hooks/`. Order: shared before → profile before → brew → profile after → shared after
- `reload` — `exec $SHELL -l`; use after editing dotfiles
- `claude-plugin <name>` — enables MCP plugin in `.claude/settings.local.json`
- `claude-setup` — enables serena + context7 for current project
- Never read `~/.secrets` / `.secrets` (`.secrets.example` is safe)
