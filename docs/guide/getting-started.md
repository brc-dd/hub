---
title: Getting started
description: Install hub, log in to GitHub through gh, and make git run hub.
---

# Getting started

hub is a small bash program for macOS and Linux. Once it is installed and
`git` runs it, commands such as `git clone OWNER/REPO`, `git pull-request` and
`git sync` work, and every other git command behaves as before.

## What you need

| Program | Version | Notes |
|---|---|---|
| bash | 5 or newer | macOS comes with 3.2. Homebrew's formula brings its own. |
| git | 2.30 or newer | |
| [gh](https://cli.github.com), the GitHub CLI | 2.55 or newer | It does the work on GitHub, with your login. |

## Install hub

### With Homebrew

hub's repository is its own tap:

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

The formula installs bash and gh when they are missing, and it comes with
man pages and with completions for bash, zsh and fish.

It conflicts with Homebrew's own `hub` formula, which is the original hub. If
you have that one, run `brew uninstall hub` first.

### From a clone

```sh
git clone https://github.com/brc-dd/hub.git
cd hub
make install PREFIX="$HOME/.local"
```

`make install` links `bin/hub` into `PREFIX/bin`. Without `PREFIX`, that is
`/usr/local/bin`. The links point into the clone, so keep it where it is.
Upgrading is `git pull`.

Two things to know:

- Write the prefix with `$HOME`, not `~`. make does not expand a `~`, and
  `make install` refuses one.
- On macOS, install Homebrew's bash (`brew install bash`) and make sure it
  comes before `/bin/bash` on your `PATH`. hub runs with the first `bash` it
  finds there.

The completions and man pages are linked too, each into its directory under
`PREFIX` when that directory exists.

## Log in to GitHub

hub has no login of its own. It uses gh's:

```sh
gh auth login
```

For GitHub Enterprise, name the host: `gh auth login -h ghe.example.com`.
[Configuration](./configuration#hosts-and-login) has more on hosts and tokens.

## Make git run hub

Add one line to your shell's startup file, after the lines that set up
`PATH`:

::: code-group

```sh [zsh]
# ~/.zshrc
eval "$(hub alias -s)"
```

```sh [bash]
# ~/.bashrc
eval "$(hub alias -s)"
```

```sh [fish]
# ~/.config/fish/config.fish
hub alias -s fish | source
```

:::

`hub alias` prints the line and the file for the shell you use. The line
defines the alias `git=hub`, so from the next shell on `git` runs hub.

This is safe. hub acts only on its own commands and on GitHub names and URLs.
Any other command line goes to git as you typed it, and scripts never see the
alias, so they keep running plain git. If you prefer not to alias git, type
`hub` wherever these pages say `git`.

::: warning
Do not install hub under the name `git`. hub refuses to run when the first
`git` on your `PATH` is hub itself.
:::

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
# git clone https://github.com/rails/rails.git
```

If you see `git: 'pull-request' is not a git command` for one of hub's
commands, the alias is not active in this shell: open a new one, or check
where the line went.

## Shell completion

With Homebrew there is nothing to do. `git <Tab>` and `hub <Tab>` offer hub's
commands next to git's, and the options of hub's own commands.

With `make install`, the completion files are linked when these directories
exist under `PREFIX`:

| Shell | Linked as |
|---|---|
| bash | `PREFIX/etc/bash_completion.d/hub` |
| zsh | `PREFIX/share/zsh/site-functions/_hub` |
| fish | `PREFIX/share/fish/vendor_completions.d/hub.fish` |

You can also load them by hand. In bash, source `completions/hub.bash` from
`~/.bashrc`. It builds on git's own completion, which bash-completion or
Homebrew's git provide. In zsh, link `completions/hub.zsh` as `_hub` into a
directory on your `fpath`, before `compinit` runs.

For `pr`, `issue`, `release`, `gist` and `api`, hub completes the command's
name only. Their options are gh's, and gh's own completion knows them.

## Upgrade and uninstall

```sh
brew upgrade brc-dd/hub/hub
brew uninstall brc-dd/hub/hub
```

In a clone, `make uninstall` removes the links that `make install` made. Pass
the same `PREFIX`. Then take the `hub alias` line out of your startup file.

## Next

- [A tour of hub](./tour): the commands, from a clone to a merged pull
  request.
- [The reference](/reference/hub): a manual for every command. The same
  manuals are in the terminal as `hub help hub-clone` and `man hub-clone`.
