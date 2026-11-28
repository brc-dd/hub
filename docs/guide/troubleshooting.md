---
title: Troubleshooting
description: The messages hub prints, what they mean and what to do about them.
---

# Troubleshooting

hub's own messages start with `hub:` or `hub COMMAND:`, and most say in
parentheses what to do. Anything else you see comes from git or gh. This page
covers the most common ones.

## Start with these two commands

```sh
hub version                # which hub, git and gh are running
git --noop COMMAND ...     # what hub would run for this command line
```

If `--noop` prints the command line back unchanged, hub passes it to git.
[How hub works](./how-it-works#see-what-hub-would-run) explains `--noop`.

## Setting up

### `git: 'pull-request' is not a git command`

git is running without hub. The alias is missing in this shell. See
[Alias git to hub](./getting-started#alias-git-to-hub), and open a new shell
after you add the line.

### `bash 5 or newer is required for hub's commands`

hub found an old bash first on your `PATH`, on macOS usually `/bin/bash`.
Install a current one (`brew install bash`) and put its directory before
`/bin`. hub's Homebrew formula does not have this problem.

### `git on PATH is hub itself`

hub was installed under the name `git`. Install it as `hub` and use the alias
instead.

### `this command needs the GitHub CLI, gh`

Install [gh](https://cli.github.com), then run `gh auth login`.

### `could not determine your GitHub login for HOST`

gh is not logged in to that host, or the token in your environment is not
valid. Run `gh auth login -h HOST`, and check with `gh auth status`.

## Finding the project

### `not in a git repository`

The command works on the project, and you are not inside a repository. Change
into one, or name the project for this command:
`GH_REPO=OWNER/REPO git browse`.

### `no GitHub remote found (looked for upstream, github, origin)`

None of the repository's remotes points to a host gh is logged in to. Check
`git remote -v`. For a GitHub Enterprise host, log in to it once with
`gh auth login -h HOST`. To name the project yourself, set `GH_REPO`.

### `please run gh repo set-default`

This message is gh's. You see it when you run `gh` yourself in a terminal,
in a clone of a fork or in a clone that has a fork among its remotes. gh
wants to know whether to work on the fork or on its parent. Through hub you
do not need it: `git pr`, `git issue` and `git release` work on
[the project](./repositories#the-project).

### `GH_REPO must be OWNER/REPO, HOST/OWNER/REPO or a repository URL`

`GH_REPO` is set to something else. Run `echo $GH_REPO` to see the value, and
`unset GH_REPO` to remove it.

## Pull requests

### `BRANCH is not pushed to REMOTE`

The branch, or its newest commits, are not on that remote as far as your
repository knows. hub looks at the remote-tracking branch, so a branch that
was pushed from another clone needs `git fetch REMOTE` first. Otherwise let
hub push it with `git pull-request -p`.

If you pushed the branch to another remote, tell hub once with
`git push -u REMOTE BRANCH`, or name the branch for this pull request:
`git pull-request -h OWNER:BRANCH`. `-f` skips the check, but hub still
names the branch on REMOTE.

### `cannot tell where BRANCH pushes`

hub found no remote for the branch. One of these is the reason:

- the repository has several remotes, and none stands out as the branch's
- `branch.BRANCH.pushRemote` or `remote.pushDefault` holds a URL or another
  word that is not a remote's name. Correct or unset it. Pushing with `-u`
  does not help here.
- hub could not read your login from gh, so it cannot tell your fork from
  the project. Check `gh auth status`.

In the first and the last case, push once with `git push -u REMOTE BRANCH`.
In every case you can name the branch yourself:
`git pull-request -h LOGIN:BRANCH`.
[Where a branch is pushed](./repositories#where-a-branch-is-pushed) lists the
rules.

### `the editor for the message needs a terminal`

You ran `pull-request` or `issue create` without a message somewhere no
editor can open, such as a script. Give the message with `-m` or `-F`. For
`pull-request`, `--no-edit` takes it from the first commit instead.

When the message says that the editor is off, gh's prompts are disabled, and
gh needs them to open the editor. Unset `GH_PROMPT_DISABLED`, or run
`gh config set prompt enabled`.

### `a pull request for branch ... already exists`

This message comes from gh. gh also prints the existing pull request's URL.
Open it with `git pr view --web`.

## Remotes and forks

### `remote already exists: NAME`

`fork` and `create` add a remote, and a remote with that name is there
already, pointing somewhere else. Pick another name with `--remote-name`.
A remote that points at the fork, or at the repository `create` is about to
make, is kept. So `git create` works after `git init -g`.

### `OWNER/REPO exists already and is public`

`create` found a repository of that name on GitHub. It adds the remote for
an existing repository only when the repository is what it would have
created, and a new one is private unless you say otherwise. Pass `--public`
to take the existing repository, or give another name:
`git create OTHER-NAME`.

### `USER is not a remote, and HOST/USER/REPO does not exist`

`git fetch USER` looked for USER's copy of the project and found none. Check
the spelling. If their fork has another name, add it by hand:
`git remote add USER USER/OTHER-NAME`.

## sync

### `warning: BRANCH seems to contain unpushed commits`

The branch has commits that its upstream branch lacks, so `sync` left it
alone. Push it, or ignore the warning.

### `warning: BRANCH was deleted on REMOTE, but is not merged into ...`

The branch is gone on GitHub, but hub could not confirm that its work was
merged. One of these is the reason:

- the branch has commits that were not part of the merged pull request
- the pull request was closed without merging
- hub could not ask gh

If you no longer need the branch, delete it yourself with
`git branch -D BRANCH`.

### `the default branch of REMOTE is not known`

Run `git remote set-head REMOTE --auto` once.

## Browser and clipboard

### `no browser found` or `no clipboard tool found`

For `no browser found`, set `GH_BROWSER` or `BROWSER`. For
`no clipboard tool found`, install `pbcopy`, `wl-copy` or `xclip`. In both
cases `-u` prints the URL instead.

## Deleting

### gh says it needs the `delete_repo` scope

gh does not ask for that permission at login. Grant it once with
`gh auth refresh -s delete_repo`.

## Still stuck

Check the command's manual, `hub help hub-COMMAND`, for what it accepts. If
hub does something it should not, [open an
issue](https://github.com/brc-dd/hub/issues) with the command line, the
output of `hub version`, and what `--noop` prints for it.
