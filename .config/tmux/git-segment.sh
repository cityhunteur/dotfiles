#!/bin/sh
# Prints the tmux status segment for the git branch of a directory, with the
# prompt's status markers, or nothing when the directory is not on a branch.
#   $1  directory (#{pane_current_path})
#   $2  rule colour                       (#{@rule})
#   $3  muted colour for marker/brackets  (#{@muted})
#   $4  primary colour for the branch     (#{@primary})
# --no-optional-locks: never contend with an agent running git in the pane.
git --no-optional-locks -C "$1" status --porcelain=v2 --branch 2>/dev/null | awk -v r="$2" -v m="$3" -v p="$4" '
  /^# branch.head / { b = $3 }
  /^# branch.ab /   { a = substr($3, 2); z = substr($4, 2) }
  /^u /             { u = 1 }
  /^[12] /          { if (substr($2, 1, 1) != ".") s = 1; if (substr($2, 2, 1) != ".") w = 1 }
  /^\? /            { n = 1 }
  END {
    if (b == "" || b == "(detached)") exit
    f = (u ? "#[fg=" p ",bold]~#[nobold,fg=" m "]" : "") (s ? "+" : "") (w ? "!" : "") (n ? "?" : "")
    if (a > 0) f = f (f != "" ? " " : "") "⇡" a
    if (z > 0) f = f (f != "" ? " " : "") "⇣" z
    printf "#[fg=%s]─── #[fg=%s]⟨ ⌥ #[fg=%s]%s#[fg=%s]%s ⟩ ", r, m, p, b, m, (f != "" ? " " f : "")
  }'
