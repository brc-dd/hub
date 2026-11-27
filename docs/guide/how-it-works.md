---
title: How hub works
description: Which command lines hub acts on, which it leaves to git, and how to see what it would do.
---

# How hub works

hub sits in front of git. It looks at each command line, acts on the few it
knows, and passes every other one to git exactly as you typed it.

## Why a shell alias

git lets you define aliases, but it ignores one that hides a command of its
own: you cannot teach `git clone` new tricks from git's configuration. A shell
alias can. With `alias git=hub`, your shell runs hub, and hub runs git.

The alias lives in your interactive shell only. Scripts, editors and other
tools keep calling the real git.

## Three kinds of command

**Git commands that hub extends**, such as `clone`, `fetch` and `checkout`.
They keep all of git's options. hub steps in only when it sees a GitHub name
or URL where git expects a repository or a commit:

```sh
git clone rails/rails          # hub: the name becomes a URL
git clone ./rails              # git: a path
git checkout main              # git: a branch
git checkout https://github.com/rails/rails/pull/42   # hub: a pull request
```

**hub's own commands**, which git does not have: `pull-request`, `fork`,
`create`, `browse`, `compare`, `ci-status`, `sync` and a few more. They take
the options in their manuals and nothing else.

**gh's commands**: `pr`, `issue`, `release`, `gist` and `api`. hub hands them
to the GitHub CLI, so their options and output are gh's. `git pr list` is
`gh pr list`.

[hub's manual](/reference/hub) lists every command by kind.

## When hub is not sure

hub reads a command line the way git would, but it does not pretend to know
all of git. When it cannot be certain what a line means, it does one of two
things: it hands the line to git untouched, or it stops with a message that
says what to do. It never guesses, because a wrong guess here could push to
the wrong place.

For example, git accepts abbreviated options, and hub does not try to
second-guess them:

```sh
git clone --dep 1 rails/rails
# git clone --dep 1 rails/rails    (git's to deal with, as typed)
```

Spell the option out, and hub knows that `1` is its value and
`rails/rails` the repository.

## See what hub would run

Put `--noop` before the command. hub prints the git and gh commands that
would change something, and runs none of them:

```sh
git --noop fork
# gh api --hostname github.com --method POST repos/rails/rails/forks --jq .full_name
# git remote add -- LOGIN https://github.com/LOGIN/rails.git
```

Commands that only read, such as looking up a pull request's title, still
run, so that the printed commands are the real ones.

`--noop` also answers "is this hub or git?". A line that hub leaves alone
comes back as it went in:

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
# https://github.com/rails/rails
```

## Exit status

A command that runs git or gh exits with their status. When hub itself
refuses a command line, it prints one line that starts with `hub COMMAND:`
and exits with status 1. For a mistake in the options, the usage follows:

```text
hub sync: unknown option: --prune
usage: hub sync [REMOTE]
```

A few commands give their status a meaning of their own, such as
[`ci-status`](/reference/hub-ci-status#exit-status).

## What it costs

For a command line that is not hub's, the price of the alias is starting bash
once before git takes over: on the order of ten milliseconds. That part of hub
runs on any bash, even the old one on macOS. Only hub's own commands need
bash 5.

## Limits worth knowing

- hub's commands need a work tree to run in when they act on the current
  repository. `browse`, `compare` with a range, `ci-status` and the gh
  commands also work elsewhere when `GH_REPO` names the project.
- A git alias named like one of hub's commands, such as `alias.pr`, never
  runs: hub's command wins.
- For [where a branch pushes](./repositories#where-a-branch-pushes), hub
  follows a short list of rules. It does not read custom push refspecs or
  `push.default`. When your setup is unusual, name things yourself: `-h` in
  `pull-request`, a range in `compare`.
