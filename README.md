![header](./images/claude-dev-footer-auto.jpg)

# dotfiles

Minimal macOS (Apple Silicon) config. Each top-level folder is linked into `~/.config/<folder>` with [GNU Stow](https://www.gnu.org/software/stow/); nothing is linked into `~` itself.

| Folder | Lands in | What |
|---|---|---|
| `fish/` | `~/.config/fish` | [fish](https://fishshell.com/), no plugins: small prompt, PATH, [fnm](https://github.com/Schniz/fnm), [zoxide](https://github.com/ajeetdsouza/zoxide) (`z`), [eza](https://github.com/eza-community/eza) (`ll`, `lla`), [bat](https://github.com/sharkdp/bat) (`less`) |
| `nvim/` | `~/.config/nvim` | Neovim nightly, one `init.lua`, plugins via the built-in `vim.pack` |
| `git/` | `~/.config/git` | `config` ([delta](https://github.com/dandavison/delta) pager, defaults) and `ignore` (global gitignore) |
| `lazygit/` | `~/.config/lazygit` | [lazygit](https://github.com/jesseduffield/lazygit), diffs through delta |
| `rex/` | `~/.config/rex` | Rex terminal: `cmd+g` opens lazygit in a floating pane |

Repo files that are not config (`README.md`, `images/`, `.github/`, …) are listed in `.stow-local-ignore`.

## Setup on a new machine

Run the steps in order. Steps 5 and 6 need the user: ask them.

1. Homebrew, if `brew` is missing (see [brew.sh](https://brew.sh)):

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

2. Packages:

   ```sh
   brew install stow fish bob zoxide fnm eza bat git-delta lazygit ripgrep go php composer
   ```

3. Toolchains. Neovim comes from bob, not Homebrew; bob installs it under `~/Library/Application Support/bob`, which `fish/config.fish` puts first on PATH. `--no-modify-path` stops rustup from writing its own fish file; `fish/config.fish` already adds `~/.cargo/bin`.

   ```sh
   bob use nightly
   fnm install --lts
   curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
   ```

4. Link the config:

   ```sh
   git clone git@github.com:leson-dev/dotfiles-public.git ~/dotfiles
   cd ~/dotfiles && stow --no-folding -t ~/.config .
   ```

   If stow reports a conflict, a file already exists at the target (on a fresh machine, a default one). Move it aside and run stow again.

5. Git identity. It is not in this repo, which is public. Ask the user for their name and email:

   ```sh
   git config --global user.name "<name>"
   git config --global user.email "<email>"
   ```

6. fish as the login shell (needs `sudo`, so the user runs it):

   ```sh
   echo /opt/homebrew/bin/fish | sudo tee -a /etc/shells
   chsh -s /opt/homebrew/bin/fish
   ```

7. Rex is installed separately (not in Homebrew). Reload its config with `rex config reload`. For icons in `ll`, set a Nerd Font as the terminal font.

## Verify

```sh
cd ~/dotfiles && stow -n -v --no-folding -t ~/.config .   # only "WARNING: in simulation mode": every link is in place
fish -l -c 'command -v nvim node; nvim --version | head -1'     # bob's nvim (v0.13 dev) and fnm's node
fish -i -c 'functions -q z ll; and echo ok'                    # ok: z and ll exist in interactive shells
git config --get core.pager                                   # delta
git config --show-origin --get init.defaultBranch             # main, from ~/.config/git/config
```

## Changing the config

- Add a file or folder, then run `stow --no-folding -t ~/.config .` again. `--no-folding` links each file instead of whole folders, so files that apps write (such as `nvim/nvim-pack-lock.json`) stay out of the repo.
- To remove a file, run `stow -D --no-folding -t ~/.config .` first, delete the file, then stow again; otherwise a broken link is left in `~/.config`.
- A new top-level file or folder that is not config must go in `.stow-local-ignore`, or stow links it into `~/.config`.
- Never commit secrets or personal details. The repo is public and `.github/workflows/gitleaks.yml` scans every push.

## Not in this repo

- `~/.gitconfig`: name, email and GitHub user only.
- `~/.ssh` keys and `~/.ssh/config`.
- The Rex app, its font and other settings made in the app.
- Global packages installed with composer, cargo, go or npm.
