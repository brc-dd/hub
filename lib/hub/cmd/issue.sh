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
#     `GH_REPO`, else on the one it takes for this clone. That is the
#     repository you chose with `gh repo set-default`. When the remotes hold
#     a fork and its parent and you chose none, gh stops on a terminal and
#     asks you to run that command once.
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
#         issue (the repository)     was the project: the first of upstream,
#                                    github and origin; gh takes its own
#                                    default, see above
#         issue                      listed every open issue as "#N  TITLE";
#                                    gh stops at 30 (-L N for more) and
#                                    prints a table, or NUMBER, STATE, TITLE,
#                                    LABELS and DATE between tabs in a pipe
#         issue -c CREATOR           gh issue list -A CREATOR
#         issue -@ USER              gh issue list --mention USER
#         issue -M MILESTONE         gh issue list -m MILESTONE
#         issue -M none              gh issue list -S 'no:milestone'
#         issue -d DATE              gh issue list -S 'updated:>=DATE'
#         issue -o KEY [-^]          gh issue list -S 'sort:KEY-desc' (or
#                                    -asc)
#         issue --include-pulls      not in gh issue list; gh search issues
#                                    -R OWNER/REPO --state open --include-prs
#         issue -f FORMAT            --json FIELDS with --jq or --template
#         issue --color              not supported; GH_FORCE_TTY=100% keeps
#                                    gh's terminal output, with its colors,
#                                    in a pipe
#         issue show N               gh issue view N; add -c for the comments
#         issue create               opened the editor without -m or -F; gh
#                                    asks in a terminal (-e opens the editor)
#         issue create -m MESSAGE    gh issue create -t TITLE -b BODY (gh's
#                                    -m is the milestone; without a terminal
#                                    gh needs both, -b '' for no body)
#         issue create -F FILE       gh issue create -t TITLE -F FILE
#                                    (-F is the body only)
#         issue create -M MILESTONE  gh issue create -m MILESTONE, by name:
#                                    gh takes no milestone number, in gh
#                                    issue edit either
#         issue create -o            gh issue view N -w afterward (gh's
#                                    create -w opens the form in the browser
#                                    and creates nothing)
#         issue create -c            not supported; gh prints the URL
#         issue update N ...         gh issue edit N ... (-m MESSAGE becomes
#                                    -t TITLE -b BODY, -M becomes -m, and -l
#                                    and -a become --add-label,
#                                    --remove-label, --add-assignee and
#                                    --remove-assignee)
#         issue update N -e          gh issue edit N asks what to change, in
#                                    a terminal (gh issue edit has no -e)
#         issue update N -s closed   gh issue close N (gh issue reopen N)
#         issue labels               gh label list; it stops at 30 (-L N for
#                                    more), oldest first (--sort name), and
#                                    prints each description and color too
#         issue transfer N REPO      gh issue transfer N OWNER/REPO (gh needs
#                                    the owner)
#
#     For `issue` and `issue create`, three long option names changed too:
#     `--labels` is `--label`, `--assign` is `--assignee`, and `--edit` is
#     `--editor`. Their short forms `-l`, `-a` and `-e` are the same.
#     `gh issue edit` has none of these.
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
