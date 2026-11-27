---
layout: home
title: hub
titleTemplate: Make git easier with GitHub

hero:
  name: hub
  text: Make git easier with GitHub
  tagline: The commands of the original hub, on top of the GitHub CLI.
  actions:
    - theme: brand
      text: Get started
      link: /guide/getting-started
    - theme: alt
      text: Take the tour
      link: /guide/tour
    - theme: alt
      text: Reference
      link: /reference/hub

features:
  - title: One alias
    details: Alias git to hub. Then git takes clone OWNER/REPO, fork, pull-request, sync and the rest of hub's commands, and every other git command runs unchanged.
  - title: Built on gh
    details: hub talks to GitHub through the GitHub CLI, gh. It uses gh's login and settings and keeps none of its own. It does not replace gh. It is a thin layer of git habits on top of it.
  - title: The commands you know
    details: The commands and options of the original hub, with a manual for each one, in the terminal and as man pages.
  - title: Safe to alias
    details: hub acts only on its own commands and on what it adds to a few of git's, mostly GitHub names and URLs. It passes any other command line to git as you typed it.
---

## A quick look

```sh
eval "$(hub alias -s)"            # git now runs hub

git clone rails/rails             # git clone https://github.com/rails/rails.git
cd rails
git fork                          # fork it on GitHub, add your fork as a remote
git checkout -b fix-typo          # plain git
git pull-request -p               # push the branch, open a pull request
git ci-status                     # success, failure or pending
git sync                          # update local branches, delete merged ones
git browse -- issues              # open the project's issues in the browser
```

## Install

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

These pages describe the next release. Until it is out, Homebrew installs
0.3.0, which lacks the man pages and the newest commands.

hub needs bash 5, git 2.30 and the [GitHub CLI](https://cli.github.com) 2.55,
or newer versions, on macOS or Linux.
[Getting started](/guide/getting-started) has the details, the alias for each
shell, and how to install from a clone.
