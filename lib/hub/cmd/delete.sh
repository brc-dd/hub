# shellcheck shell=bash
# NAME
#     hub-delete - Delete a repository on GitHub
#
# SYNOPSIS
#     hub delete [-y] [[HOST/]OWNER/]NAME
#
# DESCRIPTION
#     Deletes the repository with `gh repo delete`. gh asks you to confirm
#     first. `NAME` alone is one of your own, and a repository URL works too.
#
#     You must name the repository. hub never takes it from the current
#     directory.
#
#     Deleting needs the `delete_repo` scope, which gh does not ask for at
#     login. Grant it once with `gh auth refresh -s delete_repo`.
#
# OPTIONS
#     -y, --yes
#         Delete without asking for confirmation.
#
# EXAMPLES
#     Delete one of your own repositories, after a confirmation:
#
#         $ hub delete recipes
#         > gh repo delete github.com/LOGIN/recipes
#
#     Delete an organization's repository without confirmation:
#
#         $ hub delete -y sinatra/recipes
#         > gh repo delete github.com/sinatra/recipes --yes
#
# NOTES
#     For a private repository that has forks, a current gh asks once more,
#     even with `--yes`. Deleting such a repository deletes its forks too.
#     gh's own option `--accept-cascading-deletion-of-private-forks` answers
#     that question. hub does not take the option. Run `gh repo delete` for
#     that.
#
# EXIT STATUS
#     hub exits with the status of `gh repo delete`.
#
# SEE ALSO
#     hub-create(1), hub(1), gh-repo-delete(1)

hub_cmd_delete() {
  local host owner='' repo=''
  local -a operands=() yes=()
  hub::normalize_opts '' '' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -y | --yes) yes=(--yes) ;;
      -h | --help) hub::usage ;;
      --) shift && operands+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  ((${#operands[@]} > 0)) || hub::usage_error 'name the repository to delete'
  ((${#operands[@]} == 1)) || hub::usage_error "unexpected argument: $(hub::shown "${operands[1]}")"
  hub::require_gh
  # The default host first: a bad GH_HOST is the only message.
  host=$(hub::host) || exit 1
  if [[ ${operands[0]} == */* ]]; then
    read -r host owner repo < <(hub::parse_project "${operands[0]}")
  elif hub::is_shorthand "${operands[0]%.git}"; then
    repo=${operands[0]%.git}
  fi
  if [[ -z $repo ]]; then
    hub::die "not a repository: $(hub::shown "${operands[0]}")" \
      '(use NAME, OWNER/NAME, HOST/OWNER/NAME or a repository URL)'
  fi
  [[ -n $owner ]] || owner=$(hub::login "$host") || exit 1
  hub::exec_gh repo delete "$host/$owner/$repo" "${yes[@]}"
}
