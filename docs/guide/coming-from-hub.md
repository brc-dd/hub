---
title: Coming from the original hub
description: What works as it did in the original hub, what changed, and what is not supported.
---

# Coming from the original hub

This hub is a rewrite of [hub](https://github.com/mislav/hub) 2.x, the tool
that Chris Wanstrath started and Mislav Marohnić maintained. Its last release
is from 2020. The goal is that the commands your fingers know keep working.
The difference is underneath. hub now talks to GitHub through the
[GitHub CLI](https://cli.github.com), gh.

## What stayed the same

The alias and the git commands that hub extends work as before:

```sh
eval "$(hub alias -s)"

git clone OWNER/REPO
git remote add USER
git fetch USER,OTHER
git push origin,staging
git checkout PULL-REQUEST-URL
git merge PULL-REQUEST-URL
git am PULL-REQUEST-URL
git apply PULL-REQUEST-URL
git cherry-pick COMMIT-URL
git cherry-pick USER@SHA
git init -g
git submodule add OWNER/REPO
```

So do hub's own commands, with the options they had:

```sh
git pull-request -p -m 'Title' -b BASE -r REVIEWER -l LABEL -o
git fork
git fork --remote-name origin
git create NAME
git delete NAME
git browse -- issues
git compare -u v1.0..v1.1
git ci-status -v
git sync
```

`hub help hub-COMMAND` and `man hub-COMMAND` show each command's manual, as
they always did, and `--noop` still prints what would run.

## What changed

### You log in through gh

There is no `~/.config/hub` and no password prompt. Run `gh auth login`
once. The other settings moved to gh too:

| Original hub | Now |
|---|---|
| `git config hub.protocol ssh`, `HUB_PROTOCOL` | `gh config set git_protocol ssh` |
| `git config --add hub.host HOST` | `gh auth login -h HOST` |
| `GITHUB_HOST` | Still read. `GH_HOST` is gh's name for it. |
| `GITHUB_TOKEN` | Still works for github.com, through gh. For a GitHub Enterprise Server host, gh reads `GH_ENTERPRISE_TOKEN`. |
| `~/.config/hub`, `HUB_CONFIG`, `GITHUB_USER`, `GITHUB_PASSWORD` | Gone. gh keeps the login. |
| `HUB_VERBOSE` | Gone. `--noop` shows what hub would run, and `GH_DEBUG=api` shows what gh sends and receives. |
| `GITHUB_REPOSITORY`, `HUB_RETRY_TIMEOUT` | Gone. Nothing replaces them. |

### `pr`, `issue`, `release`, `gist` and `api` are gh's

`git pr`, `git issue`, `git release`, `git gist` and `git api` run the gh
command of the same name. hub adds two things. `show` still works, as gh's
`view`. And a command without a subcommand lists, as `git issue` and
`git release` always did.

```sh
git issue                    # gh issue list
git pr show 42               # gh pr view 42
git release show v1.0        # gh release view v1.0
```

Their options and output are gh's. Some options you remember are spelled
differently. The `--format` placeholders are gone, and gh's `--json` and
`--jq` replace them. These are the differences you are most likely to meet:

| Original hub | gh |
|---|---|
| `pr show` (opened the browser) | `pr view --web` |
| `pr list -h BRANCH -b BASE` | `pr list -H BRANCH -B BASE` |
| `pr checkout 42 BRANCH` | `pr checkout 42 -b BRANCH` |
| `issue -c USER`, `-M MILESTONE` | `issue list -A USER`, `-m MILESTONE` |
| `issue create -m 'Title'` | `issue create -t 'Title' -b 'Body'`. gh's `-m` is the milestone. |
| `issue update 42 -s closed` | `issue close 42` |
| `issue labels` | `gh label list` |
| `release create -m 'Title' -a FILE TAG` | `release create TAG FILE -t 'Title' -n 'Notes'` |
| `gist create -c FILE` | `gist create FILE`, which prints the URL |
| `api --flat` | `api --jq EXPRESSION` |
| Lists showed every item | gh lists 30. Ask for more with `-L N`. |

Each command's manual has the full list: [pr](/reference/hub-pr#notes),
[issue](/reference/hub-issue#notes), [release](/reference/hub-release#notes),
[gist](/reference/hub-gist#notes), [api](/reference/hub-api#notes).

### `pull-request` asks instead of opening an editor

Without `-m` or `-F`, the original hub opened your editor. gh asks for the
title and the body in the terminal instead. `-e` still opens the editor, and
`--no-edit` still takes the message from the first commit.

### `create` makes private repositories

The original hub created public repositories unless you passed `-p`. This
hub creates private ones unless you pass `--public`. `-p` is still accepted.

When the repository exists on GitHub already, the original added the remote
for it. Here the command ends with gh's error. Add the remote yourself with
`git remote add origin`.

### `sync` cleans up squashed branches

The original deleted a local branch only when the default branch contained
its commits, so branches merged by squash or rebase stayed forever. This hub
also deletes a branch when GitHub merged its pull request and the pull
request's last commit is the one the branch points to.

The original also updated a branch without an upstream branch from the
remote's branch of the same name. This hub leaves such a branch alone. Set
the upstream branch once: `git branch -u origin/NAME`.

### `fork` does not fetch

`fork` adds the remote for your fork, as before, but does not fetch it. Run
`git fetch NAME` when you need the fork's branches.

### `ci-status` prints GitHub's verdict

`ci-status` prints one of `success`, `failure`, `error`, `pending` and
`no status`. The original also had `neutral`, `cancelled`, `timed_out` and
`action_required`. `-v` lists every check as its state, its name and its
URL, separated by tabs, without the original's marks.

### Where a branch is pushed

The original found your branch on GitHub through the remote-tracking
branches and `push.default`. This hub goes by a short list of rules, which
[Repositories and remotes](./repositories#where-a-branch-is-pushed) has. The
difference shows when you push a branch to `origin` without `-u` in a
repository that also has a remote for your fork. `pull-request` then says
that the branch is not pushed to the fork. Push with `git push -u` once, or
name the branch with `-h`.

### git aliases stay git's

The original expanded your git aliases first, so `alias.co = checkout`
reached hub. This hub passes an alias to git, which runs plain git. Write
such an alias as a shell command:

```sh
git config --global alias.co '!hub checkout'
```

### `-p` always means ssh

On `clone`, `remote add`, `remote set-url` and `submodule add`, `-p` gives an
ssh URL for that command. In hub 2.14 it changed the URL only when
`hub.protocol` was `git`.

### Smaller differences

- With a directory `OWNER/REPO` here, `git clone OWNER/REPO` is git's. It
  clones the directory when that holds a repository, and fails when it does
  not. The original cloned from GitHub in the second case.
- `git clone OWNER/REPO` and `git remote add USER` do not ask GitHub whether
  the repository exists. A wrong name fails in git.
- `git version` prints hub's version first, then git's and gh's.
- `git help` lists hub's commands. `git help -a` and `git` without a command
  do not.

## Not supported

Each of these was left out on purpose, mostly because gh does it better or
because few people used it.

| Original hub | Instead |
|---|---|
| `pull-request -i ISSUE`, `pull-request ISSUE-URL` | Mention the issue in the message: "Closes #123". |
| Milestones by number in `pull-request -M` | Use the milestone's name. |
| `--format` and its `%` placeholders | gh's `--json FIELDS` with `--jq` or `--template`. |
| `--color` | gh colors its output on a terminal. `CLICOLOR_FORCE=1` keeps the colors in a pipe. |
| Gist URLs in `am` and `apply` | `gh gist clone ID`, then apply the file. |
| `ci-status -f FORMAT` | `ci-status -v`, or `gh pr checks`. |
| `sync --color` | `sync` prints no colors. |
| `checkout PULL-REQUEST-URL` with other options of git, such as `-q` | With a URL, `checkout` takes `-b`, `--detach` and `--recurse-submodules`. |
| `browse` and `compare` inside the clone of a wiki | hub does not know wikis. Name the repository: `git browse OWNER/REPO wiki`. |
| `help COMMAND --plain-text` | `hub help hub-COMMAND` prints plain text. |
| `alias` for the rc shell | bash, zsh, sh, ksh, dash, fish, csh and tcsh are supported. |
| Windows and PowerShell | hub is a bash program for macOS and Linux. |

## hub or gh?

Both, usually. They do not compete. hub is a thin layer of git habits on top
of gh.

Use hub for what touches your git repository as much as GitHub: cloning by
name, remotes for forks, fetching contributors, pull requests from the branch
you are on, syncing branches, merging and cherry-picking by URL.

Use gh directly for everything else on GitHub: reviews, issues in depth,
releases, workflows, secrets, codespaces. `git pr` and the other gh commands
are a shortcut to it, not a replacement.
