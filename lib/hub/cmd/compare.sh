# shellcheck shell=bash
# NAME
#     hub-compare - Open a GitHub compare page for a branch or a range
#
# SYNOPSIS
#     hub compare [-u] [-c] [-b BASE] [[USER] END]
#     hub compare [-u] [-c] [USER] START...END
#
# DESCRIPTION
#     Opens a compare page of the project on GitHub. With USER, the page is in
#     USER's copy of the project.
#
#     Without END or a range, the page compares the current branch with the
#     default branch, or with BASE. The branch must be pushed. When it is
#     pushed to a fork, hub writes it as `OWNER:BRANCH`.
#
#     END is a branch, a tag or a commit to compare instead of the current
#     branch.
#
#     `START...END` is a range. hub turns a two-dot range, `START..END`, into
#     `START...END`. On GitHub, three dots show the commits that END adds,
#     which is what two dots show in git.
#
# OPTIONS
#     -b, --base BASE
#         Compare END, or the current branch, with BASE instead of the default
#         branch.
#
#     -u, --url
#         Print the URL instead of opening it.
#
#     -c, --copy
#         Copy the URL to the clipboard instead of opening it. With `-u`, hub
#         prints and copies it.
#
# EXAMPLES
#     Compare the current branch with the default branch, or with `develop`:
#
#         $ hub compare
#         > open https://github.com/mislav/dotfiles/compare/feature
#         $ hub compare -u -b develop
#         https://github.com/mislav/dotfiles/compare/develop...feature
#
#     Compare two releases:
#
#         $ hub compare v1.0..v1.1
#         > open https://github.com/mislav/dotfiles/compare/v1.0...v1.1
#
#     Print the compare page of a branch in someone's fork:
#
#         $ hub compare -u jingweno feature
#         https://github.com/jingweno/dotfiles/compare/feature
#
# NOTES
#     A single argument is always END or a range. To name USER, put END or a
#     range after it. A range needs both START and END, and `-b` cannot be
#     combined with a range.
#
#     hub does not check which branch you are on. On the default branch, the
#     page has nothing to compare.
#
# EXIT STATUS
#     hub exits with the status of the browser, or with the status of the
#     clipboard tool when you pass `-c`. With `-u` alone, the status is 0.
#
# SEE ALSO
#     hub-browse(1), hub-pull-request(1), hub(1)

hub_cmd_compare() {
  local print=0 copy=0 base='' owner='' range='' end project host project_owner repo url
  local -a operands=()
  hub::normalize_opts b --base "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -u | --url) print=1 ;;
      -c | --copy) copy=1 ;;
      -b | --base)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        [[ -n $2 ]] || hub::usage_error "$1 needs a branch name"
        base=$2
        shift
        ;;
      -h | --help) hub::usage ;;
      --) shift && operands+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  case ${#operands[@]} in
    0) ;;
    1) range=${operands[0]} ;;
    2) owner=${operands[0]} range=${operands[1]} ;;
    *) hub::usage_error "unexpected argument: $(hub::shown "${operands[2]}")" ;;
  esac
  # The owner becomes a path segment of the URL.
  if ((${#operands[@]} == 2)) && ! hub::is_owner "$owner"; then
    hub::usage_error "not a user: $(hub::shown "$owner")"
  fi
  if ((${#operands[@]})) && [[ -z $range ]]; then hub::usage_error 'empty range'; fi
  if [[ $base == *..* ]]; then
    hub::usage_error "use either -b BASE or a range, not both: $(hub::shown "$base")"
  fi
  if [[ -n $base && $range == *..* ]]; then
    hub::usage_error "use either -b BASE or a range, not both: $(hub::shown "$range")"
  fi
  if [[ $range == *..* ]]; then
    end=${range#*..} && end=${end#.}
    # git reads START.. as START..HEAD; hub does not guess the head.
    if [[ $range == ..* || -z $end || $end == .* || $end == *..* ]]; then
      hub::usage_error "not a range: $(hub::shown "$range")"
    fi
    # On GitHub A..B diffs the two tips; git's A..B, the commits B adds, is GitHub's A...B.
    range=${range%%..*}...$end
  fi
  project=$(hub::project) || exit 1
  read -r host project_owner repo <<<"$project"
  owner=${owner:-$project_owner}
  [[ -n $range ]] || range=$(_hub_compare_head "$host" "$owner") || exit 1
  [[ -z $base ]] || range=$base...$range
  url=https://$host/$owner/$repo/compare/$(hub::url_escape "$range")
  hub::show_url "$print" "$copy" "$url"
}

# _hub_compare_head HOST OWNER : the current branch as a head of OWNER's repository on HOST.
_hub_compare_head() {
  local branch remote key found fork_host fork_owner
  hub::require_repo
  branch=$(hub::current_branch) || hub::die 'not on a branch (check out a branch, or name a range)'
  if ! remote=$(hub::push_remote "$branch"); then
    # Set but empty, the first of these keys is why there is no answer.
    for key in "branch.$branch.pushRemote" remote.pushDefault; do
      if git config "$key" >/dev/null; then
        hub::die "$key names no remote (set it to a remote, or name a range)"
      fi
    done
    hub::die "cannot tell where $branch pushes (git push -u REMOTE $branch first, or name a range)"
  fi
  # 2: pushed, with local commits on top; the page shows what GitHub has.
  hub::pushed "$branch" "$remote" >/dev/null || (($? == 2)) \
    || hub::die "$branch is not pushed to $remote (push it first, or name a range)"
  found=$(hub::remote_project "$remote" push) \
    || hub::die "$remote does not push to a GitHub repository (name a range)"
  read -r fork_host fork_owner _ <<<"$found"
  [[ $fork_host == "$1" ]] || hub::die "$remote pushes to $fork_host, not to $1 (name a range)"
  if [[ ${fork_owner,,} == "${2,,}" ]]; then
    printf '%s\n' "$branch"
  else
    printf '%s\n' "$fork_owner:$branch"
  fi
}
