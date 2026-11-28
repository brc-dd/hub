---
title: How hub works
description: Which command lines hub acts on, which it passes to git, and how to see what it would do.
---

# How hub works

hub sits in front of git. It looks at each command line, acts on the few it
knows, and passes every other one to git exactly as you typed it.

## Why a shell alias

git has aliases of its own, but it ignores an alias that has the name of a git
command. So you cannot change what `git clone` does from git's configuration.
A shell alias can. With `alias git=hub`, your shell runs hub, and hub runs
git.

The alias lives in your interactive shell only. Scripts, editors and other
tools keep calling plain git.

## Three kinds of command

**The git commands that hub extends**, such as `clone`, `fetch` and
`checkout`. They keep git's options. `checkout` with a pull request URL is
the exception: it takes `-b`, `--detach` and `--recurse-submodules` only. hub
steps in only when it sees a GitHub name or URL where git expects a
repository or a commit:

```sh
git clone rails/rails          # hub: the name becomes a URL
git clone ./rails              # git: a path
git checkout main              # git: a branch
git checkout https://github.com/rails/rails/pull/42   # hub: a pull request
```

**hub's own commands**: `pull-request`, `fork`, `create`, `browse`,
`compare`, `ci-status`, `sync` and a few more. They take the options in their
manuals and nothing else. git does not have them, except `help` and
`version`, which hub takes over. `git help` lists hub's commands after git's,
and `git version` adds the versions of hub and gh.

**gh's commands**: `pr`, `issue`, `release`, `gist` and `api`. hub passes them
to gh, so their options and output are gh's. `git pr list` is `gh pr list`
for [the project](./repositories#the-project). Four subcommands that create
or change something also take the original hub's options: `issue create`,
`issue update`, `release create` and `release edit`. Where gh uses a letter
for something else, as it does with `-m`, the original's meaning wins.

[hub's manual](/reference/hub) lists every command by kind.

## When hub is not sure

hub reads a command line the way git would, but it does not pretend to know
all of git. When it cannot be certain what a command line means, it does one
of two things. It passes the command line to git unchanged, or it stops with
a message that says what to do. It never guesses, because a wrong guess here
could push to the wrong place.

You notice this when a GitHub name is not turned into a URL. An abbreviated
option is the usual cause:

```sh
git clone --dep 1 rails/rails
# hub passes it on: git clone --dep 1 rails/rails
```

Spell the option out as `--depth`. Then hub knows that `1` is its value and
that `rails/rails` is the repository.

A cluster of short options that ends in one with a value has the same effect.
`git clone -qb main rails/rails` goes to git as typed. Write `-q -b main`.

With one of hub's own options on such a line, `-p` or `init -g`, hub stops
with a message instead. git would not know the option.

## See what hub would run

Put `--noop` before the command. hub prints the git and gh commands that
would change something, and runs none of them:

```sh
git --noop fork
# gh api --hostname github.com --method POST repos/rails/rails/forks --jq .full_name
# git remote add -- LOGIN https://github.com/LOGIN/rails.git
```

Commands that only read still run, for example the lookup of a pull request's
title. hub needs their answers to print the exact commands.

`--noop` also tells you whether a command line is hub's or git's. A command
line that hub passes on comes back unchanged:

```sh
git --noop status -sb
# git status -sb
```

## git's own options still apply

Options that go before the command, such as `-C` and `-c`, work with hub's
commands too. hub passes them to git first, so they mean what they always
mean:

```sh
git -C ~/src/rails browse -u
```

```text
https://github.com/rails/rails
```

## Exit status

A command that runs git or gh exits with the status of the last one it ran.
When hub itself stops, it prints one line that starts with `hub COMMAND:` and
exits with status 1. For a mistake in the options, the usage follows:

```text
hub sync: unknown option: --prune
usage: hub sync [REMOTE]
```

A few commands give their status a meaning of their own, such as
[`ci-status`](/reference/hub-ci-status#exit-status).

## Overhead

For a git command that hub does not extend, such as `status` or `commit`,
the alias costs one start of bash before git takes over. That is about 20
milliseconds, and it works with any bash, even the old one on macOS. A word
that is neither git's nor hub's, such as an alias of your own, costs one
`git config` lookup more: hub asks git whether the alias names one of hub's
commands. When it does, hub asks git once more, for the list of its own
commands.

hub's own commands and the git commands that hub extends, such as `checkout`,
`fetch` and `push`, need bash 5. hub reads their command line before git gets
it, also when there is nothing in it for hub. That costs 50 to 100
milliseconds.

## Limits worth knowing

- Run hub's commands inside a repository when they act on the local
  repository. Outside one, `browse`, `ci-status`, `compare` with a branch or
  a range, `fork --no-remote`, `pull-request -h` and gh's commands still work
  when `GH_REPO` names the project. `sync`, `create`, `fork` with a remote,
  and `pull-request` and `compare` for the current branch need a work tree,
  so they do not run in a bare repository.
- A git alias with the same name as one of hub's commands, such as
  `alias.pr`, never runs. hub's command wins.
- hub follows a git alias of plain words, so with `alias.co = checkout`,
  `git co PULL-REQUEST-URL` works. An alias with quotes in it, or one that
  names another alias, runs plain git. Make such an alias a shell command:
  `git config --global alias.co '!hub checkout'`.
- hub looks for remote-tracking branches where git puts them by default, at
  `refs/remotes/REMOTE/BRANCH`. With another fetch refspec, hub does not see
  that a branch is pushed.
- For [where a branch is pushed](./repositories#where-a-branch-is-pushed), hub
  follows a short list of rules. It does not read custom push refspecs or
  `push.default`. When your setup is unusual, name things yourself: `-h` in
  `pull-request`, a range in `compare`.
