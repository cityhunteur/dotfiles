# zw: fuzzy-find a git worktree and open it in Zed.
#
#   zw [query]    Enter opens the selection; a query with one match opens at once.
#
# Roots are scanned three levels deep for linked worktrees (a `.git` file, not
# a directory). Default roots: $GOPATH/github.com/*/worktrees. Set
# ZW_ROOTS=(dir ...) anywhere in your shell config to override.
# Look: Meister / Continuum — Signal 3.0.0. Rails, brackets and inks match the
# Starship prompt and the tmux status line. Needs ~/.config/zsh/signal.zsh.

# Prints "epoch<TAB>repo<TAB>relative path<TAB>absolute path", newest first.
# The epoch is the worktree's last git activity (its reflog), not file edits.
_zw_list() {
	emulate -L zsh
	zmodload -F zsh/stat b:zstat
	local root gitfile dir gitdir
	local -a mtime roots=($ZW_ROOTS)
	# Resolved per call: ~/.zshrc exports GOPATH after it sources this file.
	(( $#roots )) || roots=(${GOPATH:-$HOME}/github.com/*/worktrees(N/))
	for root in $roots; do
		for gitfile in $root/{*,*/*,*/*/*}/.git(N.); do
			dir=${gitfile:h}
			# Skip submodules and anything else nested inside a worktree.
			[[ -e ${dir:h}/.git || -e ${dir:h:h}/.git ]] && continue
			gitdir=${"$(<$gitfile)"#gitdir: }  # quoted: unquoted splits on the space
			zstat -A mtime +mtime -- $gitdir/logs/HEAD 2>/dev/null ||
				zstat -A mtime +mtime -- $gitfile
			print -r -- "$mtime[1]"$'\t'"${${gitdir%%/.git/*}:t}"$'\t'"${dir#$root/}"$'\t'"$dir"
		done
	done | sort -rn
}

zw() {
	emulate -L zsh
	zmodload -F zsh/datetime p:EPOCHSECONDS

	# Inks and the base fzf look come from ~/.config/zsh/signal.zsh.
	_signal_fzf
	local rule=$SIGNAL[rule] muted=$SIGNAL[muted] primary=$SIGNAL[primary] accent=$SIGNAL[accent] selected=$SIGNAL[selected]
	# "#rrggbb" -> 24-bit SGR foreground, for the header rail.
	local ink() { print -rn -- $'\e[38;2;'$(( 16#${1[2,3]} ))';'$(( 16#${1[4,5]} ))';'$(( 16#${1[6,7]} ))'m' }

	local -a found=("${(@f)$(_zw_list)}")
	if [[ -z $found[1] ]]; then
		print -u2 -- "zw: no worktrees found; set ZW_ROOTS=(dir ...)"
		return 1
	fi

	# Rows: "age  group/name  repo<TAB>absolute path"; fzf shows and searches field 1.
	local line age
	local -a part rows
	for line in $found; do
		part=("${(@ps:\t:)line}")
		age=$(( EPOCHSECONDS - part[1] ))
		if (( age < 3600 )); then age="$(( age / 60 ))m"
		elif (( age < 172800 )); then age="$(( age / 3600 ))h"
		else age="$(( age / 86400 ))d"
		fi
		rows+=("${(l:4:)age}  $part[3]  ⟨$part[2]⟩"$'\t'"$part[4]")
	done

	local header="$(ink $rule)┌ $(ink $muted)⟪ "$'\e[1m'"$(ink $primary)worktrees"$'\e[22m'"$(ink $muted) ⟫"$'\e[0m'
	# Branch, last commit and uncommitted changes of the highlighted worktree.
	local preview='git -C {2} log -1 --color=always --format="%C('${muted}')⌥ %C(bold '${selected}')$(git -C {2} rev-parse --abbrev-ref HEAD)%C(reset)%n%C('${muted}')⟨ %cr ⟩ %s%C(reset)%n" && git -C {2} -c color.status=never status --short | head -50'

	local choice
	choice=$(print -rl -- $rows | fzf \
		--query="$*" --select-1 \
		--delimiter=$'\t' --with-nth=1 \
		--layout=reverse --height=60% --border=none --no-scrollbar --no-hscroll \
		--header="$header" --header-first \
		--prompt="  $(ink $rule)└ $(ink $accent)"$'\e[1m'"❯ " \
		--info-command='echo "⟨ $FZF_MATCH_COUNT/$FZF_TOTAL_COUNT ⟩"' \
		--preview="$preview" --preview-window='right,40%,border-left,wrap,noinfo') || return 0

	zed "${choice#*$'\t'}"
}
