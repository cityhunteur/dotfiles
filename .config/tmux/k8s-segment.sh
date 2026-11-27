#!/bin/sh
# Prints the tmux status segment for the current Kubernetes context, or nothing
# when no context is set. A context whose name contains "prod" uses the accent.
#   $1  rule colour (#{@rule})   $2  muted colour (#{@muted})   $3  accent colour (#{@accent})
cfg=${KUBECONFIG%%:*}
ctx=$(awk '/^current-context:/ { gsub(/["'\'']/, "", $2); print $2; exit }' "${cfg:-$HOME/.kube/config}" 2>/dev/null)
[ -n "$ctx" ] || exit 0
case $ctx in *prod*) c=$3 ;; *) c=$2 ;; esac
printf '#[fg=%s]─── #[fg=%s]⟨ ⎈ #[fg=%s]%s#[fg=%s] ⟩ ' "$1" "$2" "$c" "$ctx" "$2"
