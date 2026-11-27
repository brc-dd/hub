---
title: Coming from the original hub
description: What works as it did in the original hub, what changed, and what is not supported.
---

# Coming from the original hub

This hub is a rewrite of [hub](https://github.com/mislav/hub) 2.x, the tool by
Mislav Marohnić and its contributors, which is no longer developed. The goal
is that the commands your fingers know keep working. The difference is
underneath: the [GitHub CLI](https://cli.github.com), gh, now does the work on
GitHub.

## What stayed the same

The alias, and the commands around git, work as before:

```sh
eval "$(hub alias -s)"

git clone OWNER/REPO                 git remote add USER
git fetch USER,OTHER                 git push origin,staging
git checkout PULL-REQUEST-URL        git merge PULL-REQUEST-URL
git am PULL-REQUEST-URL              git apply PULL-REQUEST-URL
git cherry-pick COMMIT-URL           git cherry-pick USER@SHA
git init -g                          git submodule add OWNER/REPO
```

So do hub's own commands, with the options they had:

```sh
git pull-request -p -m 'Title' -b BASE -r REVIEWER -l LABEL -o
git fork                             git fork --remote-name origin
git create NAME                      git delete NAME
git browse -- issues                 git compare -u v1.0..v1.1
git ci-status -v                     git sync
```

`hub help hub-COMMAND` and `man hub-COMMAND` show each command's manual, as
they always did, and `--noop` still prints what would run.

## What changed

### You log in through gh

There is no `~/.config/hub` and no password prompt. Run `gh auth login`
once. Tokens in `GITHUB_TOKEN` still work, and so does `GITHUB_HOST`.

The other settings moved to gh:

| Original hub | Now |
|---|---|
| `git config hub.protocol ssh`, `HUB_PROTOCOL` | `gh config set git_protocol ssh` |
| `git config --add hub.host HOST` | `gh auth login -h HOST` |

### `pr`, `issue`, `release`, `gist` and `api` are gh's

`git pr`, `git issue`, `git release`, `git gist` and `git api` run the gh
command of the same name. hub keeps two habits alive: `show` still works,
as gh's `view`, and a missing subcommand means `list`.

```sh
git issue                    # gh issue list
git pr show 42               # gh pr view 42
git release show v1.0        # gh release view v1.0
```

Their options and their output are gh's, which means some options you may
remember are spelled differently, and the `--format` placeholders are gone
in favor of gh's `--json` and `--jq`. The usual ones:

| Original hub | gh |
|---|---|
| `pr show` (opened the browser) | `pr view --web` |
| `pr list -h BRANCH -b BASE` | `pr list -H BRANCH -B BASE` |
| `pr checkout 42 BRANCH` | `pr checkout 42 -b BRANCH` |
| `issue -c USER`, `-M MILESTONE` | `issue list -A USER`, `-m MILESTONE` |
| `issue create -m 'Title'` | `issue create -t 'Title' -b 'Body'` |
| `issue update 42 -s closed` | `issue close 42` |
| `issue labels` | `gh label list` |
| `release create -m 'Title' -a FILE TAG` | `release create TAG FILE -t 'Title' -n 'Notes'` |
| `gist create -c FILE` | `gist create FILE`, which prints the URL |
| `api --flat` | `api --jq EXPRESSION` |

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

### `sync` cleans up squashed branches

The original deleted a local branch only when the default branch contained
its commits, so branches merged by squash or rebase stayed forever. This hub
also deletes a branch when GitHub merged its pull request at the commit the
branch is at.

### `fork` does not fetch

`fork` adds the remote for your fork, as before, but does not fetch it. Run
`git fetch NAME` when you need the fork's branches.

## Not supported

Each of these was left out on purpose, mostly because gh does it better or
because few people used it.

| Original hub | Instead |
|---|---|
| `pull-request -i ISSUE` | Mention the issue in the message: "Closes #123". |
| Milestones by number | Use the milestone's name. |
| `--format` and its `%` placeholders | gh's `--json FIELDS` with `--jq` or `--template`. |
| `--color` | gh colors its output on a terminal. |
| Gist URLs in `am` and `apply` | `gh gist clone ID`, then apply the file. |
| `ci-status -f FORMAT` | `ci-status -v`, or `gh pr checks`. |
| Wiki pages in `browse` and `compare` | `git browse -- wiki`. |
| `alias` for the rc shell | bash, zsh, sh, ksh, dash, fish, csh and tcsh are supported. |
| `HUB_VERBOSE` | `--noop`, and `GH_DEBUG=1` for gh's requests. |

## hub or gh?

Both, usually. They do not compete: hub is a thin layer of git habits on top
of gh.

Use hub for what touches your git repository as much as GitHub: cloning by
name, remotes for forks, fetching contributors, pull requests from the
branch you are on, syncing branches, merging and cherry-picking by URL.

Use gh directly for everything else on GitHub: reviews, issues in depth,
releases, workflows, secrets, codespaces. `git pr` and friends are a
shortcut to it, not a replacement.
