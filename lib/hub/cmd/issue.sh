# shellcheck shell=bash
# NAME
#     hub-issue - List, view and create issues
#
# SYNOPSIS
#     hub issue [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-ISSUE-ARGS...]
#
# DESCRIPTION
#     Runs `gh issue`. The options and the output are gh's: see `gh issue
#     --help`. hub changes two things for the original hub's users: `show` is
#     gh's `view`, and without a subcommand hub runs `list`.
#
#     gh picks the repository: `-R`, else `GH_REPO`, else the current one.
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
#     `-h` or `--help` before the subcommand prints this manual; after it, gh's
#     help.
#
#     Options of the original hub that differ in gh:
#
#         issue -c CREATOR          gh issue list -A CREATOR
#         issue -@ USER             gh issue list --mention USER
#         issue -M MILESTONE        gh issue list -m MILESTONE
#         issue -d DATE             gh issue list -S 'updated:>=DATE'
#         issue -o KEY [-^]         gh issue list -S 'sort:KEY-desc' (or -asc)
#         issue -f FORMAT           --json FIELDS with --jq or --template
#         issue create -m MESSAGE   gh issue create -t TITLE -b BODY
#         issue create -F FILE      gh issue create -t TITLE -F FILE
#                                   (-F is the body only)
#         issue create -o           gh issue create -w
#         issue update N ...        gh issue edit N ... (--add-label and
#                                   --remove-label for -l)
#         issue update N -s closed  gh issue close N (gh issue reopen N)
#         issue labels              gh label list
#
# SEE ALSO
#     hub-pr(1), hub(1), gh-issue(1)

hub_cmd_issue() {
  hub::gh_subcommand "$@" || hub::usage
  hub::exec_gh issue "${HUB_ARGS[@]}"
}
