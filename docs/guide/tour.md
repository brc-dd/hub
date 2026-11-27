---
title: A tour of hub
description: hub's commands in the order you meet them, from cloning a project to cleaning up after a merged pull request.
---

# A tour of hub

This page walks through a contribution to someone else's project, start to
finish, and then through the commands a maintainer uses. It assumes
[`git` runs hub](./getting-started#make-git-run-hub). A comment under a
command shows what hub runs for it.

In the examples, `LOGIN` is your GitHub login.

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

git's options still work, anywhere on the line: `git clone --depth 1
rails/rails`. To get ssh URLs instead of https, see
[Configuration](./configuration#https-or-ssh).

## Fork it

Inside the clone:

```sh
git fork
# new remote: LOGIN
```

hub forks the project on GitHub and adds your fork as a remote named after
you. If you forked it before, the existing fork is used.

If you would rather follow GitHub's own naming, where your fork is `origin`
and the project is `upstream`, ask for it:

```sh
git fork --remote-name origin
# renamed remote: origin to upstream
# new remote: origin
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

`-p` pushes the branch to your fork first. gh then asks for the title and the
body, and prints the pull request's URL. To skip the questions, give the
message yourself. Its first paragraph is the title and the rest is the body:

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

## Watch the checks

```sh
git ci-status
# pending
```

One word for the current commit: `success`, `failure`, `error`, `pending` or
`no status`. The exit status follows it, which makes it useful in scripts.
`-v` lists every check with its URL:

```sh
git ci-status -v
```

## See it in the browser

```sh
git browse                # the repository, at your branch
git browse -- issues      # the project's issues
git browse -- pulls       # its pull requests
git compare               # what your branch changes, as a compare page
```

Add `-u` to print the URL instead of opening it, or `-c` to copy it.

## Clean up after the merge

Once the pull request is merged and its branch deleted on GitHub:

```sh
git sync
# Deleted branch fix-typo (was 5d6e7f8).
# Updated branch main (was 1a2b3c4).
```

`git sync` fetches, fast-forwards the local branches that are behind, and
deletes the ones whose work was merged, also when the pull request was
squashed or rebased. It never throws away commits you have not pushed: such
branches are left alone, with a warning.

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

Several at once work too: `git fetch alice,bob`.

Bring the changes into your branch, whichever way suits the case:

```sh
git merge https://github.com/rails/rails/pull/42         # merge it, with GitHub's merge message
git am -3 https://github.com/rails/rails/pull/42         # apply its commits
git cherry-pick https://github.com/alice/rails/commit/a319d88   # take one commit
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

## Look before you leap

Put `--noop` first, and hub prints the git and gh commands that would change
something instead of running them:

```sh
git --noop pull-request -p -m 'Fix a typo in the guides'
# git push --set-upstream -- LOGIN HEAD:refs/heads/fix-typo
# gh pr create --repo github.com/rails/rails --head LOGIN:fix-typo --title Fix\ a\ typo\ in\ the\ guides --body ''
```

## Where to go from here

- [How hub works](./how-it-works): which command lines hub touches, and which
  it leaves to git.
- [Repositories and remotes](./repositories): how hub finds the project, your
  fork and the default branch.
- [The reference](/reference/hub): every command and option.
