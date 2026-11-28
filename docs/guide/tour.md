---
title: A tour of hub
description: hub's commands in the order you meet them, from cloning a project to cleaning up after a merged pull request.
---

# A tour of hub

This page follows one contribution to someone else's project from start to
finish. Then it shows the commands a maintainer uses. The examples assume
that you have [aliased `git` to hub](./getting-started#alias-git-to-hub).

A comment line under a command shows what hub runs for it. `LOGIN` stands for
your GitHub login.

## Clone a project

Name the repository instead of typing its URL:

```sh
git clone rails/rails
# git clone https://github.com/rails/rails.git
```

A name without an owner is one of your own repositories:

```sh
git clone dotfiles
# git clone https://github.com/LOGIN/dotfiles.git
```

git's options still work, anywhere on the command line, as in
`git clone --depth 1 rails/rails`. To get ssh URLs instead of https, see
[Configuration](./configuration#https-or-ssh).

## See what a command would run

Put `--noop` before any command, and hub prints the git and gh commands that
would change something instead of running them:

```sh
git --noop fork
# gh api --hostname github.com --method POST repos/rails/rails/forks --jq .full_name
# git remote add -- LOGIN https://github.com/LOGIN/rails.git
```

It is a good way to find out what a command does before you trust it.
[How hub works](./how-it-works#see-what-hub-would-run) has more.

## Fork it

hub calls the repository you contribute to the project. Here it is
rails/rails. Inside the clone:

```sh
git fork
```

```text
new remote: LOGIN
```

hub forks the project on GitHub and adds your fork as a remote named after
you. If you forked it before, the existing fork is used.

If you would rather follow GitHub's own naming, where your fork is `origin`
and the project is `upstream`, ask for it:

```sh
git fork --remote-name origin
```

```text
renamed remote: origin to upstream
new remote: origin
```

## Open a pull request

Work on a branch as usual:

```sh
git checkout -b fix-typo
git commit -am 'Fix a typo in the guides'
```

Then push the branch and open the pull request in one step:

```sh
git pull-request -p
```

`-p` pushes the branch to your fork first. Then your editor opens with the
commit message in it. The first line is the title and the rest is the body.
Save and close, and hub prints the pull request's URL.

To skip the editor, give the message yourself. Each `-m` is one paragraph.
The first paragraph is the title, and the rest is the body:

```sh
git pull-request -p -m 'Fix a typo in the guides' -m 'The Getting Started guide said "teh".'
```

Some options you will want sooner or later:

| Option | What it does |
|---|---|
| `-b BRANCH` | Merge into BRANCH instead of the default branch. |
| `-d` | Open the pull request as a draft. |
| `-r alice,bob` | Ask for reviews. |
| `-o` | Open the new pull request in the browser. |
| `--no-edit` | Take the title and body from the branch's first commit. |

[hub pull-request](/reference/hub-pull-request) lists the rest.

## Check the CI status

```sh
git ci-status
```

```text
pending
```

`git ci-status` prints the status of the current commit: `success`,
`failure`, `error`, `pending` or `no status`. The exit status matches it, so
you can use the command in scripts. `git ci-status -v` lists every check with
its URL.

## See it in the browser

```sh
git browse                # the repository, at your branch
git browse -- issues      # the project's issues
git browse -- pulls       # its pull requests
git compare               # what your branch changes, as a compare page
```

`--` stands where a repository name would go, and means the project. Add `-u`
to print the URL instead of opening it, or `-c` to copy it.

## Clean up after the merge

Once the pull request is merged and its branch deleted on GitHub:

```sh
git sync
```

```text
Updated branch main (was 1a2b3c4).
Deleted branch fix-typo (was 5d6e7f8).
```

`git sync` fetches. It fast-forwards the local branches that are behind. It
deletes the branches whose work was merged, even when the pull request was
squashed or rebased. It never throws away commits that you have not pushed.
It leaves those branches alone and prints a warning. When the branch you are
on is deleted, you end up on the default branch.

## Review someone's work

The other side of the workflow. Check out a pull request by its URL, or by
its number:

```sh
git checkout https://github.com/rails/rails/pull/42
git pr checkout 42
```

Fetch a contributor's fork without setting up the remote first:

```sh
git fetch alice
# git remote add alice https://github.com/alice/rails.git
# git fetch alice
```

You can fetch from several users in one command: `git fetch alice,bob`.

Then bring the changes into your branch. Pick one:

```sh
# Merge the pull request, with the message GitHub's merge button writes
git merge https://github.com/rails/rails/pull/42

# Apply its commits on top of your branch
git am -3 https://github.com/rails/rails/pull/42

# Take one commit
git cherry-pick https://github.com/alice/rails/commit/a319d88
```

## Start a project of your own

```sh
git init
git add .
git commit -m 'And so, it begins.'
git create --push
```

`git create` makes a private repository on GitHub named after the directory,
and adds it as `origin`. `--push` pushes your branch there. Add `--public` for
a public repository.

## Next

- [How hub works](./how-it-works): which command lines hub acts on, and which
  it passes to git.
- [Repositories and remotes](./repositories): how hub finds the project, your
  fork and the default branch.
- [Reference](/reference/hub): every command and option.
