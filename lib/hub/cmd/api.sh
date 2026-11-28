# shellcheck shell=bash
# NAME
#     hub-api - Make an authenticated GitHub API request
#
# SYNOPSIS
#     hub api [GH-API-OPTIONS...] ENDPOINT [GH-API-OPTIONS...]
#
# DESCRIPTION
#     Runs `gh api`. hub passes the command line and standard input to gh
#     unchanged. The options and the output are gh's. See `gh api --help`.
#
#     gh sends the request to the host that `--hostname` names, else to the
#     one in `GH_HOST`, else to the one host it is logged in to, else to
#     github.com. gh fills `{owner}`, `{repo}` and `{branch}` in ENDPOINT
#     from the current repository.
#
# EXAMPLES
#     The tag of the latest release:
#
#         $ hub api 'repos/{owner}/{repo}/releases' --jq '.[0].tag_name'
#
#     A GraphQL query from a file, on a GitHub Enterprise host:
#
#         $ hub api --hostname ghe.example.com graphql -F query=@q.graphql
#
# NOTES
#     `-h` or `--help` as the first argument prints this manual. Anywhere
#     else, it prints gh's help.
#
#     On GitHub Enterprise, name the host with `--hostname` or `GH_HOST`. The
#     `{owner}` and `{repo}` that gh fills in do not change the host.
#
#     What differs from the original hub:
#
#         api                     requested /; gh needs an ENDPOINT
#         api in a clone          used the repository's host; gh uses GH_HOST
#                                 or its default host (--hostname HOST)
#         {owner}, {repo}         came from the project: the first of
#                                 upstream, github and origin; gh takes its
#                                 default repository (gh repo set-default)
#         {owner} in a query      filled in a GraphQL query only when it is
#                                 the value of -F itself, not in -F
#                                 query=@FILE nor after -f; pass a variable:
#                                 -F owner='{owner}'
#         api --paginate          printed one JSON array per page; in a pipe
#                                 gh joins the pages of a list into one
#         api graphql             errors in the answer left the status 0; gh
#                                 prints them and exits with 1
#         api --flat, api -t      not supported; -t is gh's --template:
#                                 shape the output with --jq
#         api --cache 600         gh api --cache 600s (a duration with a unit)
#         api --obey-ratelimit    not supported
#         api --color             not supported; gh colors JSON on a terminal
#         an HTTP error           the exit status was 22; gh exits with 1,
#                                 and adds a line about it on stderr
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`.
#
# SEE ALSO
#     hub(1), gh-api(1)

hub_cmd_api() {
  case ${1-} in -h | --help) hub::usage ;; esac
  hub::exec_gh api "$@"
}
