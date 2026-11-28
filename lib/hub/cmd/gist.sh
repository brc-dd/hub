# shellcheck shell=bash
# NAME
#     hub-gist - List, view and create gists
#
# SYNOPSIS
#     hub gist [SUBCOMMAND] [GH-GIST-ARGS...]
#
# DESCRIPTION
#     Runs `gh gist` with your arguments. hub changes two things: `show`
#     becomes gh's `view`, and without a subcommand hub runs `list`.
#     Everything else is gh's: the subcommands, their options and the output.
#     See `gh gist --help`.
#
#     gh uses the host in `GH_HOST`, else the one host it is logged in to,
#     else github.com.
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
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     `gist create` works as it did in the original hub: with `--public`,
#     with several FILEs, and from standard input when there is no FILE.
#     What differs:
#
#         gist                  printed the usage; hub now runs list
#         gist create -o        gh gist create -w
#         gist create -c        not supported; gh prints the URL
#         gist show ID          gh gist view ID --raw; gh prints the gist's
#                               description first, and every file where the
#                               original wanted a FILE
#         gist show ID FILE     gh gist view ID --raw -f FILE
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`.
#
# SEE ALSO
#     hub(1), gh-gist(1)

hub_cmd_gist() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh gist "${HUB_ARGS[@]}"
}
