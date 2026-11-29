# Resolve paths from this file so ~/.zshrc may be a symlink to the dotfiles repo.
_k9s_theme_set() {
    emulate -L zsh
    setopt pipefail

    local skin="$1" label="$2"
    local skin_source="${${(%):-%x}:A:h}/skins/${skin}.yaml"
    local config_file config_dir

    if ! (( $+commands[k9s] && $+commands[yq] )); then
        print -u2 -- "k9s theme switching requires k9s and yq (Mike Farah v4)."
        return 1
    fi

    # Ask k9s, respecting K9S_CONFIG_DIR, XDG_CONFIG_HOME and OS defaults.
    config_file="$(command k9s info | sed -n $'s/\033\\[[0-9;]*m//g; s/^Config:[[:space:]]*//p')" || return
    if [[ -z "$config_file" || ! -f "$skin_source" ]]; then
        print -u2 -- "Cannot locate the k9s config or bundled skin: $skin_source"
        return 1
    fi
    config_dir="${config_file:h}"

    mkdir -p "$config_dir/skins" || return
    if [[ "${skin_source:A}" != "${config_dir:A}/skins/${skin}.yaml" ]]; then
        cp "$skin_source" "$config_dir/skins/${skin}.yaml" || return
    fi

    # YAML assignment creates missing keys; sed only replaced existing ones.
    # Explicit palettes must not be inverted. Reactive mode enables live updates
    # in sessions started after this setting has been enabled.
    local expression=".k9s.ui.skin = \"$skin\" | .k9s.ui.invert = false | .k9s.ui.reactive = true"
    if [[ -f "$config_file" ]]; then
        command yq -i "$expression" "$config_file" || return
    else
        command yq -n "$expression" > "$config_file" || return
    fi

    # An existing environment override takes precedence over the config.
    if [[ -n "${K9S_SKIN:-}" ]]; then
        export K9S_SKIN="$skin"
    fi
    print -r -- "k9s theme set to $label ($skin)"
}

k9s_theme_dark() {
    _k9s_theme_set nord "Nord"
}

k9s_theme_light() {
    _k9s_theme_set github-light "GitHub Light"
}
