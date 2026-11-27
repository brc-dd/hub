# shellcheck shell=bash
# NAME
#     hub-api - Make an authenticated GitHub API request
#
# SYNOPSIS
#     hub api ENDPOINT [GH-API-ARGS...]
#
# DESCRIPTION
#     Runs `gh api` with every argument as typed, standard input included. The
#     options and the output are gh's: see `gh api --help`.
#
#     gh picks the host: `--hostname`, else `GH_HOST`, else the one host it is
#     logged in to, else github.com. It fills `{owner}`, `{repo}` and `{branch}`
#     in ENDPOINT from the current repository.
#
# EXAMPLES
#     The tag of the latest release:
#
#         $ hub api 'repos/{owner}/{repo}/releases' --jq '.[0].tag_name'
#
#     A GraphQL query from a file, on a GitHub Enterprise host:
#
#         $ hub api --hostname ghe.example.com graphql -f query=@q.graphql
#
# NOTES
#     `-h` or `--help` as the first argument prints this manual; anywhere else
#     it is gh's help. On GitHub Enterprise, name the host with `--hostname`:
#     the `{owner}` and `{repo}` that gh fills in do not change the host.
#
#     Options of the original hub that differ in gh:
#
#         api --flat, api -t      not supported; -t is gh's --template:
#                                 shape the output with --jq
#         api --cache 600         gh api --cache 600s (a duration with its unit)
#         api --obey-ratelimit    not supported
#         api --color             not supported; gh colors JSON on a terminal
#
# SEE ALSO
#     hub(1), gh-api(1)

hub_cmd_api() {
  case ${1-} in -h | --help) hub::usage ;; esac
  hub::exec_gh api "$@"
}
