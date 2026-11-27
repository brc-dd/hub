# shellcheck shell=bash
# NAME
#     hub-release - List, view and create releases
#
# SYNOPSIS
#     hub release [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-RELEASE-ARGS...]
#
# DESCRIPTION
#     Runs `gh release`. The options and the output are gh's: see `gh release
#     --help`. hub changes two things for the original hub's users: `show` is
#     gh's `view`, and without a subcommand hub runs `list`.
#
#     gh picks the repository: `-R`, else `GH_REPO`, else the current one.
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
#     `-h` or `--help` before the subcommand prints this manual; after it, gh's
#     help.
#
#     Options of the original hub that differ in gh:
#
#         release -d                    gh release list (drafts are listed;
#                                       --exclude-drafts hides them)
#         release -p                    gh release list --exclude-pre-releases
#         release -f FORMAT             --json FIELDS with --jq or --template
#         release show --show-downloads gh release view TAG --json assets
#         release create|edit -a FILE   gh release create TAG FILE..., or
#                                       gh release upload TAG FILE...
#         release create|edit -m MSG    --title TITLE --notes TEXT
#         release create|edit -F FILE   --notes-file FILE, with --title TITLE
#         release create|edit -t TARGET --target TARGET (gh's -t is the title)
#         release create -o             gh release view TAG -w afterwards
#         release download TAG -i GLOB  gh release download TAG -p GLOB
#
# SEE ALSO
#     hub(1), gh-release(1)

hub_cmd_release() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh release "${HUB_ARGS[@]}"
}
