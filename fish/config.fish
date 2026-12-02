set -g fish_greeting
set -gx EDITOR nvim
# Same as the default, but set so XDG-aware tools (composer) use ~/.config
set -gx XDG_CONFIG_HOME ~/.config

# Earlier entries win: bob's nightly nvim before Homebrew's
fish_add_path -gPm ~/Library/Application\ Support/bob/nvim-bin ~/.local/bin ~/.cargo/bin ~/go/bin \
    ~/.config/composer/vendor/bin /opt/homebrew/bin /opt/homebrew/sbin

# After fish_add_path, so fnm's node stays first
fnm env --use-on-cd --shell fish | source

if status is-interactive
    alias ll 'eza -l -g --icons=auto'
    alias lla 'll -a'
    alias less bat
    zoxide init fish | source

    # Blank line between a command's output and the next prompt
    function _prompt_newline --on-event fish_postexec
        echo
    end
end
