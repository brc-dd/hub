# shellcheck shell=bash
# NAME
#     hub-pr - List, view and check out pull requests
#
# SYNOPSIS
#     hub pr [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-PR-ARGS...]
#
# DESCRIPTION
#     Runs `gh pr` with your arguments. hub changes two things: `show` becomes
#     gh's `view`, and without a subcommand hub runs `list`. Everything else
#     is gh's: the subcommands, their options and the output. See `gh pr
#     --help`.
#
#     gh works on the repository that `-R` names, else on the one in
#     `GH_REPO`, else on the current repository.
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
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     `hub pull-request` opens a pull request with the options of the
#     original hub. `hub pr create` is gh's command.
#
#     What differs from the original hub:
#
#         pr                         printed the usage; hub now runs list
#         pr list                    listed every pull request; gh stops at
#                                    30 (-L N for more)
#         pr list -h BRANCH -b BASE  gh pr list -H BRANCH -B BASE (gh's -H
#                                    takes no OWNER: prefix)
#         pr list -o KEY [-^]        gh pr list -S 'sort:KEY-desc' (or -asc),
#                                    for created and updated
#         pr list -o popularity      gh pr list -S 'sort:comments-desc'
#         pr list -o long-running    not supported
#         pr list -f FORMAT          --json FIELDS with --jq or --template
#         pr list --color            not supported; CLICOLOR_FORCE=1 keeps
#                                    gh's colors in a pipe
#         pr checkout N BRANCH       gh pr checkout N -b BRANCH
#         pr show                    gh pr view -w opens the browser; without
#                                    -w, gh prints the pull request
#         pr show -u                 gh pr view --json url --jq .url
#         pr show -c                 not supported; gh's -c is --comments
#         pr show -h HEAD            gh pr view HEAD
#         pr show -f FORMAT          gh pr view --json FIELDS with --jq or
#                                    --template
#         pr merge N                 gh pr merge N --merge (name the method:
#                                    --merge, --squash or --rebase)
#         pr merge N -m MESSAGE      gh pr merge N -t SUBJECT -b BODY (gh's
#                                    -m is --merge)
#         pr merge N -F FILE         gh pr merge N -t SUBJECT -F FILE (-F is
#                                    the body only)
#         pr merge N --head-sha SHA  gh pr merge N --match-head-commit SHA
#         pr merge N -d              the same, but gh deletes the local branch
#                                    too
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`.
#
# SEE ALSO
#     hub-pull-request(1), hub-checkout(1), hub-issue(1), hub(1), gh-pr(1)

hub_cmd_pr() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh pr "${HUB_ARGS[@]}"
}
