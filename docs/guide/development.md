---
title: Working on hub
description: The layout of the source, the checks, the tests, the manuals and the release.
---

# Working on hub

hub is a little over 4,000 lines of bash, two fifths of them manuals, with a
test for nearly every sentence in those manuals. This page is for people who want to
change it.

## The idea

Three rules shape the code:

- **Ask git, never model it.** Where a branch pushes, whether it is merged,
  what an option means: git answers, and hub does not keep a copy of git's
  rules. The same goes for gh and GitHub.
- **When unsure, stop or pass it on.** A command line hub cannot read with
  certainty goes to git as typed. When hub cannot be sure that an action is
  what you asked for, it does not act. It prints one sentence that says what
  to do instead.
- **gh does GitHub.** hub has no API client, token or configuration.

## Layout

```text
bin/hub              the dispatcher, and hub's own manual in its header
lib/hub/core.sh      shared helpers, hub::name
lib/hub/cmd/NAME.sh  one file per command: its manual, then hub_cmd_NAME
completions/         bash, zsh and fish
script/              man, bump, release, update-formula, stable-tag
test/                bats tests, one file per command, and the stubs
docs/                this website
Formula/hub.rb       the Homebrew formula; the repository is its own tap
```

`bin/hub` decides in a few lines whether a command line is hub's. If not, it
runs git with the line untouched, and nothing else is loaded. If so, it runs
git with the global options and a one-off alias that starts hub again, so
that git itself applies `-C`, `-c`, `--git-dir` and the rest. The second run
loads `core.sh` and the command's file and calls `hub_cmd_NAME`.

## Checks

You need bash 5, git, jq, [bats](https://github.com/bats-core/bats-core),
[ShellCheck](https://www.shellcheck.net) and
[shfmt](https://github.com/mvdan/sh). CI pins the versions in
`.github/workflows/ci.yml`. `make lint` also runs
[actionlint](https://github.com/rhysd/actionlint) on the workflows when it is
installed.

```sh
make check        # everything below, then the formula script's self-test
make lint         # shellcheck, lines within 100 columns, actionlint
make fmt-check    # shfmt -d; make fmt rewrites
make test         # bats test
```

One file or one test at a time:

```sh
bats test/sync.bats
bats -f 'squash' test/sync.bats
```

## Tests

The tests run hub for real, against real git repositories, and assert what
changed. Nothing touches the network:

- Each test gets its own directory, `HOME`, git configuration and gh
  configuration.
- GitHub is a set of local bare repositories. Stubs for `ssh` and for git's
  https helper serve them, so remote URLs look like the real thing.
- `gh` is a stub that logs every call and replays the answer a test
  registered with `stub_gh`. An unexpected call fails.
- The browser and the clipboard are stubs that record what they were given.

`test/test_helper.bash` has the fixtures (`make_repo`, `serve_github`,
`clone_served`, `stub_gh`) and the assertions. A new test reads like the ones
around it:

```bash
@test "hub sync deletes a branch that was merged and deleted on the remote" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  ...
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch topic (was $(short "$was"))."
}
```

## Manuals

A command's manual is the comment at the top of its file. `hub help` prints
it, `script/man` renders it as a man page, and this website's reference pages
are rendered from it too. There is no second copy.

The layout is that of a man page:

```text
# NAME
#     hub-thing - Do a thing
#
# SYNOPSIS
#     hub thing [-x] ARG
#
# DESCRIPTION
#     Text, indented by four spaces. `code` is the only markup.
#
# OPTIONS
#     -x, --extra
#         A term, with its description indented by eight right below it.
#
# EXAMPLES
#     A sentence, then a literal block after a blank line:
#
#         $ hub thing a
#         > what hub runs
#
# SEE ALSO
#     hub(1), git-fetch(1)
```

Keep lines within 80 columns. The tests check the layout, that every option
in a manual is offered by the completions, and that usage errors print the
SYNOPSIS. `test/manuals.bats` runs the examples that show commands: after a
`$ hub ...` line, hub must run the commands on the `>` lines. Those examples
cannot drift from what hub does.

```sh
make man                          # share/man/man1/*.1
man share/man/man1/hub-sync.1
script/man --markdown hub-sync    # what the website shows
```

## Adding a command

1. Write `lib/hub/cmd/NAME.sh`: the manual, then `hub_cmd_NAME`. Private
   helpers are `_hub_NAME_*`.
2. List the command in `bin/hub`'s manual, under COMMANDS.
3. Add it to the three completion files.
4. Write `test/NAME.bats`.
5. Run `make check`. The tests for the manuals and the completions fail
   until the lists agree.

## The website

```sh
cd docs
pnpm install
pnpm dev          # a local server with live reload
pnpm build        # what GitHub Pages serves; fails on a dead link
```

The pages under `guide/` are Markdown. The pages under `reference/` are
generated at build time from the manuals. The Pages workflow builds and
publishes the site on every push to `main` that changes it.

## Releasing

```sh
script/release 1.2.3
```

It checks that the release can be made, runs `make check`, moves the notes
under "Unreleased" in `CHANGELOG.md` to the new version, commits, tags and
pushes. The Release workflow then publishes the GitHub release and points
`Formula/hub.rb` at it. `script/release -n 1.2.3` shows what would happen.

Notes for the next release go under "Unreleased" in `CHANGELOG.md`, in the
same commit as the change.

## Workflows

The actions that the workflows use are pinned in
`.github/workflows/actions.lock`. After changing a workflow, run
`gh actions-lock` (the `github/gh-actions-lock` extension) and commit the
file; CI verifies it.
