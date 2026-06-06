# PATH guard: drop duplicate entries before they pile up across sessions.
# shellcheck shell=bash

_path_guard="$HOME/.local/bin/path-guard"

if [ -x "$_path_guard" ]; then
  PATH=$("$_path_guard" --path "$PATH" --fix --quiet | sed "s/^export PATH='//; s/'$//")
  export PATH
else
  printf '%s\n' "path-guard not found in ~/.local/bin" >&2
fi

unset _path_guard
