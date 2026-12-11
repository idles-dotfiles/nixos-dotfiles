if status is-interactive
    starship init fish | source
    zoxide init fish | source

    alias cd=z
    alias ls='/etc/profiles/per-user/river/bin/eza --icons auto'
    alias cat="/etc/profiles/per-user/river/bin/bat"
    alias grep="/etc/profiles/per-user/river/bin/rg"
    alias idea="v ~/.idea/idea.md"

    export PATH="$HOME/.npm-global/bin:$PATH"

    alias kubectx='kubectl config use-context'
    # Build as the user with rom drawing the graph; sudo only for activation.
    # `sudo -v` asks for the password up front so the prompt never lands
    # in the middle of rom's live output.
    function nrs --description 'nixos-rebuild switch, monitored by rom'
        sudo -v; or return 1
        nixos-rebuild switch --sudo --flake /home/river/nixos-dotfiles#pc \
            --log-format internal-json $argv &| rom
        set -l st $pipestatus
        test $st[1] -eq 0 -a $st[2] -eq 0
    end
    alias update='nix flake update --flake /home/river/nixos-dotfiles'
    alias upgrade='update; and nrs'
    alias clean='sudo nix-collect-garbage -d'
    alias config="nvim /home/river/nixos-dotfiles/hosts/pc/configuration.nix"

    alias v=nvim
    alias y=yazi
    alias k=kubectl
    alias j=jj
    alias aria=aria2c
end

function fish_greeting

end

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

alias cea="bunx create-expo-app --no-install"

export PATH="$HOME/.local/bin:$PATH"

set -gx GPG_TTY (tty)
gpg-connect-agent updatestartuptty /bye >/dev/null

# OpenClaw Completion
test -f "/home/river/.openclaw/completions/openclaw.fish"; and source "/home/river/.openclaw/completions/openclaw.fish"

set -gx CLAUDE_CODE_MAX_OUTPUT_TOKENS 64000

set -gx EDITOR nvim

set -gx TERM xterm-256color
