# Tool Integrations
# External tool initialization and hooks

# Starship prompt
if command -v starship >/dev/null
    starship init fish | source
end

# Homebrew
if test -f /opt/homebrew/share/fish/vendor_conf.d/homebrew.fish
    source /opt/homebrew/share/fish/vendor_conf.d/homebrew.fish
end

# mise (polyglot runtime manager)
if command -v mise >/dev/null
    # `mise activate` sets PATH once and updates it from the prompt hook, which
    # a non-interactive shell never runs. Apps that copy a login shell's
    # environment, such as agent shells, would then keep the tools of the
    # directory the copy was made in. Shims pick each tool's version from the
    # directory a command runs in.
    if status is-interactive
        mise activate fish | source
    else
        mise activate fish --shims | source
    end
end

# direnv
if command -v direnv >/dev/null
    direnv hook fish | source
end

# zoxide (smart cd)
if command -v zoxide >/dev/null
    zoxide init fish | source
end

# atuin (shell history)
if command -v atuin >/dev/null
    atuin init fish | source
end

# Google Cloud SDK
set -l gcloud_path "$HOME/google-cloud-sdk/path.fish.inc"
if test -f $gcloud_path
    source $gcloud_path
end

# fzf key bindings (if available)
if command -v fzf >/dev/null
    fzf --fish | source 2>/dev/null
end

