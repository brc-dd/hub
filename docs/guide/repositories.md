---
title: Repositories and remotes
description: How to name repositories, and how hub finds the project, your fork and the default branch.
---

# Repositories and remotes

Most of hub's commands need to know three things: which repository on GitHub
you mean, which remote is "the project", and where your branch is pushed. This
page explains how hub answers each, and how to answer for it.

## Naming a repository

| You write | It means |
|---|---|
| `OWNER/REPO` | That repository, on the default host. |
| `REPO` | One of your own repositories. |
| `USER` | USER's copy of the current project, where a command expects a user. |
| `HOST/OWNER/REPO` | A repository on another host, for `browse`, `create`, `delete` and `GH_REPO`. |
| A URL | The repository, pull request or commit it points to. |

```sh
git clone rails/rails              # OWNER/REPO
git clone dotfiles                 # REPO: yours
git remote add alice               # USER: alice's copy of this project
git browse ghe.example.com/team/app
```

The default host is github.com, unless gh is logged in to exactly one other
host, or `GH_HOST` names one. [Configuration](./configuration#hosts-and-login)
has the details.

Where a command takes a URL, it reads the URL of the page you are looking at
in the browser:

```sh
git checkout https://github.com/rails/rails/pull/42
git am https://github.com/rails/rails/pull/42
git cherry-pick https://github.com/rails/rails/commit/a319d88
git apply https://github.com/rails/rails/compare/v7.1.0...v7.1.1
```

A path stays a path. When a directory is named like a repository of yours,
write `./NAME` to mean the directory.

## The project

The project is the repository on GitHub that the current repository belongs
to: the one pull requests go to, and the one `browse` opens. hub finds it
through the remotes, in this order:

1. `upstream`
2. `github`
3. `origin`
4. any other remote that points to GitHub

So in a clone of your fork that also has an `upstream` remote, the project is
upstream's repository, not your fork.

To work on another repository for one command, name it with `GH_REPO`:

```sh
GH_REPO=cli/cli git browse -u -- releases
# https://github.com/cli/cli/releases
```

## Where a branch pushes

`pull-request`, `compare` and `browse` need to know where the current branch
lives on GitHub. hub takes the first of these that gives an answer:

1. the remote git is told to push the branch to: `branch.NAME.pushRemote`,
   then `remote.pushDefault`
2. the remote of the branch's upstream, when the upstream has the branch's own
   name, which is what `git push -u` sets up
3. the only remote, when there is just one
4. your fork: the one remote that points to a repository of yours
5. `origin`

For most setups that is simply "where you pushed it". When hub says it cannot
tell, push with `git push -u REMOTE BRANCH` once, or name the head yourself:
`git pull-request -h LOGIN:BRANCH`.

An upstream with another name does not count. After `git checkout -b fix
origin/main`, the branch tracks `origin/main`, but that is where it started,
not where it goes.

## The default branch

hub does not assume `main` or `master`. It reads the default branch from
`refs/remotes/REMOTE/HEAD`, which `git clone` sets and newer versions of git
(2.48 and later) create on fetch. When the ref is missing, hub asks gh.

If the project renamed its default branch, bring the ref up to date:

```sh
git remote set-head origin --auto
```

## Common setups

### Your own repository

One remote, `origin`. Everything points there, and there is nothing to
configure.

### A fork next to the project

You cloned the project, then ran `git fork`:

```text
origin   https://github.com/rails/rails.git      the project
LOGIN    https://github.com/LOGIN/rails.git      your fork
```

Branches you make are pushed to your fork (rule 4), and pull requests go to
the project:

```sh
git pull-request -p
# git push --set-upstream -- LOGIN HEAD:refs/heads/fix-typo
# gh pr create --repo github.com/rails/rails --head LOGIN:fix-typo
```

### origin and upstream

You cloned your fork, or ran `git fork --remote-name origin`:

```text
origin     https://github.com/LOGIN/rails.git    your fork
upstream   https://github.com/rails/rails.git    the project
```

The project is `upstream` (rule 1 of [the project](#the-project)), your
branches go to `origin`, and `git sync` keeps your local default branch in
step with upstream's.

### Remotes hub does not know

A remote on another service, or on a host gh is not logged in to, is not a
GitHub remote for hub. hub's commands skip it, and plain git commands work
with it as always. An ssh host alias from `~/.ssh/config` counts when it
resolves to a GitHub host.
