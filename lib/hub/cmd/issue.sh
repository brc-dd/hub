# shellcheck shell=bash
# NAME
#     hub-issue - List, view and create issues
#
# SYNOPSIS
#     hub issue [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-ISSUE-ARGS...]
#
# DESCRIPTION
#     Runs `gh issue` with your arguments. hub changes two things: `show`
#     becomes gh's `view`, and without a subcommand hub runs `list`.
#     Everything else is gh's: the subcommands, their options and the output.
#     See `gh issue --help`.
#
#     gh works on the repository that `-R` names, else on the one in
#     `GH_REPO`, else on the current repository.
#
# EXAMPLES
#     The open issues, or the latest closed ones:
#
#         $ hub issue
#         > gh issue list
#         $ hub issue -s closed -L 5
#         > gh issue list -s closed -L 5
#
#     Read one issue of another repository:
#
#         $ hub issue -R cli/cli show 12
#         > gh issue -R cli/cli view 12
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     What differs from the original hub:
#
#         issue                      listed every open issue; gh stops at 30
#                                    (-L N for more)
#         issue -c CREATOR           gh issue list -A CREATOR
#         issue -@ USER              gh issue list --mention USER
#         issue -M MILESTONE         gh issue list -m MILESTONE
#         issue -d DATE              gh issue list -S 'updated:>=DATE'
#         issue -o KEY [-^]          gh issue list -S 'sort:KEY-desc' (or
#                                    -asc)
#         issue --include-pulls      not in gh issue list; gh search issues
#                                    -R OWNER/REPO --include-prs lists both
#         issue -f FORMAT            --json FIELDS with --jq or --template
#         issue --color              not supported; CLICOLOR_FORCE=1 keeps
#                                    gh's colors in a pipe
#         issue show N               gh issue view N; add -c for the comments
#         issue create               opened the editor without -m or -F; gh
#                                    asks in a terminal (-e opens the editor)
#         issue create -m MESSAGE    gh issue create -t TITLE -b BODY (gh's
#                                    -m is the milestone)
#         issue create -F FILE       gh issue create -t TITLE -F FILE
#                                    (-F is the body only)
#         issue create -M MILESTONE  gh issue create -m MILESTONE
#         issue create -o            gh issue view N -w afterward (gh's
#                                    create -w opens the form in the browser
#                                    and creates nothing)
#         issue create -c            not supported; gh prints the URL
#         issue update N ...         gh issue edit N ... (-m MESSAGE becomes
#                                    -t TITLE -b BODY, -M becomes -m, and -l
#                                    and -a become --add-label,
#                                    --remove-label, --add-assignee and
#                                    --remove-assignee)
#         issue update N -s closed   gh issue close N (gh issue reopen N)
#         issue labels               gh label list
#
#     Three long option names changed too: `--labels` is `--label`, `--assign`
#     is `--assignee`, and `--edit` is `--editor`. Their short forms `-l`,
#     `-a` and `-e` are the same.
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`.
#
# SEE ALSO
#     hub-pr(1), hub(1), gh-issue(1)

hub_cmd_issue() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh issue "${HUB_ARGS[@]}"
}
