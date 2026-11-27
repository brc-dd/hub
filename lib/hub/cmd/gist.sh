# shellcheck shell=bash
# NAME
#     hub-gist - List, view and create gists
#
# SYNOPSIS
#     hub gist [SUBCOMMAND] [GH-GIST-ARGS...]
#
# DESCRIPTION
#     Runs `gh gist`. The options and the output are gh's: see `gh gist --help`.
#     hub changes two things for the original hub's users: `show` is gh's
#     `view`, and without a subcommand hub runs `list`.
#
# EXAMPLES
#     Your latest gists:
#
#         $ hub gist -L 5
#         > gh gist list -L 5
#
#     Print a file of a gist:
#
#         $ hub gist show 8f3c4e2 --raw -f notes.md
#         > gh gist view 8f3c4e2 --raw -f notes.md
#
#     Share a log:
#
#         $ hub gist create build.log
#         > gh gist create build.log
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual; after it, gh's
#     help. gh picks the host: `GH_HOST`, else the one host it is logged in to,
#     else github.com.
#
#     Options of the original hub that differ in gh:
#
#         gist create --public FILE   the same; -p is --public too
#         gist create                 the same: without FILEs, gh reads
#                                     standard input
#         gist create -o              gh gist create -w
#         gist create -c              not supported; gh prints the URL
#         gist show ID                gh gist view ID --raw
#         gist show ID FILE           gh gist view ID --raw -f FILE
#
# SEE ALSO
#     hub(1), gh-gist(1)

hub_cmd_gist() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh gist "${HUB_ARGS[@]}"
}
