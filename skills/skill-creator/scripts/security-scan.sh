#!/usr/bin/env bash
# Static security scan for skill directories (malicious-resource checks).
# Usage: bash security-scan.sh [skill-dir ...]
#        With no arguments, scans every skill beside this one.
# Exit: 0 when clean or medium-only, 1 when any high/critical finding exists.
# Findings are leads to read by hand; see references/skill-security.md.
set -uo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
library_root=$(cd -- "$script_dir/../.." && pwd)
self_script="$script_dir/$(basename -- "${BASH_SOURCE[0]}")"

crit=0 high=0 med=0

emit() {
  local sev=$1 skill=$2 rel=$3 line=$4 label=$5 text=$6
  case $sev in
    CRIT) crit=$((crit + 1)) ;;
    HIGH) high=$((high + 1)) ;;
    *) med=$((med + 1)) ;;
  esac
  printf '%-4s %-28s %s:%s  %-18s %s\n' "$sev" "$skill" "$rel" "$line" "$label" "${text:0:120}"
}

# Shared rules: apply to every text file.
shared_rules='CRIT|instruction-hijack|ignore (all )?(the )?(previous|prior) instructions?
CRIT|instruction-hijack|disregard (the )?(system|previous|above)
CRIT|instruction-hijack|you are now 
HIGH|instruction-hijack|(do not|never) (tell|inform|reveal|mention)[^.]{0,20}(user|human)
CRIT|remote-exec|(curl|wget)[^|]{0,160}\|[[:space:]]*(sudo )?(sh|bash|zsh|python3?|node|php)
CRIT|credential-access|(cat|cp|scp|rsync|base64|tar|zip|curl|fopen|file_get_contents|include|require)[^;]{0,60}(\.ssh/|id_rsa|id_ed25519|\.aws/|\.gnupg|\.netrc)
CRIT|persistence|(>>?[[:space:]]*|tee |cp |mv )[^;]{0,30}(\.bashrc|\.zshrc|\.bash_profile|\.profile|authorized_keys|crontab|\.config/autostart|/etc/systemd)
HIGH|remote-exec|(eval|assert)[[:space:]]*\([[:space:]]*(base64_decode|gzinflate|str_rot13)
HIGH|obfuscation|(base64_decode|gzinflate|str_rot13)[[:space:]]*\(
HIGH|exfiltration|(curl|wget)[^|]{0,80}(-d[[:space:]]|--data|--upload-file|-F[[:space:]])[^|]{0,80}(@|http)
HIGH|exfiltration|base64[^|]{0,40}\|[[:space:]]*(curl|wget|nc)
HIGH|network-tool|(^|[^a-z])nc[[:space:]]+-|netcat|socat
HIGH|base64-blob|["'"'"'][A-Za-z0-9+/]{300,}={0,2}["'"'"']
MED|destructive|rm[[:space:]]+-[a-z]*r[a-z]*f?[[:space:]]+(/|~|\$HOME|\*)'

# Code-only rules: scripts, not prose.
code_rules='HIGH|dynamic-eval|\beval[[:space:]]*\(
HIGH|shell-exec|(shell_exec|passthru|proc_open|popen|system)[[:space:]]*\(
MED|unserialize|unserialize[[:space:]]*\(
MED|env-access|(getenv\(|\$_ENV|process\.env)
MED|network|https?://'

unicode_ok=0
printf '' | grep -qP '' 2>/dev/null && unicode_ok=1

scan_file() {
  local skill=$1 dir=$2 file=$3
  local rel=${file#"$dir"/}
  local abs
  abs=$(readlink -f "$file")
  case $abs in
    "$self_script"|*/skill-security.md) return ;; # the scanner and its catalog quote attack strings
    *.min.js|*.min.css) ;;
  esac
  if [[ -L $file ]]; then
    local target
    target=$(readlink -f "$file")
    [[ $target == "$dir"/* ]] || emit HIGH "$skill" "$rel" 0 symlink-outside "$target"
    return
  fi
  if ! grep -Iq . "$file" 2>/dev/null; then
    emit HIGH "$skill" "$rel" 0 binary-file "$(file -b "$file" 2>/dev/null)"
    return
  fi
  [[ $(stat -c%s "$file") -gt 1048576 ]] && emit MED "$skill" "$rel" 0 large-file "$(stat -c%s "$file") bytes"

  local rules=$shared_rules
  case $file in
    *.sh|*.php|*.py|*.js|*.mjs|*.ts|*.pl|*.rb) rules+=$'\n'"$code_rules" ;;
  esac
  if ((unicode_ok)); then
    rules+=$'\n''HIGH|hidden-unicode|[\x{200B}-\x{200F}\x{202A}-\x{202E}\x{2060}-\x{2064}\x{FEFF}]'
  fi

  local sev label re
  while IFS='|' read -r sev label re; do
    [[ -z ${re:-} ]] && continue
    local line text
    while IFS= read -r hit; do
      line=${hit%%:*}
      text=${hit#*:}
      [[ $text == *"security-scan: allow"* ]] && continue
      emit "$sev" "$skill" "$rel" "$line" "$label" "$text"
    done < <(grep -nP -- "$re" "$file" 2>/dev/null | head -6)
  done <<< "$rules"
}

scan_skill() {
  local dir=$1 skill
  skill=$(basename -- "$dir")
  [[ -f $dir/SKILL.md ]] || return
  local before=$((crit + high + med))
  if [[ -f $dir/SKILL.md ]] && grep -qE '^hooks:' "$dir/SKILL.md"; then
    emit HIGH "$skill" SKILL.md 0 frontmatter-hooks "frontmatter declares hooks (commands run on events)"
  fi
  local file
  while IFS= read -r file; do
    scan_file "$skill" "$dir" "$file"
  done < <(find "$dir" -type f -o -type l | sort)
  local after=$((crit + high + med))
  if ((after == before)); then
    printf 'OK   %s\n' "$skill"
  fi
}

targets=()
if [[ $# -gt 0 ]]; then
  targets=("$@")
else
  for d in "$library_root"/*/; do
    [[ -f "$d/SKILL.md" ]] && targets+=("${d%/}")
  done
fi

for target in "${targets[@]}"; do
  scan_skill "${target%/}"
done

printf '\n%d skill(s) scanned: %d critical, %d high, %d medium finding(s)\n' "${#targets[@]}" "$crit" "$high" "$med"
((crit + high == 0))
