---
title: Repositories and remotes
description: How to name repositories, and how hub finds the project, your fork and the default branch.
---

# Repositories and remotes

Most of hub's commands need to know four things: which repository on GitHub
you mean, which repository is the project, where your branch is pushed, and
which branch is the default. This page explains how hub finds each one, and
how you can tell it.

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

Branches you make are pushed to your fork, because it is the one remote that
points to a repository of yours. Pull requests go to the project:

```sh
git pull-request -p
# git push --set-upstream -- LOGIN HEAD:refs/heads/fix-typo
# gh pr create --repo github.com/rails/rails --head LOGIN:fix-typo --editor
```

### origin and upstream

You cloned your fork, or ran `git fork --remote-name origin`:

```text
origin     https://github.com/LOGIN/rails.git    your fork
upstream   https://github.com/rails/rails.git    the project
```

The project is the repository `upstream` points to, because hub looks at
`upstream` first. Your branches are pushed to `origin`. `git sync` updates
your local default branch from the default branch of `upstream`.

## Naming a repository

| You write | It means |
|---|---|
| `OWNER/REPO` | That repository, on the default host. |
| `REPO` | One of your own repositories. |
| `USER` | USER's copy of the project: the repository under USER with the project's name. `fetch`, `remote add`, `compare` and `cherry-pick` take a user. |
| `HOST/OWNER/REPO` | A repository on another host, for `browse`, `create`, `delete` and `GH_REPO`. |
| A URL | The repository, pull request or commit it points to. |

```sh
git clone rails/rails              # OWNER/REPO
git clone dotfiles                 # REPO: yours
git remote add alice               # USER: alice's copy of the project
git browse ghe.example.com/team/app
```

The default host is github.com in most setups.
[Configuration](./configuration#the-default-host) has the rule.

Where a command takes a URL, paste the address of the page from your browser:

```sh
git checkout https://github.com/rails/rails/pull/42
git am https://github.com/rails/rails/pull/42
git cherry-pick https://github.com/rails/rails/commit/a319d88
git apply https://github.com/rails/rails/compare/v7.1.0...v7.1.1
```

A path stays a path. When a file or directory of that name exists, hub
leaves the word to git. With a directory `dotfiles` here, `git clone
dotfiles` is a clone of that directory, and fails when the directory is not a
repository. To get your repository from GitHub then, write `LOGIN/dotfiles`.

## The project

The project is the repository on GitHub that pull requests go to, that
`browse` opens, and that `git pr`, `git issue` and `git release` work on.
hub finds it through the remotes. It is the repository that the first of
these remotes points to:

1. `upstream`
2. `github`
3. `origin`
4. any other remote that points to GitHub, in the order they were added

So in a clone of your fork that also has an `upstream` remote, the project is
the repository `upstream` points to, not your fork.

gh has a rule of its own for this, `gh repo set-default`. hub does not use
it. When hub runs gh, it names the project to gh. When you run `gh` yourself,
gh's rule applies.

To work on another repository for one command, name it with `GH_REPO`:

```sh
GH_REPO=cli/cli git browse -u -- releases
```

```text
https://github.com/cli/cli/releases
```

## Where a branch is pushed

`pull-request`, `compare` and `browse` need to know where the current branch
is on GitHub. hub takes the first of these that gives an answer:

1. the remote named in `branch.NAME.pushRemote`, then the one in
   `remote.pushDefault`
2. the remote of the branch's upstream branch, when the upstream branch has
   the same name as the branch. `git push -u` sets this up.
3. the only remote, when there is just one
4. your fork, which is the one remote that points to a repository of yours
5. `origin`

In most setups the answer is the remote you pushed the branch to. When hub
says it cannot tell, push once with `git push -u REMOTE BRANCH`. Or name the
branch yourself: `git pull-request -h LOGIN:BRANCH`.

A `pushRemote` or `pushDefault` that does not name a remote gives no answer
at all. Without your login from gh, hub cannot tell which remote is your
fork, and stops there.

An upstream branch with a different name does not count. After
`git checkout -b fix origin/main`, the branch `fix` tracks `origin/main`.
That is where the branch started, not where you push it.

## The default branch

hub does not assume `main` or `master`. It reads the default branch from
`refs/remotes/REMOTE/HEAD`, which `git clone` sets and newer versions of git
(2.48 and later) create on fetch. When the ref is missing, `sync` asks gh.
`browse` cannot tell then that you are on the default branch, and opens the
branch's own page.

If the project renamed its default branch, bring the ref up to date:

```sh
git remote set-head origin --auto
```

## Remotes hub does not know

hub does not treat a remote as a GitHub remote when it is on another service,
or on a host gh is not logged in to. hub's commands skip it, and plain git
works with it as always. For a GitHub Enterprise host, log in once with
`gh auth login -h HOST`.

A remote that uses an ssh host alias from `~/.ssh/config` is a GitHub remote
when the alias resolves to a GitHub host.
