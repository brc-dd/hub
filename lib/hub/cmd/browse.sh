# shellcheck shell=bash
# NAME
#     hub-browse - Open a GitHub repository in the web browser
#
# SYNOPSIS
#     hub browse [-u] [-c] [[[HOST/]OWNER/]REPO | --] [SUBPAGE]
#
# DESCRIPTION
#     Opens `https://HOST/OWNER/REPO/SUBPAGE`. Without a repository, hub opens
#     the project. To give a SUBPAGE for the project, write `--` where the
#     repository would go: `hub browse -- issues`. `REPO` alone is one of your
#     own, and a repository URL works too.
#
#     SUBPAGE is added to the URL as typed: `issues`, `pulls`, `wiki`,
#     `commits`, `settings`, `actions`, `pull/42` and so on.
#
#     When you are on a branch other than the default one, and the branch is
#     pushed, the project's front page and its `commits` page open at that
#     branch. They open in the repository the branch is pushed to.
#
# OPTIONS
#     -u, --url
#         Print the URL instead of opening it.
#
#     -c, --copy
#         Copy the URL to the clipboard instead of opening it. With `-u`, hub
#         prints and copies it.
#
# EXAMPLES
#     Open the project, or its issues:
#
#         $ hub browse
#         > open https://github.com/mislav/dotfiles
#         $ hub browse -- issues
#         > open https://github.com/mislav/dotfiles/issues
#
#     Open another repository's wiki, or print the URL of its releases:
#
#         $ hub browse rbenv/ruby-build wiki
#         > open https://github.com/rbenv/ruby-build/wiki
#         $ hub browse -u cli/cli releases
#         https://github.com/cli/cli/releases
#
# NOTES
#     Without `--`, the first argument is a repository. `hub browse issues`
#     opens your repository `issues`, not the project's issues.
#
#     hub reads the default branch from `refs/remotes/REMOTE/HEAD` of the
#     project's remote. Without that ref, hub treats every pushed branch as a
#     branch other than the default one.
#
#     With `GH_REPO` set, hub ignores the current branch. A SUBPAGE of just
#     `tree` opens the front page.
#
# EXIT STATUS
#     hub exits with the status of the browser, or with the status of the
#     clipboard tool when you pass `-c`. With `-u` alone, the status is 0.
#
# SEE ALSO
#     hub-compare(1), hub(1), gh-browse(1)

hub_cmd_browse() {
  local print=0 copy=0 dashdash=0 project host owner repo subpage url
  local -a operands=()
  hub::normalize_opts '' '' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -u | --url) print=1 ;;
      -c | --copy) copy=1 ;;
      -h | --help) hub::usage ;;
      --) shift && dashdash=1 && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  # -- takes the repository's place: only a SUBPAGE may follow it.
  if ((dashdash)); then
    ((${#operands[@]} == 0)) || hub::usage_error "unexpected argument: --"
    (($# <= 1)) || hub::usage_error "unexpected argument: $(hub::shown "$2")"
    subpage=${1-}
  else
    ((${#operands[@]} <= 2)) \
      || hub::usage_error "unexpected argument: $(hub::shown "${operands[2]}")"
    subpage=${operands[1]-}
  fi
  if ((dashdash == 0 && ${#operands[@]})); then
    project=$(_hub_browse_repository "${operands[0]}") || exit 1
  else
    project=$(hub::project) || exit 1
  fi
  read -r host owner repo <<<"$project"
  case $subpage in
    '' | tree | commits)
      [[ $subpage == tree ]] && subpage=
      if ((dashdash || ${#operands[@]} == 0)) && [[ -z ${GH_REPO-} ]] \
        && project=$(_hub_browse_branch_page "${subpage:-tree}"); then
        read -r host owner repo subpage <<<"$project"
      fi
      ;;
  esac
  url=https://$host/$owner/$repo${subpage:+/$subpage}
  hub::show_url "$print" "$copy" "$url"
}

# _hub_browse_repository STR : "HOST OWNER REPO" of the operand; REPO alone is your login's.
_hub_browse_repository() {
  local host login
  # The default host first: a bad GH_HOST is the only message.
  host=$(hub::host) || return 1
  if [[ $1 != */* ]] && hub::is_shorthand "${1%.git}"; then
    login=$(hub::login "$host") || return 1
    printf '%s %s %s\n' "$host" "$login" "${1%.git}"
  else
    hub::parse_project "$1" \
      || hub::die "not a repository: $(hub::shown "$1")" \
        '(use REPO, OWNER/REPO, HOST/OWNER/REPO or a repository URL)'
  fi
}

# _hub_browse_branch_page PAGE : "HOST OWNER REPO PAGE/BRANCH" of a pushed, non-default branch.
_hub_browse_branch_page() {
  local branch remote default='' rc=0 found
  branch=$(hub::current_branch) || return 1
  # The default branch as the last fetch recorded it, without gh; unknown counts as another.
  remote=$(hub::project_remote) && default=$(hub::remote_head "$remote")
  [[ $branch != "$default" ]] || return 1
  remote=$(hub::push_remote "$branch") || return 1
  hub::pushed "$branch" "$remote" >/dev/null || rc=$?
  ((rc != 1)) || return 1
  found=$(hub::remote_project "$remote" push) || return 1
  printf '%s %s/%s\n' "$found" "$1" "$(hub::url_escape "$branch")"
}
