---
title: Configuration
description: "Everything hub reads: gh's login and settings, a few environment variables, and git's configuration."
---

# Configuration

hub has no configuration file and no token. It reads gh's login and a few of
gh's settings, a handful of environment variables, and git's configuration.
This page lists what you are likely to set.

## Hosts and login

hub works with the hosts gh is logged in to:

```sh
gh auth login                       # github.com
gh auth login -h ghe.example.com    # GitHub Enterprise
gh auth status                      # who you are, and where
```

hub needs your GitHub login, which is your user name, whenever you leave the
owner out of a name, as in `git clone dotfiles`, `git remote add origin` and
`git fork`. It reads the login from gh.

### The default host

The default host is the host hub uses for a name that has none, such as
`OWNER/REPO`. It is the first of these:

1. `GH_HOST`, when it is set
2. the one host gh is logged in to, when there is exactly one
3. github.com

```sh
GH_HOST=ghe.example.com git clone team/app
# git clone https://ghe.example.com/team/app.git
```

Inside a repository, commands that work on the project use the project's own
host. A clone from your company's GitHub Enterprise keeps talking to it.

### Tokens

gh has four token variables: `GH_TOKEN` and `GITHUB_TOKEN`, and for GitHub
Enterprise Server `GH_ENTERPRISE_TOKEN` and `GITHUB_ENTERPRISE_TOKEN`. When
one of them is set, gh uses the token. hub then asks GitHub whose token it
is, instead of reading gh's stored login. This is how you use hub in CI.

The token that GitHub Actions provides belongs to no user. With it, the
commands that need your login stop with a message. Use a personal access
token for those.

## https or ssh

URLs that hub builds for clones and remotes follow gh's `git_protocol`
setting:

```sh
gh config set git_protocol ssh
git clone rails/rails
# git clone git@github.com:rails/rails.git
```

Without the setting they are https. To get an ssh URL for one command, pass
`-p` to `clone`, `remote add`, `remote set-url` or `submodule add`.

## Browser and clipboard

`browse`, `compare` and the `-o` option open a URL with the first of:

1. `GH_BROWSER`
2. gh's `browser` setting (`gh config set browser firefox`)
3. `BROWSER`
4. `open`, else `xdg-open`

`-c` copies with `pbcopy`, `wl-copy` or `xclip`, whichever is installed. On a
machine with neither a browser nor a clipboard tool, `-u` prints the URL.

## Environment variables

| Variable | What it does |
|---|---|
| `GH_HOST` | [The default host](#the-default-host). |
| `GITHUB_HOST` | The same, under the original hub's name. Read when `GH_HOST` is not set. |
| `GH_REPO` | [The project](./repositories#the-project), as `[HOST/]OWNER/REPO` or a URL, instead of the one the remotes point to. gh reads it too: hub sets it for `pr`, `issue`, `release` and `api` when you have not. |
| `GH_TOKEN`, `GITHUB_TOKEN`, `GH_ENTERPRISE_TOKEN`, `GITHUB_ENTERPRISE_TOKEN` | gh's [token variables](#tokens). |
| `GH_BROWSER`, `BROWSER` | [The browser](#browser-and-clipboard). |
| `GH_PROMPT_DISABLED` | With it set, gh asks no questions and opens no editor, so `pull-request`, `issue create` and `release create` need their message from `-m` or `-F`. `pull-request` also takes `--no-edit`. |

Everything else that gh reads from the environment applies to the commands
hub passes to it. `GH_EDITOR` is the exception for `pull-request`,
`issue create` and `release create`: they open the editor git uses, and do
not read gh's `editor` setting either.

## gh settings

| Setting | What hub does with it |
|---|---|
| `git_protocol` | `ssh` gives [ssh URLs](#https-or-ssh) for clones and remotes. |
| `browser` | [The browser](#browser-and-clipboard), after `GH_BROWSER`. |
| `prompt` | `disabled` has the effect of `GH_PROMPT_DISABLED`. |

Set them with `gh config set NAME VALUE`. `git_protocol` can also be set for
one host, with `-h HOST`. hub reads `browser` and `prompt` without a host.

## git settings

hub reads git's configuration the way git does, so `git -c NAME=VALUE` works
for one command.

| Setting | Used by | Meaning |
|---|---|---|
| `branch.NAME.pushRemote`, `remote.pushDefault` | `pull-request`, `compare`, `browse` | The remote a branch is pushed to. See [where a branch is pushed](./repositories#where-a-branch-is-pushed). |
| `branch.NAME.gh-merge-base` | `pull-request` | gh's setting for the base branch of the branch's pull request. gh reads it from version 2.64 on. |
| `core.editor` | `pull-request`, `issue create`, `release create` | The editor for the message, after the variable `GIT_EDITOR` and before `VISUAL` and `EDITOR`, as in git. |
| `alias.NAME` | every command | A git alias of plain words, such as `alias.co = checkout`, works for hub's commands too. |

The settings of the original hub, such as `hub.protocol`, are gone.
[Coming from the original hub](./coming-from-hub#you-log-in-through-gh) says
what replaces each one.
