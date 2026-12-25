# fast-term

fast-term is a native macOS terminal that runs many Claude Code and Codex agents, one in each tab, with a sidebar of projects and agents. It is for people who work with several agents at the same time and want to see which one needs them.

![fast-term](docs/screenshot.png)

## Status

Early. fast-term is written in [Blood](https://github.com/anomalyco/blood), a pre-alpha language, so expect bugs and changes. It needs macOS 15 or newer on Apple silicon. There is no download; you build it from source.

## Install

You need:

- The Xcode command line tools: `xcode-select --install`
- Git
- [Claude Code](https://code.claude.com/docs) or [Codex](https://github.com/openai/codex), with `claude` or `codex` on the `PATH` of your login shell

```sh
git clone https://github.com/vidhanm/fast-term.git
cd fast-term
scripts/setup.sh
scripts/package-mac.sh --install
open ~/Applications/fast-term.app
```

`scripts/setup.sh` downloads Blood 0.0.23, checks its SHA-256, and puts it in `.toolchain/` in this folder. It also fetches the locked Blood packages into `~/.cache/blood`. It does not change `~/.blood`, your `PATH` or your shell files.

`scripts/package-mac.sh` builds the app and signs it for local use (an ad-hoc signature). The app is not notarized. If your projects or shell files are in Desktop, Documents or Downloads, macOS asks for access the first time, and the tabs stay empty until you answer. It can ask again after each new build, because an ad-hoc signature changes with the build. Leave out `--install` to keep it in `dist/`.

## Use

1. Click **Add project** in the sidebar and choose a folder.
2. Click **+** next to the project, or press `Cmd+Shift+N`.
3. Name the agent and choose Claude or Codex. In a Git repository, choose if the agent gets its own worktree.
4. Click **Start**. The agent starts in a new tab.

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

### Accounts

You can use more than one Claude account and more than one Codex account.

1. Open **Settings**, then **Accounts**, and click **Add account**.
2. Name the account. The sign-in of `claude` or `codex` runs in a new tab.
3. Choose the account when you start an agent.

To move an agent to another account, point at it in the sidebar and click the person button. The agent restarts and continues the same conversation.

## How it works

- **Status.** fast-term starts `claude --settings ~/.fast-term/hooks.json`, and gives Codex the same hooks on its command line. The hooks in that file write one word, such as `working` or `done`, to a status file for the agent. fast-term does not edit your Claude settings.
- **Accounts.** Each added account has its own folder under `~/.fast-term/accounts`, which the tool gets as `CLAUDE_CONFIG_DIR` or `CODEX_HOME`. The sign-in stays in that folder. Settings, history, skills and plugins are links to `~/.claude` or `~/.codex`, so an account sees the same conversations. The **Default** account is your usual sign-in. This is the approach of [Orca](https://github.com/stablyai/orca).
- **Worktrees.** An agent with its own worktree works in a folder under `~/.fast-term/worktrees`, on the branch `agent/<name>`.
- **Removal.** Removing an agent runs `git worktree remove` without `--force`. Git refuses if the worktree has changed or untracked files. fast-term never deletes the branch.
- **State.** Projects and agents are in `~/.fast-term/board.json`. Set `FAST_TERM_HOME` to use another folder. Terminal settings are in `~/.config/fast-term/config.toml`.

## Measurements

Release build, Apple M5, 25 December 2026. Four Claude Code agents, each in its own worktree, each printed 300 lines; four plain shells were also open. Four samples of 5 seconds, from just after the start until the agents were idle.

| | fast-term itself | The agents |
| --- | --- | --- |
| Memory | 109 to 138 MB (physical footprint) | 3.3 GB (sum of RSS, counts shared memory more than once) |
| CPU, share of one core | 0.8 to 2.2% | 5 to 15% |

This is one short run, not a long-term test.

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
