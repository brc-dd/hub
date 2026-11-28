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

This page compares with hub 2.14.2, that last release.

## What stayed the same

The alias and the git commands that hub extends take the same forms as
before:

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

The URLs they build can differ now. See
[Remote URLs](#remote-urls-are-https-unless-you-choose-ssh).

hub's own commands are here too, with the options they had, except for the
few under [Not supported](#not-supported):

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

`hub help hub-COMMAND` prints each command's manual, `man hub-COMMAND` shows
it as a man page, and `--noop` still prints what would run.

## What changed

### You log in through gh

There is no `~/.config/hub`, no password prompt and no two-factor prompt.
Run `gh auth login` once. The other settings moved to gh too:

| Original hub | Now |
|---|---|
| `git config hub.protocol`, `HUB_PROTOCOL` | `gh config set git_protocol ssh`, or `https`. See [Remote URLs](#remote-urls-are-https-unless-you-choose-ssh). |
| `git config --add hub.host HOST` | `gh auth login -h HOST` |
| `GITHUB_HOST` | Still read. `GH_HOST` is gh's name for it. Without either, a single host that gh is logged in to is the default, also when it is not github.com. |
| `GITHUB_TOKEN` | Still works for github.com, through gh. For a GitHub Enterprise Server host, gh reads `GH_ENTERPRISE_TOKEN`. |
| `GITHUB_USER`, `GITHUB_REPOSITORY` | Gone. With a token variable set, hub asks GitHub whose token it is. The token of GitHub Actions cannot tell, so write `OWNER/REPO` in full there. |
| `~/.config/hub`, `HUB_CONFIG`, `GITHUB_PASSWORD` | Gone. gh keeps the login. |
| `HUB_VERBOSE` | Gone. `--noop` shows what hub would run, and `GH_DEBUG=api` shows what gh sends and receives. |
| `HUB_RETRY_TIMEOUT`, `HUB_REPORT_CRASH` | Gone. Nothing replaces them. |

### Remote URLs are https unless you choose ssh

The original gave ssh URLs to your own repositories, to private ones and to
those you could push to, and `git://` URLs to the rest. So `create`, `fork`,
`init -g` and `remote add origin` made remotes such as
`git@github.com:YOU/REPO.git`.

This hub gives every repository the same kind of URL: https, or ssh after
`gh config set git_protocol ssh`. `gh auth login` asks for the protocol too.
If a push over https asks for a password, run `gh auth setup-git` once.

`-p` on `clone`, `remote add`, `remote set-url` and `submodule add` gives an
ssh URL for that one command. In hub 2.14 it had no effect when
`hub.protocol` was `https`.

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

gh also chooses the repository they work on. The original took the project:
`upstream`, then `github`, then `origin`. gh takes the repository you chose
with `gh repo set-default`. In a clone that has a fork and its parent among
the remotes, gh stops on a terminal until you have run that command once.
`-R OWNER/REPO` names a repository for one command. hub's own commands, such
as `pull-request` and `browse`, still go by the project.

Their options and output are gh's. Some options you remember are spelled
differently. The `--format` placeholders are gone, and gh's `--json` and
`--jq` replace them. The lists print gh's table, and columns separated by
tabs in a pipe, where the original printed `#N  TITLE` lines. A script that
read the old output needs `--json`.

These are the differences you are most likely to meet:

| Original hub | gh |
|---|---|
| `pr show` (opened the browser) | `pr view --web` |
| `pr list -h BRANCH -b BASE` | `pr list -H BRANCH -B BASE` |
| `pr checkout 42 BRANCH` | `pr checkout 42 -b BRANCH` |
| `issue -c USER`, `-M MILESTONE` | `issue list -A USER`, `-m MILESTONE` |
| `issue create -m 'Title'` | `issue create -t 'Title' -b 'Body'`. gh's `-m` is the milestone. |
| `issue update 42 -s closed` | `issue close 42` |
| `issue labels` | `gh label list` |
| `release` (printed the tags alone) | `release list --json tagName --jq '.[].tagName'` |
| `release show TAG` (printed the title and the notes) | `release view TAG`, which prints more. The notes alone: `--json body --jq .body`. |
| `release create -m 'Title' -a FILE TAG` | `release create TAG FILE -t 'Title' -n 'Notes'` |
| `gist show ID` | `gist view ID --raw`, which prints the description first |
| `gist create -c FILE` | `gist create FILE`, which prints the URL |
| `api --flat` | `api --jq EXPRESSION` |
| Lists showed every item | gh lists 30. Ask for more with `-L N`. |

Each command's manual has the full list: [pr](/reference/hub-pr#notes),
[issue](/reference/hub-issue#notes), [release](/reference/hub-release#notes),
[gist](/reference/hub-gist#notes), [api](/reference/hub-api#notes).

### `pull-request` asks instead of opening an editor

Without `-m` or `-F`, the original hub opened your editor. gh asks for the
title and the body in the terminal instead. `-e` still opens the editor, and
`--no-edit` still takes the message from the first commit. Where gh cannot
ask, as in a script, hub stops. Give `-m`, `-F` or `--no-edit` there.

The editor and what it starts with are gh's:

- gh opens the editor from `GH_EDITOR`, its `editor` setting, `GIT_EDITOR`,
  `VISUAL` or `EDITOR`. It does not read git's `core.editor`. To keep the
  editor git uses, run `gh config set editor "$(git var GIT_EDITOR)"` once.
- In the editor, the first line is the title and the rest is the body. The
  original took the first paragraph as the title and dropped comment lines.
- The original put the project's pull request template into the editor.
  gh's prompts offer the templates that the project has on GitHub. With
  `-e`, the editor opens without a template.

### `pull-request` options that mean something else

- `-l LABEL` takes labels that exist. The original created a missing label.
  gh stops with an error before it opens the pull request. Create the label
  first: `gh label create NAME`.
- `-h BRANCH` is a branch of the project. For a branch in your fork, write
  `-h LOGIN:BRANCH`. The original looked for `BRANCH` where your current
  branch is pushed.
- `-p` pushes a new branch to your fork when the repository has a remote
  for it. The original pushed it to the project's remote.

### `create` makes private repositories

The original hub created public repositories unless you passed `-p`. This
hub creates private ones unless you pass `--public`. `-p` is still accepted.

`create` now checks the remote first. When a remote named `origin` points
somewhere else, hub stops before it creates anything, and you pass
`--remote-name NAME`. The original created the repository anyway and printed
a warning.

When the repository exists on GitHub already, the original added the remote
for it. Here the command ends with gh's error. Add the remote yourself with
`git remote add origin`.

Without NAME, the repository is named after the project when a remote
points to GitHub, and after the directory otherwise. The original always took
the directory's name.

### `sync` cleans up squashed branches

The original deleted a local branch only when the default branch contained
its commits, so branches merged by squash or rebase stayed forever. This hub
also deletes a branch when GitHub merged its pull request and the pull
request's last commit is the one the branch points to.

The original also updated a branch without an upstream branch from the
remote's branch of the same name. This hub leaves such a branch alone. Set
the upstream branch once: `git branch -u origin/NAME`.

`sync` starts from a remote on GitHub. In a repository without one, name the
remote: `git sync origin`.

### `fork` does not fetch

`fork` adds the remote for your fork, as before, but does not fetch it. Run
`git fetch NAME` when you need the fork's branches.

### `ci-status` prints GitHub's verdict

`ci-status` prints one of `success`, `failure`, `error`, `pending` and
`no status`. The original also had `neutral`, `cancelled`, `timed_out` and
`action_required`. `-v` lists every check as its state, its name and its
URL, separated by tabs, without the original's marks and colors.

### Where a branch is pushed

The original found your branch on GitHub through the remote-tracking
branches and `push.default`. This hub goes by a short list of rules, which
[Repositories and remotes](./repositories#where-a-branch-is-pushed) has. The
difference shows in two cases:

- You pushed a branch to `origin` without `-u`, in a repository that also
  has a remote for your fork. `pull-request` and `compare` say that the
  branch is not pushed to the fork, and `browse` opens the project's front
  page. Push with `git push -u` once, or name the branch with `-h`.
- The branch tracks a branch of another name, as `push.default = upstream`
  allows. hub looks for a branch under its own name, so this one does not
  count as pushed. Name the branch yourself:
  `git pull-request -h [OWNER:]NAME`, `git compare NAME`.

### git aliases stay git's

The original expanded your git aliases first, so `alias.co = checkout`
reached hub. This hub passes an alias to git, which runs plain git. An alias
for one of hub's own commands, such as `alias.ci = ci-status`, fails there.
Write such an alias as a shell command:

```sh
git config --global alias.co '!hub checkout'
```

### Smaller differences

- With a file or directory here that is named like the repository,
  `git clone REPO` and `git clone OWNER/REPO` are git's. git clones the
  directory when it holds a repository, and fails when it does not. The
  original cloned from GitHub in the second case.
- `git clone OWNER/REPO` and `git remote add USER` do not ask GitHub whether
  the repository exists. A wrong name fails later, in git: at the clone, or
  at the first fetch from the remote. A renamed repository is cloned under
  the name you typed.
- `git checkout PULL-REQUEST-URL` runs `gh pr checkout`. A pull request from
  the default branch of a fork gets the local branch `OWNER/BRANCH`. The
  original named it `OWNER-BRANCH`.
- `git fetch --multiple A B` adds no remote when one of the names is not on
  GitHub. The original added the others first.
- `git delete` asks gh's question: type the repository's name to confirm,
  not `yes`. Without a terminal, pass `-y`.
- `git compare` on the default branch opens the page, which has nothing to
  compare. The original stopped.
- Tab completion offers hub's commands and the options of hub's own
  commands. It does not complete the pages of `browse`, such as `issues`,
  or the names of repositories and branches.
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
| `pull-request` from a fork that an organization owns | gh cannot name that branch. Open the pull request in the browser, for example from `git compare`. |
| `--format` and its `%` placeholders | gh's `--json FIELDS` with `--jq` or `--template`. |
| `--color` on `pr`, `issue` and `release` | gh colors its output on a terminal. `GH_FORCE_TTY=100%` keeps that output, with its colors, in a pipe. |
| `sync --color`, `ci-status --color` | Neither prints colors. |
| Gist URLs in `am` and `apply` | `gh gist clone ID`, then apply the file. |
| `ci-status -f FORMAT` | `ci-status -v`, or `gh pr checks`. |
| `checkout PULL-REQUEST-URL` with other options of git, such as `-q` or `-f` | With a URL, `checkout` takes `-b`, `--detach` and `--recurse-submodules`. |
| `browse` and `compare` inside the clone of a wiki | hub does not know wikis. Name the repository: `git browse OWNER/REPO wiki`. |
| `help -w COMMAND`, `help.format` and `--plain-text` for hub's manuals | `hub help hub-COMMAND` prints plain text, and `man hub-COMMAND` shows the man page. The manuals are also on this website. |
| A GitHub Enterprise host over plain http | hub and gh use https. |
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
