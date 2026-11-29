# Starship reads the macOS appearance from its managed configuration.
autoload -Uz add-zsh-hook
# Retire the previous edition's selector when reloading an existing shell.
add-zsh-hook -d precmd _glacier_precmd 2>/dev/null || true
unset STARSHIP_CONFIG

# fzf wears the same inks as the prompt and the tmux status line. The appearance
# helper rewrites the palette line in starship.toml, so reading it before each
# prompt keeps fzf in step without forking `defaults`. SIGNAL holds the tokens
# for anything else that wants them (zw).
typeset -gA SIGNAL
_signal_fzf() {
	emulate -L zsh
	local mode=light
	[[ -r ~/.config/starship.toml && "$(<~/.config/starship.toml)" == *'palette = "signal_dark"'* ]] && mode=dark
	[[ $mode == $SIGNAL[mode] ]] && return
	if [[ $mode == dark ]]; then
		SIGNAL=(mode dark rule '#8a8a8a' muted '#a0a0a0' primary '#f2f2f2' accent '#88d8de' selected '#f2f2f2')
	else
		# Light Signal is monochrome: matches use the selected ink, not an accent.
		SIGNAL=(mode light rule '#a6afbc' muted '#646464' primary '#646464' accent '#171717' selected '#171717')
	fi
	export FZF_DEFAULT_OPTS="--prompt='❯ ' --pointer='▸' --marker='+' --gutter=' ' --info=inline-right --no-separator \
--color=fg:${SIGNAL[muted]},bg:-1,fg+:${SIGNAL[selected]}:bold,bg+:-1,gutter:-1 \
--color=hl:${SIGNAL[accent]},hl+:${SIGNAL[accent]}:underline,query:${SIGNAL[selected]} \
--color=prompt:${SIGNAL[accent]}:bold,pointer:${SIGNAL[accent]},marker:${SIGNAL[accent]} \
--color=info:${SIGNAL[muted]},header:${SIGNAL[muted]},label:${SIGNAL[muted]},preview-fg:${SIGNAL[muted]} \
--color=border:${SIGNAL[rule]},separator:${SIGNAL[rule]},scrollbar:${SIGNAL[rule]},spinner:${SIGNAL[rule]}"
}
add-zsh-hook precmd _signal_fzf
_signal_fzf
