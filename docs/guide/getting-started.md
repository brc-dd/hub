---
title: Getting started
description: Install hub, log in to GitHub through gh, and alias git to hub.
---

# Getting started

hub is a small bash program for macOS and Linux. On this page you install it,
log in to GitHub through gh, and alias `git` to it.

hub needs bash 5, git 2.30 and [gh](https://cli.github.com), the GitHub CLI,
2.55, or newer versions. macOS comes with bash 3.2. With Homebrew, hub's
formula installs bash and gh for you. From a clone, see the note about bash
below.

## Install hub

### With Homebrew

If Homebrew's `hub` formula is installed, which is the original hub, uninstall
it first with `brew uninstall hub`. The two formulas conflict.

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

The formula installs bash and gh when they are missing. It also installs the
man pages and the completions for bash, zsh and fish.

### From a clone

```sh
git clone https://github.com/brc-dd/hub.git
cd hub
make install PREFIX="$HOME/.local"
```

`make install` links `bin/hub` into `PREFIX/bin`. It also links the
completions and the man pages into their directories under `PREFIX`, when
those directories exist. Without `PREFIX`, hub goes into `/usr/local/bin`.
The links point into the clone, so keep the clone where it is.

Before you run it:

- Write the prefix with `$HOME`, not `~`. make does not expand `~`, and
  `make install` stops when it sees one.
- `PREFIX/bin` has to be on your `PATH`.
- The man pages are linked into `PREFIX/share/man/man1` when that directory
  exists. To get them, create it first:
  `mkdir -p "$HOME/.local/share/man/man1"`.
- On macOS, install Homebrew's bash (`brew install bash`) and make sure it
  comes before `/bin/bash` on your `PATH`. hub runs with the first `bash` it
  finds there.

## Log in to GitHub

hub has no login of its own. It uses gh's:

```sh
gh auth login
```

For GitHub Enterprise, name the host: `gh auth login -h ghe.example.com`.
[Configuration](./configuration#hosts-and-login) has more on hosts and tokens.

## Alias git to hub

Add one line to your shell's startup file, after the lines that set up
`PATH`:

::: code-group

```sh [zsh]
# ~/.zshrc
eval "$(hub alias -s zsh)"
```

```sh [bash]
# ~/.bashrc, or ~/.bash_profile on macOS
eval "$(hub alias -s bash)"
```

```fish [fish]
# ~/.config/fish/config.fish
status is-interactive; and hub alias -s fish | source
```

:::

`hub alias` prints the line and the file for the shell you use. The line
defines the alias `git=hub`. Open a new shell, and `git` runs hub.

The alias is safe. hub acts only on its own commands and on what it adds to
a few of git's, mostly GitHub names and URLs. It passes any other command
line to git as you typed it. Scripts keep running plain git. bash and zsh do
not read these files for scripts, and the fish line defines the alias in
interactive shells only. [How hub works](./how-it-works) has the details.

If you prefer not to alias git, type `hub` wherever these pages say `git`.

## Check that it works

```sh
hub version
```

```text
hub 0.3.0 (brc-dd/hub)
git version 2.54.0
gh version 2.103.3 (2026-10-26)
```

With the alias in place, ask what a command would do. `--noop` prints the
commands instead of running them:

```sh
git --noop clone rails/rails
```

```text
git clone https://github.com/rails/rails.git
```

If you chose SSH in `gh auth login`, the URL is
`git@github.com:rails/rails.git`.

If git answers `unknown option: --noop`, the alias is not active in this
shell. Open a new shell. If that does not help, check that the line is in the
startup file your shell reads.

## Shell completion

With Homebrew there is nothing to do. `git <Tab>` and `hub <Tab>` offer hub's
commands next to git's, and the options of hub's own commands.

`make install` links each completion file when its directory exists under
`PREFIX`:

| Shell | Linked as |
|---|---|
| bash | `PREFIX/etc/bash_completion.d/hub` |
| zsh | `PREFIX/share/zsh/site-functions/_hub` |
| fish | `PREFIX/share/fish/vendor_completions.d/hub.fish` |

When a directory is missing, create it and run `make install` again.

You can also load the files by hand. In bash, source `completions/hub.bash`
from `~/.bashrc`. It builds on git's own completion, which bash-completion or
Homebrew's git provide. In zsh, link `completions/hub.zsh` as `_hub` into a
directory on your `fpath`, before `compinit` runs.

For `pr`, `issue`, `release`, `gist` and `api`, hub completes only the
command's name. Most of their options are gh's. To complete those, type the
command as `gh pr <Tab>`.

## Upgrade and uninstall

With Homebrew:

```sh
brew upgrade brc-dd/hub/hub
brew uninstall brc-dd/hub/hub
```

In a clone, `git pull` upgrades hub. Run `make install` again afterward,
with the same `PREFIX`. It renders the man pages again and links the pages of
new commands. `make uninstall` removes the links that `make install` made.

After you uninstall either way, take the `hub alias` line out of your startup
file.

## Next

- [A tour of hub](./tour): the commands, from a clone to a merged pull
  request.
- [Reference](/reference/hub): a manual for every command. The same manuals
  are in the terminal as `hub help hub-clone` and `man hub-clone`.
  `hub help clone` shows git's own manual.
