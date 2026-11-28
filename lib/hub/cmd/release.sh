# shellcheck shell=bash
# NAME
#     hub-release - List, view and create releases
#
# SYNOPSIS
#     hub release [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-RELEASE-ARGS...]
#
# DESCRIPTION
#     Runs `gh release` with your arguments. hub changes three things. `show`
#     becomes gh's `view`. Without a subcommand hub runs `list`. And gh works
#     on the project: hub names it to gh in `GH_REPO`. Everything else is
#     gh's: the subcommands, their options and the output. See `gh release
#     --help`.
#
#     For another repository, name it with `-R`, or set `GH_REPO` yourself.
#     Outside a project hub adds nothing, and gh decides. hub-pr(1) says how
#     this differs from gh on its own.
#
# EXAMPLES
#     The project's latest releases:
#
#         $ hub release -L 5
#         > GH_REPO=github.com/rails/rails gh release list -L 5
#
#     Read the notes of one release:
#
#         $ hub release show v2.0.0
#         > GH_REPO=github.com/rails/rails gh release view v2.0.0
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     What differs from the original hub:
#
#         release                       printed the tag of every published
#                                       release; gh prints a table, stops at
#                                       30 (-L N for more) and lists drafts
#                                       too (--exclude-drafts hides them).
#                                       The tags alone: gh release list
#                                       --json tagName --jq '.[].tagName'
#         release -d                    gh release list
#         release -p                    gh release list --exclude-pre-releases
#         release -f FORMAT             --json FIELDS with --jq or --template
#         release --color               not supported; GH_FORCE_TTY=100% keeps
#                                       gh's terminal output in a pipe
#         release show TAG              printed the title and the notes; gh
#                                       prints more. The notes alone: gh
#                                       release view TAG --json body
#                                       --jq .body
#         release show                  was an error; gh shows the latest
#                                       release
#         release show --show-downloads gh release view TAG --json assets
#         release create|edit -a FILE   gh release create TAG FILE..., or
#                                       gh release upload TAG FILE...
#         release create|edit -m MSG    --title TITLE --notes TEXT
#         release create|edit -F FILE   --notes-file FILE, with --title TITLE
#         release create|edit -t TARGET --target TARGET (gh's -t is the title)
#         release create -e             not supported; without --notes, gh
#                                       asks in a terminal
#         release create TAG            opened the editor without -m or -F;
#                                       gh asks in a terminal, and without
#                                       one publishes with no title or notes
#         release create -o             gh release view TAG -w afterward
#         release create -c             not supported; gh prints the URL
#         release edit TAG              opened the editor; with gh, give
#                                       --title, --notes or --notes-file
#         release edit -d, -p           --draft, --prerelease (gh release edit
#                                       has no short forms)
#         release edit -a FILE          replaced an asset of that name; gh
#                                       release upload TAG FILE --clobber
#         release download TAG -i GLOB  gh release download TAG -p GLOB
#         release delete TAG            gh asks first; -y skips the question
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`.
#
# SEE ALSO
#     hub(1), gh-release(1)

hub_cmd_release() {
  hub::gh_subcommand "$@" || hub::usage
  hub::gh_project "${HUB_ARGS[@]}"
  hub::exec_gh release "${HUB_ARGS[@]}"
}
