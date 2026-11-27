# shellcheck shell=bash
# shellcheck disable=SC2016  # $owner, $o and the like are GraphQL's and jq's variables
# NAME
#     hub-ci-status - Show the CI status of a commit
#
# SYNOPSIS
#     hub ci-status [-v] [COMMIT]
#
# DESCRIPTION
#     Prints GitHub's combined verdict on the checks and commit statuses of
#     COMMIT in the project: `success`, `failure`, `error`, `pending` or `no
#     status`. COMMIT defaults to `HEAD`.
#
#     git resolves COMMIT when it can: a branch, a tag, `HEAD~2`. hub sends
#     any other name to GitHub as typed. A branch that only GitHub has is one
#     example.
#
# OPTIONS
#     -v, --verbose
#         Print every check instead of the verdict, one per line: its state,
#         its name and its URL, separated by tabs. Failures come first, then
#         pending checks, then the rest. hub lists at most 100 checks.
#
# EXAMPLES
#     The verdict on the current commit:
#
#         $ hub ci-status
#         success
#
#     Every check of a branch:
#
#         $ hub ci-status -v main
#         failure	lint	https://github.com/OWNER/REPO/actions/runs/1/job/2
#         success	build	https://github.com/OWNER/REPO/actions/runs/1/job/3
#
#     Wait for the checks in a script:
#
#         $ while hub ci-status >/dev/null; [ $? -eq 2 ]; do sleep 30; done
#
# NOTES
#     Inside a repository, `HEAD` and its forms, such as `HEAD~2` and `@{u}`,
#     must resolve locally. GitHub would read `HEAD` as its default branch.
#
# EXIT STATUS
#     The exit status follows the verdict, with and without `-v`.
#
#     0
#         The verdict is `success`.
#
#     1
#         The verdict is `failure` or `error`. hub also exits with 1 when the
#         lookup fails, and when GitHub has no such commit.
#
#     2
#         The verdict is `pending`.
#
#     3
#         The commit has no status.
#
# SEE ALSO
#     hub-pull-request(1), hub(1), gh-pr-checks(1)

hub_cmd_ci_status() {
  local verbose=0 ref expr project host owner repo out state query jq rc
  local -a operands=() contexts
  hub::normalize_opts '' '' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -v | --verbose) verbose=1 ;;
      -h | --help) hub::usage ;;
      --) shift && operands+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  ((${#operands[@]} <= 1)) \
    || hub::usage_error "unexpected argument: $(hub::shown "${operands[1]}")"
  ref=${operands[0]-HEAD}
  [[ -n $ref ]] || hub::usage_error 'empty commit'
  project=$(hub::project) || exit 1
  read -r host owner repo <<<"$project"
  hub::require_gh
  if ! expr=$(hub::git_query rev-parse --verify --quiet --end-of-options "$ref^{commit}"); then
    # GitHub would answer for its default branch: a name of the local HEAD must resolve here.
    if [[ $ref =~ ^(HEAD|@)([~^@{:]|$) ]] && hub::git_query rev-parse --git-dir >/dev/null; then
      hub::die "$(hub::shown "$ref") is not a commit in this repository"
    fi
    expr=$ref
  fi
  query='query($owner: String!, $name: String!, $expr: String!) {'
  query+=' repository(owner: $owner, name: $name) { object(expression: $expr) {'
  query+=' ... on Commit { statusCheckRollup { state contexts(first: 100) { nodes { __typename'
  query+=' ... on CheckRun { name status conclusion detailsUrl }'
  query+=' ... on StatusContext { context state targetUrl } } } } } } } }'
  # A missing object is null and a tree or blob has no rollup field: both are no commit.
  jq='.data.repository.object as $o | if ($o // {} | has("statusCheckRollup") | not)'
  jq+=' then "MISSING" elif $o.statusCheckRollup == null then "NONE"'
  jq+=' else $o.statusCheckRollup | .state, (.contexts.nodes[] | if .__typename == "CheckRun"'
  jq+=' then [(if .status == "COMPLETED" then .conclusion else .status end), .name, .detailsUrl]'
  jq+=' else [.state, .context, .targetUrl] end | map(. // "") | .[0] |= ascii_downcase'
  jq+=' | @tsv) end'
  # -f, never -F: gh would read a value such as @file or 12 as a file or a number.
  out=$(gh api graphql --hostname "$host" -f query="$query" -f owner="$owner" -f name="$repo" \
    -f expr="$expr" --jq "$jq") || exit 1
  mapfile -t contexts <<<"$out"
  state=${contexts[0]}
  contexts=("${contexts[@]:1}")
  # GitHub answers a missing commit without an error, so the message is hub's.
  [[ $state != MISSING ]] || hub::die "$(hub::shown "$ref") is not a commit of $host/$owner/$repo"
  case $state in
    SUCCESS) out=success rc=0 ;;
    PENDING | EXPECTED) out=pending rc=2 ;;
    NONE) out='no status' rc=3 ;;
    *) out=${state,,} rc=1 ;;
  esac
  if ((verbose)); then
    ((${#contexts[@]} == 0)) || _hub_ci_status_sort "${contexts[@]}"
  else
    printf '%s\n' "$out"
  fi
  return "$rc"
}

# _hub_ci_status_sort LINE... : STATE<TAB>NAME<TAB>URL lines, failures first, then pending ones.
_hub_ci_status_sort() {
  local line rank
  for line; do
    case ${line%%$'\t'*} in
      failure | error | cancelled | timed_out | action_required | startup_failure | stale)
        rank=0
        ;;
      pending | expected | queued | in_progress | waiting | requested) rank=1 ;;
      *) rank=2 ;;
    esac
    printf '%s\t%s\n' "$rank" "$line"
  done | LC_ALL=C sort -t $'\t' -k 1,1n -k 3,3 -s | cut -f 2-
}
