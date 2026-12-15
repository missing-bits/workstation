# Shared by the org tasks. Sourced, not executable.

# Runs `sf <args> --json` and prints only what the jq filter selects, or the error message alone.
# stderr is dropped and stdout never shown raw: either can carry a token or a login URL.
sf_json() {
  local filter=$1 out
  # Blanks URLs and session ids inside a printed string: error texts are not ours to trust.
  local scrub='def scrub: tostring | gsub("(https?|force)://\\S+|00D\\w{12,15}!\\S+"; "<redacted>");'
  shift
  # FORCE_COLOR=0: a forced colour makes the JSON unreadable for jq.
  # exec: sf must be the task's direct child, so that org:login can stop it.
  if out=$(FORCE_COLOR=0 exec sf "$@" --json 2>/dev/null); then
    jq -er "$scrub $filter" <<<"$out" 2>/dev/null && return
  fi
  jq -er "$scrub .message // empty | scrub" <<<"$out" >&2 2>/dev/null ||
    echo "sf failed without a readable error message" >&2
  return 1
}
