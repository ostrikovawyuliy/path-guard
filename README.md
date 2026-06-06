# path-guard

Deduplicate PATH entries and warn about missing directories before they slow
down a shell session.

## Usage

```sh
./bin/path-guard.sh --path "$PATH"
```

## Layout

- `bin/path-guard.sh` - command line entry point
- `lib/path_guard.sh` - splitting, dedupe, and reporting helpers
- `config/path-guard.toml` - defaults for missing and empty entries
- `tests/run-tests.sh` - shell test harness

## License

MIT, see `LICENSE`.
