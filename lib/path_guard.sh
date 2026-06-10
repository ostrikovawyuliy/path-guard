# shellcheck shell=bash
# Shared helpers for the PATH guard CLI and its tests.

pg_split_path() {
  local raw=$1
  local -a parts=()
  IFS=':' read -r -a parts <<<"$raw"
  if [ "${#parts[@]}" -eq 0 ]; then
    return 0
  fi
  printf '%s\n' "${parts[@]}"
}

pg_dedupe() {
  local raw=$1
  local keep_empty=${2:-false}
  local -A seen=()
  local -a out=()
  local entry item joined=
  local first=1
  while IFS= read -r entry; do
    if [ -z "$entry" ] && [ "$keep_empty" != true ]; then
      continue
    fi
    if [ -n "${seen[$entry]:-}" ]; then
      continue
    fi
    seen[$entry]=1
    out+=("$entry")
  done < <(pg_split_path "$raw")
  for item in "${out[@]+"${out[@]}"}"; do
    if [ "$first" -eq 1 ]; then
      joined=$item
      first=0
    else
      joined="$joined:$item"
    fi
  done
  printf '%s' "$joined"
}

pg_duplicates() {
  local raw=$1
  local -A seen=()
  local -A reported=()
  local entry
  while IFS= read -r entry; do
    if [ -z "$entry" ]; then
      continue
    fi
    if [ -n "${seen[$entry]:-}" ]; then
      if [ -z "${reported[$entry]:-}" ]; then
        reported[$entry]=1
        printf '%s\n' "$entry"
      fi
      continue
    fi
    seen[$entry]=1
  done < <(pg_split_path "$raw")
}

pg_missing() {
  local raw=$1
  local -A seen=()
  local entry
  while IFS= read -r entry; do
    if [ -z "$entry" ]; then
      continue
    fi
    if [ -n "${seen[$entry]:-}" ]; then
      continue
    fi
    seen[$entry]=1
    if [ ! -d "$entry" ]; then
      printf '%s\n' "$entry"
    fi
  done < <(pg_split_path "$raw")
}

pg_count() {
  local raw=$1
  local entry count=0
  while IFS= read -r entry; do
    if [ -n "$entry" ]; then
      count=$((count + 1))
    fi
  done < <(pg_split_path "$raw")
  printf '%s' "$count"
}

pg_join() {
  local sep=$1
  shift
  local item out= first=1
  for item in "$@"; do
    if [ "$first" -eq 1 ]; then
      out=$item
      first=0
    else
      out="$out$sep$item"
    fi
  done
  printf '%s' "$out"
}

pg_escape() {
  local value=$1
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  printf '%s' "$value"
}

pg_json_items() {
  local item out= first=1
  for item in "$@"; do
    if [ "$first" -eq 1 ]; then
      first=0
    else
      out+=','
    fi
    out+="\"$(pg_escape "$item")\""
  done
  printf '%s' "$out"
}

pg_config_get() {
  local file=$1
  local key=$2
  local fallback=$3
  local line value=
  if [ ! -f "$file" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  while IFS= read -r line; do
    line=${line%%#*}
    line=$(printf '%s' "$line" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    case $line in
      "$key"*=*)
        value=${line#*=}
        value=$(printf '%s' "$value" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^"//; s/"$//')
        ;;
    esac
  done < "$file"
  printf '%s' "${value:-$fallback}"
}
