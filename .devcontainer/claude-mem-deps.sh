#!/usr/bin/env bash
# Installs claude-mem's dependencies in each cached plugin version that has none.
# Always exits 0: a failed install must not fail the container start.
for dir in "$HOME"/.claude/plugins/cache/thedotmack/claude-mem/*/; do
  [[ -f ${dir}package.json && ! -e ${dir}node_modules ]] || continue
  if ! (cd "$dir" && bun install --frozen-lockfile); then
    # A partial node_modules would make every later start skip this version.
    rm -rf "${dir}node_modules"
    echo "claude-mem-deps: install failed in $dir" >&2
  fi
done
exit 0
