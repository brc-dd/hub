---
title: Configuration
description: Everything hub reads - gh's login and settings, a few environment variables, and git's configuration.
---

# Configuration

hub has no configuration file and no token. It reads gh's login and two of
its settings, a handful of environment variables, and git's configuration.
This page lists all of it.

## Hosts and login

hub works with the hosts gh is logged in to:

```sh
gh auth login                       # github.com
gh auth login -h ghe.example.com    # GitHub Enterprise
gh auth status                      # who you are, and where
```

Your login matters whenever a name leaves the owner out: `git clone
dotfiles`, `git remote add origin`, `git fork`. hub reads it from gh.

**The default host** is the host for names such as `OWNER/REPO` that do not
say:

1. `GH_HOST`, when it is set
2. the one host gh is logged in to, when there is exactly one
3. github.com

Inside a repository, commands that work on the project use the project's own
host, so a clone from your company's GitHub Enterprise keeps talking to it.

```sh
GH_HOST=ghe.example.com git clone team/app
# git clone https://ghe.example.com/team/app.git
```

**Tokens.** When one of gh's token variables is set (`GH_TOKEN`,
`GITHUB_TOKEN`, or for GitHub Enterprise Server `GH_ENTERPRISE_TOKEN` and
`GITHUB_ENTERPRISE_TOKEN`), gh uses the token, and hub asks GitHub whose
token it is instead of reading the stored login. That is the way to use hub
in CI.

## https or ssh

URLs that hub builds for clones and remotes follow gh's `git_protocol`
setting:

```sh
gh config set git_protocol ssh
git clone rails/rails
# git clone git@github.com:rails/rails.git
```

Without the setting they are https. For one command, `-p` on `clone`,
`remote add`, `remote set-url` and `submodule add` gives an ssh URL.

## Browser and clipboard

`browse`, `compare` and the `-o` option open a URL with the first of:

1. `GH_BROWSER`
2. gh's `browser` setting (`gh config set browser firefox`)
3. `BROWSER`
4. `open` on macOS, `xdg-open` elsewhere

`-c` copies with `pbcopy`, `wl-copy` or `xclip`, whichever is installed. On a
machine with neither a browser nor a clipboard, `-u` prints the URL.

## Environment variables

| Variable | What it does |
|---|---|
| `GH_HOST` | The default host. |
| `GITHUB_HOST` | The same, under the original hub's name. Read when `GH_HOST` is not set. |
| `GH_REPO` | The project, as `[HOST/]OWNER/REPO` or a URL, instead of the one the remotes point to. |
| `GH_TOKEN`, `GITHUB_TOKEN`, `GH_ENTERPRISE_TOKEN`, `GITHUB_ENTERPRISE_TOKEN` | gh's token variables. |
| `GH_BROWSER`, `BROWSER` | The browser. |
| `GH_PROMPT_DISABLED` | With it set, gh does not ask questions, so `pull-request` needs its message from `-m`, `-F` or `--no-edit`. |

Everything else that gh reads from the environment applies to the commands
hub hands to it.

## gh settings

| Setting | What hub does with it |
|---|---|
| `git_protocol` | `ssh` gives ssh URLs for clones and remotes. |
| `browser` | The browser, after `GH_BROWSER`. |
| `prompt` | `disabled` has the effect of `GH_PROMPT_DISABLED`. |

Set them with `gh config set NAME VALUE`, per host with `-h HOST`.

## git settings

hub reads git's configuration the way git does, so `git -c NAME=VALUE` works
for one command.

| Setting | Used by | Meaning |
|---|---|---|
| `branch.NAME.pushRemote`, `remote.pushDefault` | `pull-request`, `compare`, `browse` | The remote a branch pushes to. See [where a branch pushes](./repositories#where-a-branch-pushes). |
| `branch.NAME.gh-merge-base` | `pull-request` | gh's setting for the base branch of the branch's pull request. |
| `remote.NAME.push`, `remote.NAME.mirror` | `push A,B` | A remote that chooses its own refs is pushed without hub adding the current branch. |
| `remotes.GROUP` | `fetch` | A remote group is fetched as git fetches it. |
| `url.BASE.insteadOf` | `fetch`, `push`, `remote` | A word that git rewrites into a URL is left to git. |

## Settings of the original hub

| Original hub | Now |
|---|---|
| `hub.protocol`, `HUB_PROTOCOL` | `gh config set git_protocol ssh` |
| `hub.host` | `gh auth login -h HOST` |
| `GITHUB_HOST` | Still read. `GH_HOST` is gh's name for it. |
| `GITHUB_TOKEN` | Still works, through gh. |
| `~/.config/hub`, `HUB_CONFIG`, `GITHUB_USER`, `GITHUB_PASSWORD` | Gone. gh keeps the login. |
| `HUB_VERBOSE` | Gone. `--noop` shows what hub would run, and `GH_DEBUG=1` what gh sends. |
