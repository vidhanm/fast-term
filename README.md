# fast-term

fast-term is a native macOS terminal that runs many Claude Code agents, one in each tab, with a sidebar of projects and agents. It is for people who work with several agents at the same time and want to see which one needs them.

![fast-term](docs/screenshot.png)

## Status

Early. fast-term is written in [Blood](https://github.com/anomalyco/blood), a pre-alpha language, so expect bugs and changes. It needs macOS 15 or newer on Apple silicon. There is no download; you build it from source.

## Install

You need:

- The Xcode command line tools: `xcode-select --install`
- Git
- [Claude Code](https://code.claude.com/docs), with `claude` on the `PATH` of your login shell

```sh
git clone https://github.com/vidhanm/fast-term.git
cd fast-term
scripts/setup.sh
scripts/package-mac.sh --install
open ~/Applications/fast-term.app
```

`scripts/setup.sh` downloads Blood 0.0.23, checks its SHA-256, and puts it in `.toolchain/` in this folder. It does not change `~/.blood`, your `PATH` or your shell files.

`scripts/package-mac.sh` builds the app and signs it for local use (an ad-hoc signature). The app is not notarized. Leave out `--install` to keep it in `dist/`.

## Use

1. Click **Add project** in the sidebar and choose a folder.
2. Click **+** next to the project, or press `Cmd+Shift+N`.
3. Name the agent. In a Git repository, choose if the agent gets its own worktree.
4. Click **Start**. Claude Code starts in a new tab.

| Status | Meaning |
| --- | --- |
| Working | Claude is busy with your request. |
| Needs you | Claude waits for a permission or an answer. |
| Done | Claude finished, and you have not looked at the tab yet. |
| Idle | Claude waits for your next prompt. |
| Failed | The command ended with an error. The tab shows why. |
| Removing | Git is removing the worktree. |
| Stopped | No process runs. Click the agent to resume its conversation. |

| Shortcut | Action |
| --- | --- |
| `Cmd+B` | Show or hide the sidebar |
| `Cmd+Shift+N` | New agent |
| `Cmd+J` | Next agent that needs you |

Agents stop when you quit the app. Their conversations stay, and you can resume them.

## How it works

- **Status.** fast-term starts `claude --settings ~/.fast-term/hooks.json`. The hooks in that file write one word, such as `working` or `done`, to a status file for the agent. fast-term does not edit your Claude settings.
- **Worktrees.** An agent with its own worktree works in a folder under `~/.fast-term/worktrees`, on the branch `agent/<name>`.
- **Removal.** Removing an agent runs `git worktree remove` without `--force`. Git refuses if the worktree has changed or untracked files. fast-term never deletes the branch.
- **State.** Projects and agents are in `~/.fast-term/board.json`. Set `FAST_TERM_HOME` to use another folder. Terminal settings are in `~/.config/fast-term/config.toml`.

## Measurements

<!-- MEASUREMENTS -->

To measure a running copy:

```sh
scripts/measure.py --app fast-term --seconds 20
```

The script reports the app and the processes in its tabs separately. The comment at the top of the script explains the method.

## Development

```sh
scripts/build.sh --dev        # build/fast-term, quick build
scripts/build.sh              # build/fast-term, release build
scripts/blood.sh check        # type check
scripts/blood.sh test         # tests
build/fast-term --help        # command line options
```

Set `BLOOD=/path/to/blood` to use another compiler. `swift scripts/make-icon.swift assets/icon.png` draws the icon again.

## Credits

fast-term is a fork of [bterm](https://github.com/anomalyco/blood/tree/v0.0.23/apps/bterm), the terminal in the Blood repository. The terminal, the window code and the UI library come from Blood.

[MIT](LICENSE). The bterm notice is in [LICENSE-bterm](LICENSE-bterm).
