# shellcheck shell=bash
# wire_global TARGET LABEL — point one agent tool's global rules file at Dori's router.
# Sourced by setup.sh (and test/setup-wiring.sh); needs ROUTER_AGENTS_MD set.
# Safe to rerun: it never replaces a link or file it didn't create, and never adds a
# second block. A target may already hold the router under the older capture-router
# markers, or be a symlink to a shared rules file someone else maintains.
wire_global() {
  local target="$1" label="$2"
  mkdir -p "$(dirname "$target")"
  if [ -L "$target" ]; then
    local dest
    dest="$(readlink "$target")"
    if [ "$dest" = "$ROUTER_AGENTS_MD" ]; then
      echo "✓ $label: already wired ($target)"
    else
      echo "! $label: $target links to $dest — left alone."
      echo "  To add Dori, paste $ROUTER_AGENTS_MD into that file between"
      echo "  <!-- dori:start --> and <!-- dori:end --> markers."
    fi
  elif [ ! -e "$target" ]; then
    ln -s "$ROUTER_AGENTS_MD" "$target"
    echo "✓ $label: linked $target -> $ROUTER_AGENTS_MD"
  elif grep -qF -e "dori:start" -e "capture-router:start" -e "$ROUTER_AGENTS_MD" "$target" 2>/dev/null; then
    echo "✓ $label: already wired ($target)"
  else
    { printf '\n<!-- dori:start -->\n'; cat "$ROUTER_AGENTS_MD"; printf '<!-- dori:end -->\n'; } >> "$target"
    echo "✓ $label: appended pointer to existing $target"
  fi
}
