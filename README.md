# dotfiles

macOS dotfiles for `work`, `personal`, and `agent` machines. Manages shell config, Git config, and Homebrew packages via profiles.

## Structure

```
dotfiles/
├── install.sh              # Bootstrap script — run this on a new machine
├── .secrets.example        # Template for ~/.secrets (API keys, tokens)
├── hooks/                  # brewup hooks shared by every profile
│   ├── before-brewup/      # *.zsh run before brewup's brew steps
│   └── after-brewup/       # *.zsh run after they all succeed
├── profiles/
│   ├── personal/Brewfile   # Personal machine packages
│   ├── agent/Brewfile      # Agent machine packages
│   └── work/
│       ├── Brewfile        # Work machine packages
│       └── hooks/          # brewup hooks for this profile only (same layout)
├── zsh/
│   ├── .zshenv             # Sets $DOTFILES, $DOTFILES_PROFILE, Homebrew PATH
│   ├── .zshrc              # Oh My Zsh, Powerlevel10k, sources conf.d/
│   └── conf.d/
│       ├── aliases.zsh
│       ├── exports.zsh     # PATH exports (nvm, gcloud, etc.)
│       └── functions.zsh   # Shell utilities + Claude Code helpers
├── git/
│   ├── .gitconfig          # Shared config; includes ~/.gitconfig.local
│   └── .gitignore_global
└── powerlevel10k/
    └── .p10k.zsh           # Prompt config (regenerate with `p10k configure`)
```

## Setup

```bash
git clone <repo> ~/dotfiles
bash ~/dotfiles/install.sh
```

The installer will:

1. Install Homebrew if missing
2. Ask for a profile (`work`, `personal`, or `agent`)
3. Run `brew bundle` for that profile's Brewfile
4. Install Oh My Zsh, Powerlevel10k, and zsh plugins
5. Symlink dotfiles from `zsh/`, `git/`, and `powerlevel10k/` into `$HOME`, except `~/.zshrc`, which it creates as a real file that sources `zsh/.zshrc`
6. Create `~/.secrets` from `.secrets.example` (fill in API keys/tokens)
7. Create `~/.gitconfig.local` (fill in your name and email)

After install, open a new terminal or run `source ~/.zshrc`, then run `p10k configure` to set up your prompt.

## Updating packages

```bash
brewup
```

This runs `brew bundle upgrade` against the active profile's Brewfile, upgrades auto-updating casks, removes packages not listed in that Brewfile, and cleans the Homebrew cache. Review unlisted packages before updating:

```bash
brew bundle cleanup --file="$DOTFILES/profiles/$DOTFILES_PROFILE/Brewfile"
```

For setup that Homebrew doesn't do itself, add a `*.zsh` script to a `before-brewup/` or `after-brewup/` folder: under `hooks/` to run it for every profile, or under `profiles/<name>/hooks/` for one profile. Hooks run in name order, each in its own `zsh -f`, and the shared hooks wrap the profile's: shared before, profile before, brew steps, profile after, shared after. A failing before hook stops `brewup`; after hooks run only when every brew step succeeded. For example, `profiles/work/hooks/after-brewup/docker-cli-plugins.zsh` links Homebrew's `docker-compose` and `docker-buildx` into `~/.docker/cli-plugins` for Colima.

Brewfiles declare packages, not exact versions. Homebrew is a rolling-release package manager; [Homebrew Bundle does not support version-pinning lock files](https://docs.brew.sh/Brew-Bundle-and-Brewfile#versions). There is no `Brewfile.lock.json` to regenerate or commit. Commit changes to the Brewfiles themselves.

For project runtimes that need exact versions, use the already-installed mise with a project-local `mise.toml` containing explicit versions. This does not pin Homebrew formulae or apps.

## Machine-local overrides

| File | Purpose |
|---|---|
| `~/.secrets` | API keys, tokens — sourced by `.zshrc`, never committed |
| `~/.zshrc` | Sources `zsh/.zshrc`; tools such as Herd append their lines here |
| `~/.zshrc.local` | Shell overrides specific to this machine |
| `~/.gitconfig.local` | Git user name and email |
| `~/.dotfiles_profile` | Active profile (`work`, `personal`, or `agent`) — set by `install.sh` |

## Profiles

Profiles live in `profiles/<name>/Brewfile`. The active profile is saved to `~/.dotfiles_profile` by `install.sh` and picked up automatically by `.zshenv` and the `brewup` function.

To add packages, edit the relevant Brewfile and run `brewup`.

### Patched apps (work and personal profiles)

The work and personal profiles install patched apps from the private `patchark/casks` tap. These casks are tap-prefixed (`patchark/casks/<app>`) so they don't clash with upstream Homebrew casks. The agent profile does not use this tap.

Tapping the private repo and downloading the apps both require a GitHub token. `git/.gitconfig` has a credential helper scoped to `https://github.com/patchark` that supplies the token to git, so the tap clones without stored GitHub credentials:

1. Create a **classic PAT** with `repo` scope at https://github.com/settings/tokens/new
2. Add it to `~/.secrets`:
   ```bash
   export HOMEBREW_GITHUB_API_TOKEN=ghp_yourtoken
   ```
3. Open a new terminal (so `~/.secrets` is sourced), then run `brewup`.

Without the token, `brew bundle` will fail at `Tapping patchark/casks` with `could not read Username for 'https://github.com'`.

For a first install, the installer runs `brew bundle` before it creates `~/.secrets` and links `~/.gitconfig`, so the tap only works then if git already has stored GitHub credentials and the token is exported in the shell launching `install.sh`. Otherwise, let setup finish with package failures, fill in `~/.secrets`, then open a new terminal and retry with `brewup`.

## Claude Code

`functions.zsh` includes helpers for Claude Code MCP plugin management:

```bash
claude-plugin <name>   # enable an MCP plugin in .claude/settings.local.json
claude-setup           # enable serena + context7 for the current project
```
