# shellcheck shell=bash
# NAME
#     hub-api - Make an authenticated GitHub API request
#
# SYNOPSIS
#     hub api [GH-API-OPTIONS...] ENDPOINT [GH-API-OPTIONS...]
#
# DESCRIPTION
#     Runs `gh api`. hub passes the command line and standard input to gh
#     unchanged, and names the project to gh in `GH_REPO`. The options and
#     the output are gh's. See `gh api --help`.
#
#     gh fills `{owner}` and `{repo}` in ENDPOINT from the project, and
#     `{branch}` from the current branch. The request goes to the host that
#     `--hostname` names, else to the one in `GH_HOST`, else to the project's
#     host. Outside a project it goes to the one host gh is logged in to,
#     else to github.com.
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
#     In a clone of a repository on GitHub Enterprise, the request goes to
#     that host: hub sets `GH_HOST` for gh, which would not take the host
#     from the repository. For another host, use `--hostname` or `GH_HOST`.
#
#     With `{branch}` in ENDPOINT or in a value of `-F`, hub does not name
#     the project: gh fills in `{branch}` only while `GH_REPO` is not set. gh
#     then finds `{owner}` and `{repo}` as it does on its own. That is the
#     repository from `gh repo set-default`, else the first of the remotes
#     `upstream`, `github` and `origin`. On a terminal, in a clone that has a
#     fork, gh stops until `gh repo set-default` has run.
#
#     What differs from the original hub:
#
#         api                     requested /; gh needs an ENDPOINT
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
  hub::gh_api_project "$@"
  hub::exec_gh api "$@"
}
