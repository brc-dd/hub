# shellcheck shell=bash
# NAME
#     hub-release - List, view and create releases
#
# SYNOPSIS
#     hub release [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-RELEASE-ARGS...]
#
# DESCRIPTION
#     Runs `gh release` with your arguments. hub changes two things: `show`
#     becomes gh's `view`, and without a subcommand hub runs `list`.
#     Everything else is gh's: the subcommands, their options and the output.
#     See `gh release --help`.
#
#     gh works on the repository that `-R` names, else on the one in
#     `GH_REPO`, else on the current repository.
#
# EXAMPLES
#     The latest releases:
#
#         $ hub release -L 5
#         > gh release list -L 5
#
#     Read the notes of one release:
#
#         $ hub release show v2.0.0
#         > gh release view v2.0.0
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     What differs from the original hub:
#
#         release                       listed every published release; gh
#                                       stops at 30 (-L N for more) and lists
#                                       drafts too (--exclude-drafts hides
#                                       them)
#         release -d                    gh release list
#         release -p                    gh release list --exclude-pre-releases
#         release -f FORMAT             --json FIELDS with --jq or --template
#         release show --show-downloads gh release view TAG --json assets
#         release create|edit -a FILE   gh release create TAG FILE..., or
#                                       gh release upload TAG FILE...
#         release create|edit -m MSG    --title TITLE --notes TEXT
#         release create|edit -F FILE   --notes-file FILE, with --title TITLE
#         release create|edit -t TARGET --target TARGET (gh's -t is the title)
#         release create -e             not supported; without --notes, gh
#                                       asks in a terminal
#         release create -o             gh release view TAG -w afterward
#         release create -c             not supported; gh prints the URL
#         release edit TAG              opened the editor; with gh, give
#                                       --title, --notes or --notes-file
#         release edit -d, -p           --draft, --prerelease (gh release edit
#                                       has no short forms)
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
  hub::exec_gh release "${HUB_ARGS[@]}"
}
