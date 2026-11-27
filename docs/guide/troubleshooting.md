---
title: Troubleshooting
description: The messages hub prints, what they mean and what to do about them.
---

# Troubleshooting

hub's own messages start with `hub COMMAND:` and say in parentheses what to
do. Anything else you see comes from git or gh. This page covers the messages
people meet most.

## First, look

Two commands answer most questions:

```sh
hub version                # which hub, git and gh are running
git --noop COMMAND ...     # what hub would run for this line
```

If `--noop` prints the line back unchanged, hub is leaving it to git.

## Setting up

### `git: 'pull-request' is not a git command`

git is running without hub. The alias is missing in this shell: see
[Make git run hub](./getting-started#make-git-run-hub), and open a new shell
after you add the line.

### `bash 5 or newer is required for hub's commands`

hub found an old bash first on your `PATH`, on macOS usually `/bin/bash`.
Install a current one (`brew install bash`) and put its directory before
`/bin`. Homebrew's formula does not have this problem.

### `git on PATH is hub itself`

hub was installed under the name `git`. Install it as `hub` and use the
alias instead.

### `this command needs the GitHub CLI, gh`

Install [gh](https://cli.github.com), then run `gh auth login`.

### `could not determine your GitHub login for HOST`

gh is not logged in to that host, or the token in your environment is not
valid. Run `gh auth login -h HOST`, and check with `gh auth status`.

## Finding the project

### `not in a git repository`

The command works on the current project, and you are not inside a
repository. Change into one, or name the project for this command:
`GH_REPO=OWNER/REPO git browse`.

### `no GitHub remote found (looked for upstream, github, origin)`

None of the repository's remotes points to a host gh is logged in to. Check
`git remote -v`. For a GitHub Enterprise host, log in to it once with
`gh auth login -h HOST`. To name the project yourself, set `GH_REPO`.

### `GH_REPO must be OWNER/REPO, HOST/OWNER/REPO or a repository URL`

`GH_REPO` is set to something else. `echo $GH_REPO` to see it, `unset
GH_REPO` to drop it.

## Pull requests

### `BRANCH is not pushed to REMOTE`

The branch, or its newest commits, are not on GitHub yet. Let hub push it
with `git pull-request -p`. If you know better, `-f` skips the check.

### `cannot tell where BRANCH pushes`

The repository has several remotes and none stands out as the branch's. Push
it once with `git push -u REMOTE BRANCH`, or name the head:
`git pull-request -h LOGIN:BRANCH`.
[Where a branch pushes](./repositories#where-a-branch-pushes) lists the
rules.

### `gh prompts for the title and body, which needs a terminal`

You ran `pull-request` without a message somewhere gh cannot ask questions:
in a script, or with prompts disabled. Give the message with `-m` or `-F`,
or use `--no-edit` to take it from the first commit.

### `a pull request for branch ... already exists`

That one is gh's, and it prints the existing pull request's URL. Open it with
`git pr view --web`.

## Remotes and forks

### `remote already exists: NAME`

`fork` and `create` add a remote, and a remote with that name is there
already, pointing somewhere else. Pick another name with `--remote-name`.

### `USER is not a remote, and HOST/USER/REPO does not exist`

`git fetch USER` looked for USER's copy of the project and found none. Check
the spelling. If their fork has another name, add it by hand:
`git remote add USER USER/OTHER-NAME`.

## sync

### `warning: BRANCH seems to contain unpushed commits`

The branch has commits its upstream lacks, so `sync` left it alone. Push it,
or ignore the warning.

### `warning: BRANCH was deleted on REMOTE, but is not merged into ...`

The branch is gone on GitHub, but hub could not confirm that its work was
merged: the branch has commits that were not part of the merged pull request,
the pull request was closed without merging, or gh could not be asked. If you
no longer need the branch, delete it yourself with `git branch -D BRANCH`.

### `the default branch of REMOTE is not known`

Run `git remote set-head REMOTE --auto` once.

## Browser and clipboard

### `no browser found` or `no clipboard tool found`

Set `GH_BROWSER` or `BROWSER`, or install one of `pbcopy`, `wl-copy` and
`xclip`. `-u` prints the URL instead.

## Deleting

### gh says it needs the `delete_repo` scope

gh does not ask for that permission at login. Grant it once:
`gh auth refresh -s delete_repo`.

## Still stuck

Check the command's manual, `hub help hub-COMMAND`, for what it accepts. If
hub does something it should not, [open an
issue](https://github.com/brc-dd/hub/issues) with the command line, the
output of `hub version`, and what `--noop` prints for it.
