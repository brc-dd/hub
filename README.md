# hub

git, with GitHub's commands.

hub brings back the commands of the original
[hub](https://github.com/mislav/hub), on top of the official
[GitHub CLI](https://cli.github.com). With one alias, `git clone OWNER/REPO`,
`git fork`, `git pull-request` and `git sync` work, and every other git
command runs unchanged.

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

gh does the work on GitHub, so hub uses its login and settings and has no
token or configuration of its own. When hub cannot tell what a command line
means, it stops with a message or hands the line to git as typed.

## Install

```sh
brew tap brc-dd/hub https://github.com/brc-dd/hub
brew install brc-dd/hub/hub
```

Then log in with `gh auth login`, and add the alias to your shell's startup
file. `hub alias` prints the line for your shell:

```sh
eval "$(hub alias -s)"          # ~/.zshrc or ~/.bashrc
hub alias -s fish | source      # ~/.config/fish/config.fish
```

hub runs on macOS and Linux and needs bash 5, git 2.30 and gh 2.55, or newer.
The formula conflicts with Homebrew's own `hub`, the original: uninstall that
one first. To install from a clone instead, see
[Getting started](https://brc-dd.github.io/hub/guide/getting-started).

## Documentation

The documentation is at
**[brc-dd.github.io/hub](https://brc-dd.github.io/hub/)**:

- [Getting started](https://brc-dd.github.io/hub/guide/getting-started):
  install, log in, make git run hub.
- [A tour of hub](https://brc-dd.github.io/hub/guide/tour): the commands,
  from a clone to a merged pull request.
- [Reference](https://brc-dd.github.io/hub/reference/hub): a manual for every
  command. The same manuals are in the terminal, as `hub help hub-clone` and
  `man hub-clone`.
- [Coming from the original hub](https://brc-dd.github.io/hub/guide/coming-from-hub):
  what works as before and what changed.

[CHANGELOG.md](CHANGELOG.md) lists the changes in each release, and
[Working on hub](https://brc-dd.github.io/hub/guide/development) is for
contributors.

## Credits

Mislav Marohnić and the contributors of the original hub designed these
commands. The GitHub CLI does the work underneath. hub is MIT licensed: see
[LICENSE](LICENSE).
