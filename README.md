<img src="assets/icon.svg" width="64" height="64" alt="">

# lazyjust

A terminal UI for the [`just`](https://github.com/casey/just) command runner, written in
[Blood](https://github.com/anomalyco/blood). It is a port of the Rust
[lazyjust](https://github.com/nickhartjes/lazyjust) 0.2.7.

It lists the recipes of every justfile under a folder, shows what each one does, and runs them in
real shells beside the list, with scrollback, exit codes and a log per run.

## Build

You need [mise](https://mise.jdx.dev) (or Blood 0.0.25 and `just` installed some other way), plus
clang, lld and the C library headers.

```sh
mise install
just build      # dist/lazyjust
just install    # copies it to ~/.local/bin
```

The first build downloads Blood's packages, about 200 MB, so it takes a while.

Blood is pre-alpha and changes quickly: use the version pinned in `mise.toml`.

### With Nix

The flake builds lazyjust from source, runs the tests, and puts `just` within its reach if you have
none of your own:

```sh
nix run git+ssh://git@github.com/nickhartjes/lazyjust-blood
nix profile install git+ssh://git@github.com/nickhartjes/lazyjust-blood
```

`overlays.default` adds it to nixpkgs as `lazyjust`. The Rust version installs a command of the same
name, so keep only one of the two in a profile.

Blood only finds C headers in the usual system folders or next to the compiler, so on NixOS use the
flake's shell, which has a clang arranged that way:

```sh
nix develop
just build
```

Without Nix or the headers, `just container build` does the same in Docker.

When changing versions: Blood's is in both `mise.toml` and `nix/blood.nix`, and a new `package.lock`
needs a new hash in `nix/package.nix`. blood-bdd's is in both `package.blood` and
`tools/features/package.blood`.

Linux is the only platform this has been run on. There is code for macOS paths, but it is untested.
Windows is not supported.

## Use

```sh
lazyjust                             # scan the current folder
lazyjust PATH                        # scan another one
lazyjust --justfile FILE             # open FILE first
lazyjust --list-mode active|all      # one justfile at a time, or all of them
lazyjust --log-level off             # no application log; `warn` is the default
lazyjust config init                 # write a commented config file
lazyjust config path                 # say where it is
```

`just` has to be on `PATH`. The scan honours `.gitignore` and skips `node_modules`, `target`, `dist`
and `.git`. It finds `justfile`, `Justfile`, `.justfile` and `*.just`.

## Keybindings

### List focus

| Key | Action |
|---|---|
| `j` / `k`, `↓` / `↑` | Move cursor |
| `h` / `l`, `←` / `→` | Cycle previous runs for the focused recipe |
| `Enter` | Run selected recipe, or jump to its running session |
| `Shift+Enter` / `r` | Always spawn a new session (never reuse) |
| `/` | Fuzzy-filter recipes |
| `Esc` | Clear filter |
| `d` | Open justfile-switcher dropdown |
| `Tab` | Toggle focus between list and session pane |
| `K` | Kill focused session (confirms) |
| `x` | Close focused session (confirms) |
| `L` | Copy focused session's log path |
| `Ctrl+o` / `Ctrl+i` | Jump to next / previous session with unread output |
| `>` / `<` / `=` | Grow / shrink / reset the left pane width |
| `t` | Open theme picker |
| `e` | Open startup-errors modal |
| `F1` / `?` | Help |
| `q` | Quit (confirms if sessions are running) |

### Session focus

| Key | Action |
|---|---|
| `F12` / `Ctrl+g` | Return focus to the recipe list |
| `PgUp` / `PgDn` | Scroll session output |
| `Home` / `End` | Jump to top / bottom of scrollback |
| any other key | Forwarded to the running shell |

`L` copies through the terminal (OSC 52), which also works over SSH. Inside tmux that needs
`set -g set-clipboard on` or `set -g allow-passthrough on`. The status bar shows the path either way.

Sessions run in `$SHELL`: bash, zsh, fish, or another POSIX shell such as dash. In the first three,
the up arrow brings back the plain `just` command (fish needs version 4 for that). In zsh, `setopt hist_ignore_space` also keeps the
longer line that lazyjust types out of the history.

## Configuration

The file is `$XDG_CONFIG_HOME/lazyjust/config.toml`, or `~/.config/lazyjust/config.toml`. Setting
`LAZYJUST_CONFIG_DIR` puts it in another folder.

```toml
[ui]
theme = "tokyo-night"
icon_style = "round"         # round, ascii or none
split_ratio = 0.30           # the recipe list's share of the width
list_mode = "active"         # active or all

[paths]
# state_dir = "/absolute/path"
# sessions_log_dir = "/absolute/path"

[logging]
session_log_size_cap_mb = 10
session_log_retention_days = 7

[engine]
render_throttle_ms = 16
tick_interval_ms = 250
```

### Recipe list mode

By default `lazyjust` shows recipes from one justfile at a time and exposes
the others through the `d` dropdown. Set `list_mode = "all"` (or pass
`--list-mode all`) to merge recipes from every discovered justfile into one
list, grouped by justfile path. The `d` dropdown is disabled in this mode.

## Themes

Built-in:

`tokyo-night` (default) · `nord` · `dracula` · `catppuccin-mocha` · `catppuccin-macchiato` · `catppuccin-frappe` · `catppuccin-latte` · `gruvbox-dark` · `one-dark` · `solarized-dark` · `mono-amber`

Custom themes go in `themes/<name>.toml` next to the config file. A user theme with the same name as a built-in takes precedence.

Press `t` inside lazyjust to open the interactive picker; Enter saves to config, Esc reverts.

## Work on it

```sh
just            # check, lint, test, build
just test       # the tests alone
just features   # after changing features/ or its steps: writes their tests
just embed      # after changing anything in assets/
```

CI runs the same recipes on every pull request and on `main`, builds the Nix package, and keeps the Linux binary for two weeks.

`features/` describes behaviour in Gherkin.
[blood-bdd](https://github.com/donvargax/blood-bdd) turns each scenario into a test that runs the
built program in an empty home folder. The sentences are defined in
`src/features/steps_tests.blood`; `scenarios_tests.blood` beside it is generated, and CI fails when
it is out of date.

| Folder | What is in it |
|---|---|
| `src/app` | The state and every change to it; no input or output |
| `src/ui` | Draws the state; `snapshot_tests.blood` compares whole screens with the Rust version's |
| `src/input` | Keys to actions, and keys to the bytes a shell expects |
| `src/session` | Shells on ptys, their screens and logs |
| `src/discovery` | Finds justfiles and reads them through `just --dump` |
| `src/config`, `src/theme`, `src/cli` | Settings, themes, command line |
| `src/tui` | The event loop that ties them together |

## License

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you prefer.
