# hub

Make git easier with GitHub.

hub adds the commands of the original [hub](https://github.com/mislav/hub) to
git. It is built on the [GitHub CLI](https://cli.github.com), gh. Add one
alias, and `git clone OWNER/REPO`, `git fork`, `git pull-request` and
`git sync` work. Every other git command runs unchanged.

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

hub talks to GitHub through gh. It uses gh's login and settings, and has no
token or configuration of its own. hub does not replace gh. It is a thin
layer of git habits on top of it: cloning by name, remotes for forks, pull
requests from the branch you are on, and branches kept in sync.

The alias is safe. hub acts only on its own commands and on what it adds to
a few of git's, mostly GitHub names and URLs. It passes any other command
line to git as you typed it.

## Install

hub runs on macOS and Linux. It needs bash 5, git 2.30 and gh 2.55, or newer
versions. If Homebrew's `hub` formula is installed, which is the original
hub, uninstall it first. The two formulas conflict.

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

Then log in with `gh auth login`, and add the alias to your shell's startup
file:

```sh
# ~/.zshrc, or ~/.bashrc (on macOS, ~/.bash_profile)
eval "$(hub alias -s)"

# ~/.config/fish/config.fish
status is-interactive; and hub alias -s fish | source
```

`hub alias` prints the line and the file for your shell. To install from a
clone instead, see
[Getting started](https://brc-dd.github.io/hub/guide/getting-started).

## Documentation

The documentation is at
**[brc-dd.github.io/hub](https://brc-dd.github.io/hub/)**:

- [Getting started](https://brc-dd.github.io/hub/guide/getting-started):
  install, log in, alias git to hub.
- [A tour of hub](https://brc-dd.github.io/hub/guide/tour): the commands,
  from a clone to a merged pull request.
- [Reference](https://brc-dd.github.io/hub/reference/hub): a manual for every
  command. The same manuals are in the terminal, as `hub help hub-clone` and
  `man hub-clone`. `hub help clone` shows git's own manual.
- [Coming from the original hub](https://brc-dd.github.io/hub/guide/coming-from-hub):
  what works as before and what changed.

[CHANGELOG.md](CHANGELOG.md) lists the changes in each release, and
[Working on hub](https://brc-dd.github.io/hub/guide/development) is for
contributors.

## Credits

Chris Wanstrath started the original hub, and Mislav Marohnić maintained it
with many contributors. They designed these commands. hub is MIT licensed.
See [LICENSE](LICENSE).
