#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
# shellcheck source=../lib/path_guard.sh
. "$repo_root/lib/path_guard.sh"

target_path=${PATH:-}
config_file="$repo_root/config/path-guard.toml"
format=text
fix=0
quiet=0

usage() {
  cat <<'EOF'
usage: path-guard.sh [options]

  --path VALUE     PATH-like string to inspect (default: $PATH)
  --config FILE    TOML config file (default: config/path-guard.toml)
  --format FORMAT  output format: text or json (default: text)
  --fix            print an export line for the cleaned PATH
  --quiet          suppress the text report
  -h, --help       show this help

exit codes: 0 clean, 1 problems found, 2 usage error
EOF
}

while [ "$#" -gt 0 ]; do
  case $1 in
    --path)
      if [ "$#" -lt 2 ]; then
        printf 'missing value for --path\n' >&2
        exit 2
      fi
      target_path=$2
      shift 2
      ;;
    --path=*)
      target_path=${1#*=}
      shift
      ;;
    --config)
      if [ "$#" -lt 2 ]; then
        printf 'missing value for --config\n' >&2
        exit 2
      fi
      config_file=$2
      shift 2
      ;;
    --config=*)
      config_file=${1#*=}
      shift
      ;;
    --format)
      if [ "$#" -lt 2 ]; then
        printf 'missing value for --format\n' >&2
        exit 2
      fi
      format=$2
      shift 2
      ;;
    --format=*)
      format=${1#*=}
      shift
      ;;
    --fix)
      fix=1
      shift
      ;;
    --quiet)
      quiet=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

case $format in
  text | json) ;;
  *)
    printf 'unsupported format: %s\n' "$format" >&2
    exit 2
    ;;
esac

warn_missing=$(pg_config_get "$config_file" warn_missing true)
keep_empty=$(pg_config_get "$config_file" keep_empty false)

cleaned=$(pg_dedupe "$target_path" "$keep_empty")
dup_list=()
miss_list=()
mapfile -t dup_list < <(pg_duplicates "$target_path")
if [ "$warn_missing" = true ]; then
  mapfile -t miss_list < <(pg_missing "$target_path")
fi

problems=0
if [ "${#dup_list[@]}" -gt 0 ] || [ "${#miss_list[@]}" -gt 0 ]; then
  problems=1
fi

if [ "$format" = json ]; then
  printf '{"duplicates":[%s],"missing":[%s],"clean":%s,"suggested":"%s"}\n' \
    "$(pg_json_items ${dup_list[@]+"${dup_list[@]}"})" \
    "$(pg_json_items ${miss_list[@]+"${miss_list[@]}"})" \
    "$([ "$problems" -eq 0 ] && printf true || printf false)" \
    "$(pg_escape "$cleaned")"
else
  if [ "$quiet" -eq 0 ]; then
    if [ "${#dup_list[@]}" -gt 0 ]; then
      printf 'duplicates: %s\n' "$(pg_join ', ' ${dup_list[@]+"${dup_list[@]}"})"
    fi
    if [ "${#miss_list[@]}" -gt 0 ]; then
      printf 'missing:    %s\n' "$(pg_join ', ' ${miss_list[@]+"${miss_list[@]}"})"
    fi
    if [ "$problems" -eq 0 ]; then
      printf 'path is clean (%s entries)\n' "$(pg_count "$cleaned")"
    fi
  fi
fi

if [ "$fix" -eq 1 ]; then
  printf "export PATH='%s'\n" "$cleaned"
fi

exit "$problems"
