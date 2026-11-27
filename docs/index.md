---
layout: home
title: hub
titleTemplate: Use git with GitHub's commands

hero:
  name: hub
  text: git, with GitHub's commands
  tagline: The commands of the original hub, on top of the GitHub CLI.
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started
    - theme: alt
      text: Take the tour
      link: /guide/tour
    - theme: alt
      text: Commands
      link: /reference/hub

features:
  - title: Runs as git
    details: With one alias, git clone OWNER/REPO, git pull-request and git sync work, and every other git command runs unchanged.
  - title: Built on gh
    details: The GitHub CLI does the work on GitHub. hub uses its login, hosts and settings, and keeps no token or configuration of its own.
  - title: Familiar
    details: The commands and options people know from the original hub, with a manual for each one, in the terminal and as man pages.
  - title: Careful
    details: When hub cannot tell what a command line means, it stops with a message or hands the line to git as typed. It never guesses.
---

## A quick look

```sh
eval "$(hub alias -s)"            # git now runs hub

git clone rails/rails             # git clone https://github.com/rails/rails.git
git fork                          # fork it on GitHub, add your fork as a remote
git checkout -b fix-typo          # plain git
git pull-request -p               # push the branch, open a pull request
git ci-status                     # success, failure or pending
git sync                          # update local branches, delete merged ones
git browse -- issues              # open the project's issues in the browser
```

Put `--noop` first to see what a command would run, without running it:

```sh
hub --noop clone rails/rails
# git clone https://github.com/rails/rails.git
```

## Install

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

hub needs bash 5, git 2.30 and the [GitHub CLI](https://cli.github.com) 2.55
or newer, on macOS or Linux. [Getting started](/guide/getting-started) has the
details, the alias for each shell and the other way to install.
