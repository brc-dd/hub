# shellcheck shell=bash
# NAME
#     hub-pr - List, view and check out pull requests
#
# SYNOPSIS
#     hub pr [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-PR-ARGS...]
#
# DESCRIPTION
#     Runs `gh pr`. The options and the output are gh's: see `gh pr --help`.
#     hub changes two things for the original hub's users: `show` is gh's
#     `view`, and without a subcommand hub runs `list`.
#
#     gh picks the repository: `-R`, else `GH_REPO`, else the current one.
#
# EXAMPLES
#     The open pull requests, or the latest closed ones:
#
#         $ hub pr
#         > gh pr list
#         $ hub pr -s closed -L 5
#         > gh pr list -s closed -L 5
#
#     Check out a pull request by its number:
#
#         $ hub pr checkout 134
#         > gh pr checkout 134
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual; after it, gh's
#     help.
#
#     Options of the original hub that differ in gh:
#
#         pr list -h BRANCH -b BASE  gh pr list -H BRANCH -B BASE (gh's -H
#                                    takes no OWNER: prefix)
#         pr list -o KEY [-^]        gh pr list -S 'sort:KEY-desc' (or -asc),
#                                    for created and updated
#         pr list -o popularity      gh pr list -S 'sort:comments-desc'
#         pr list -f FORMAT          --json FIELDS with --jq or --template
#         pr checkout N BRANCH       gh pr checkout N -b BRANCH
#         pr show                    gh pr view -w opens the browser
#         pr show -u                 gh pr view --json url --jq .url
#         pr show -c                 not supported; gh's -c is --comments
#         pr show -h HEAD            gh pr view HEAD
#
# SEE ALSO
#     hub-pull-request(1), hub-checkout(1), hub-issue(1), hub(1), gh-pr(1)

hub_cmd_pr() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh pr "${HUB_ARGS[@]}"
}
