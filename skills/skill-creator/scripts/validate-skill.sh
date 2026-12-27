#!/usr/bin/env bash
# Validate skills: frontmatter, name/directory agreement, referenced files.
# Usage: bash validate-skill.sh [skill-dir ...]
#        With no arguments, validates every skill beside this one.
set -uo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
library_root=$(cd -- "$script_dir/../.." && pwd)
errors=0
warnings=0

fail() { printf 'ERROR %s: %s\n' "$skill" "$1"; errors=$((errors + 1)); }
warn() { printf 'WARN  %s: %s\n' "$skill" "$1"; warnings=$((warnings + 1)); }

validate() {
  local dir=$1 skill
  skill=$(basename -- "$dir")
  local file="$dir/SKILL.md"

  if [[ ! -f $file ]]; then
    fail "SKILL.md is missing"
    return
  fi
  if [[ $(head -n 1 "$file") != '---' ]]; then
    fail "SKILL.md does not start with a frontmatter block"
    return
  fi

  local frontmatter
  frontmatter=$(awk 'NR == 1 { next } /^---[[:space:]]*$/ { exit } { print }' "$file")

  local name
  name=$(printf '%s\n' "$frontmatter" | sed -n 's/^name:[[:space:]]*//p' | head -n 1)
  if [[ -z $name ]]; then
    fail "frontmatter has no name"
  elif [[ $name != "$skill" ]]; then
    fail "frontmatter name '$name' does not match directory '$skill'"
  fi

  if ! printf '%s\n' "$frontmatter" | grep -q '^description:'; then
    fail "frontmatter has no description"
  fi

  # Every references/ scripts/ assets/ path named in the body must exist.
  # A path whose top-level directory is not part of this skill is likely a
  # cross-skill or project-root pointer: surface it, do not fail on it.
  local path base
  while IFS= read -r path; do
    base=${path%%/*}
    if [[ -e "$dir/$path" ]]; then
      continue
    elif [[ -d "$dir/$base" ]]; then
      fail "referenced path does not exist: $path"
    else
      warn "path not owned by this skill (cross-skill or project root?): $path"
    fi
  done < <(grep -oE '(references|scripts|assets)/[A-Za-z0-9._/-]*[A-Za-z0-9]' "$file" | sort -u)

  # Placeholders that should never ship.
  local line
  while IFS= read -r line; do
    warn "possible placeholder: $line"
  done < <(grep -nE 'TODO|FIXME|\[Insert|example\.com|<your-' "$file")

  # Toolchain leakage: skills run in-house, so a global install, a package
  # bootstrap or an MCP server setup is suspect. Warn, never fail: a skill may
  # legitimately quote a command in order to forbid it.
  local scan
  for scan in "$file" "$dir"/references/*.md; do
    [[ -f $scan ]] || continue
    while IFS= read -r line; do
      warn "external tool/install pattern in ${scan#"$dir"/}: $line"
    done < <(grep -nE '(^|[^A-Za-z0-9_-])(npx|uvx|pip3? install|npm (install|i) -g|yarn global|pnpm add -g|brew install|apt(-get)? install|mcp server|mcpServers)' "$scan")
    while IFS= read -r line; do
      warn "download/execute pattern in ${scan#"$dir"/}: $line"
    done < <(grep -nE 'git clone|(^|[^A-Za-z0-9_-])wget |curl[^|]*\| *(sh|bash)|curl[^|]*-[oO] [^/]|chmod \+x' "$scan")
  done
}

if [[ $# -gt 0 ]]; then
  targets=("$@")
else
  targets=()
  for d in "$library_root"/*/; do
    [[ -f "$d/SKILL.md" ]] && targets+=("$d")
  done
fi

if [[ ${#targets[@]} -eq 0 ]]; then
  printf 'No skills found under %s\n' "$library_root" >&2
  exit 2
fi

for target in "${targets[@]}"; do
  validate "${target%/}"
done

printf '\n%d skill(s) checked: %d error(s), %d warning(s)\n' "${#targets[@]}" "$errors" "$warnings"
[[ $errors -eq 0 ]]
