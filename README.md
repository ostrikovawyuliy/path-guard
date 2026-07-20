# path-guard

Deduplicate PATH entries, flag directories that no longer exist, and print a clean
export line you can paste back into the current shell.

```sh
git clone https://github.com/ostrikovawyuliy/path-guard.git
cd path-guard
./bin/path-guard.sh --path "$PATH" --fix
```

A run against a messy PATH looks like this:

```
duplicates: /usr/local/bin, /opt/homebrew/bin
missing:    /opt/nope/bin
export PATH='/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin'
```

## How it works

The guard splits the string on `:` and walks it left to right. The first time an
entry appears it is kept; later copies are reported and dropped. Missing entries
are reported but kept, because a directory may appear after a package install.

## Options

| flag | meaning |
| --- | --- |
| `--path VALUE` | PATH-like string to inspect, defaults to `$PATH` |
| `--config FILE` | TOML config, defaults to `config/path-guard.toml` |
| `--format text\|json` | report format, defaults to `text` |
| `--fix` | print `export PATH='...'` for the cleaned value |
| `--quiet` | suppress the text report, exit code still reports problems |
| `-h, --help` | usage and exit codes |

## Configuration

```toml
warn_missing = true
keep_empty = false
```

`keep_empty` preserves a leading or middle empty segment (the current directory)
when the cleaned PATH is rebuilt.

## Output format

```json
{"duplicates":["/usr/local/bin"],"missing":["/opt/nope/bin"],"clean":false,"suggested":"/usr/local/bin:/usr/bin:/bin"}
```

Exit code `0` means the path is clean, `1` means duplicates or missing entries
were found, and `2` means the command line was rejected.

## Shell entry point

`.profile` calls the guard once per login and falls back to a warning when the
script is not installed:

```sh
if [ -x "$HOME/.local/bin/path-guard" ]; then
  PATH=$("$HOME/.local/bin/path-guard" --path "$PATH" --fix --quiet | sed "s/^export PATH='//; s/'$//")
  export PATH
fi
```

## Tests

```sh
bash tests/run-tests.sh
```

## Limits

Symlinks are not resolved, and only absolute entries are checked for existence.
Relative entries are passed through untouched.

## License

MIT, see `LICENSE`.
