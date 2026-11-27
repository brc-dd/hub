# shellcheck shell=bash
# NAME
#     hub-fork - Fork the project on GitHub and add the fork as a remote
#
# SYNOPSIS
#     hub fork [--no-remote] [--remote-name NAME] [--org ORG]
#              [--fork-name NAME] [--default-branch-only] [ORG]
#
# DESCRIPTION
#     Forks the project on GitHub into your account, and adds your fork to the
#     local repository as a remote named after your login. With ORG, the fork
#     goes to that organization, and the remote is named ORG.
#
#     A fork that exists already is reused, so `hub fork` also adds the remote
#     for your fork in a fresh clone of the project. hub does not fetch from
#     the fork. Run `git fetch REMOTE` once GitHub has made it.
#
# OPTIONS
#     --no-remote
#         Fork without adding a remote, and print the fork's `OWNER/NAME`.
#
#     --remote-name NAME
#         Name the remote NAME. With `--remote-name origin`, hub first renames
#         the project's `origin` to `upstream`. Your fork as `origin` and the
#         project as `upstream` is GitHub's own layout.
#
#     --org ORG
#         Fork into the organization ORG. `hub fork ORG` means the same.
#
#     --fork-name NAME
#         Name the fork NAME on GitHub.
#
#     --default-branch-only
#         Copy only the default branch into the fork.
#
# EXAMPLES
#     Fork the project you cloned, and push a branch to your fork:
#
#         $ hub fork
#         > gh api --hostname github.com --method POST \
#             repos/rails/rails/forks --jq .full_name
#         > git remote add -- LOGIN https://github.com/LOGIN/rails.git
#         new remote: LOGIN
#         $ git push -u LOGIN feature
#
#     Make your fork `origin`, and the project `upstream`:
#
#         $ hub fork --remote-name origin
#         > gh api --hostname github.com --method POST \
#             repos/rails/rails/forks --jq .full_name
#         > git remote rename origin upstream
#         > git remote add -- origin https://github.com/LOGIN/rails.git
#         renamed remote: origin to upstream
#         new remote: origin
#
# NOTES
#     Before it forks anything, hub checks that the remote name is valid and
#     not in use. A remote that already points at the fork is kept, and hub
#     prints `existing remote: NAME`. hub takes a remote to point at the fork
#     when its repository has the fork's owner and name, unless GitHub says
#     that this repository is not a fork. Under another name, the repository
#     must be a fork of the project on GitHub.
#
#     With `--remote-name origin`, the name `upstream` must not be in use, and
#     an `origin` that is there must be the project's remote. hub refuses any
#     other `origin`, since `upstream` is where hub looks for the project
#     first.
#
#     In the rare case that GitHub then answers with another repository, hub
#     stops and names the fork, which exists by then.
#
#     hub takes the fork's name from GitHub's answer, so a fork that existed
#     already keeps its name, even with `--fork-name`. The remote's URL
#     follows gh's `git_protocol`. `--no-remote` works outside a repository
#     when `GH_REPO` names the project.
#
# SEE ALSO
#     hub-clone(1), hub-pull-request(1), hub-sync(1), hub(1), gh-repo-fork(1)

hub_cmd_fork() {
  local no_remote=0 branch_only=0 remote='' org='' fork_name='' project host owner repo fork
  local mine='' existing='' rename=0 there who what expected parent
  local -a opts=() operands=()
  hub::normalize_opts '' '--remote-name --org --fork-name' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -h | --help) hub::usage ;;
      --no-remote) no_remote=1 ;;
      --default-branch-only) branch_only=1 ;;
      --remote-name | --org | --fork-name)
        (($# > 1)) || hub::usage_error "$1 needs a value"
        case $1 in
          --remote-name) remote=$2 && [[ -n $2 ]] || hub::die "not a remote name: ''" ;;
          --org) org=$2 && [[ -n $2 ]] || hub::usage_error 'empty organization' ;;
          --fork-name) fork_name=$2 && [[ -n $2 ]] || hub::usage_error 'empty fork name' ;;
        esac
        shift
        ;;
      --) shift && operands+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  ((${#operands[@]} <= 1)) \
    || hub::usage_error "unexpected argument: $(hub::shown "${operands[1]}")"
  if ((${#operands[@]})); then
    [[ -n ${operands[0]} ]] || hub::usage_error 'empty organization'
    [[ -z $org || ${org,,} == "${operands[0],,}" ]] \
      || hub::usage_error "two organizations: --org $(hub::shown "$org") and $(hub::shown \
        "${operands[0]}") (name one)"
    org=${org:-${operands[0]}}
  fi
  ((! no_remote)) || [[ -z $remote ]] \
    || hub::usage_error '--no-remote adds no remote to name (drop --remote-name)'
  [[ -z $org ]] || opts+=(-f "organization=$org")
  [[ -z $fork_name ]] || opts+=(-f "name=$fork_name")
  ((! branch_only)) || opts+=(-F default_branch_only=true)

  hub::require_gh
  if ((! no_remote)) || [[ -z ${GH_REPO-} ]]; then hub::require_repo; fi
  project=$(hub::project) || exit 1
  read -r host owner repo <<<"$project"
  # GitHub answers with the fork, new or existing, so its OWNER/NAME is read, never guessed.
  set -- api --hostname "$host" --method POST "repos/$owner/$repo/forks" "${opts[@]}" \
    --jq .full_name
  ((! no_remote)) || hub::exec_gh "$@"
  # The fork's owner: an organization, else you. With --remote-name your login is needed only
  # to tell whether a remote of that name is the fork, and for --noop's prediction.
  if [[ -n $org ]]; then
    mine=$org
  elif [[ -z $remote || ${HUB_NOOP-} == 1 ]] || hub::remote_exists "$remote"; then
    mine=$(hub::login "$host") || exit 1
  fi
  remote=${remote:-$mine}
  if hub::remote_exists "$remote" && existing=$(hub::remote_project "$remote"); then
    read -r there who what <<<"$existing"
    expected=${fork_name:-$repo}
    # A remote stays when it can be the fork: a fork of that owner's, under the name the fork
    # gets. GitHub's answer then tells. Any other remote of that name is in the way, which hub
    # says before anything is forked.
    if [[ $there != "$host" || ${who,,} != "${mine,,}" ]]; then
      existing=''
    elif [[ ${what,,} != "${expected,,}" ]]; then
      # A fork keeps the name it has: renamed, made with --fork-name, or dotfiles-1 next to a
      # dotfiles of your own. GitHub tells whether this repository is the project's fork.
      parent=$(gh api --hostname "$host" "repos/$who/$what" --jq .parent.full_name 2>/dev/null) \
        || parent=''
      [[ ${parent,,} == "${owner,,}/${repo,,}" ]] || existing=''
    elif [[ $(gh api --hostname "$host" "repos/$who/$what" --jq .fork 2>/dev/null) == false ]]; then
      existing=''
    fi
  fi
  if [[ -z $existing && $remote == origin ]] && hub::remote_exists origin; then
    # GitHub's own layout for a fork: the project becomes upstream. Any other origin is in the way.
    hub::require_new_remote upstream
    there=$(hub::remote_project origin) || there=''
    [[ ${there,,} == "${project,,}" ]] \
      || hub::die 'remote already exists: origin, and it is not the project' \
        '(name another with --remote-name NAME)'
    hub::require_unnested_remote origin origin
    rename=1
  elif [[ -z $existing ]]; then
    hub::require_new_remote "$remote"
  fi

  fork=$(hub::gh "$@") || exit
  if [[ ${HUB_NOOP-} == 1 ]]; then
    # A prediction from the names as given: GitHub may normalize them, so nothing is checked.
    printf '%s\n' "$fork"
    fork=$mine/${fork_name:-$repo}
  elif [[ $fork != */* ]] || ! hub::is_shorthand "$fork"; then
    hub::die "GitHub did not name the fork: $(hub::shown "$fork")" \
      '(add the remote with git remote add)'
  fi
  if [[ -n $existing ]]; then
    who="$host ${fork%%/*} ${fork#*/}"
    [[ ${existing,,} == "${who,,}" ]] \
      || hub::die "remote already exists: $remote, and it is not the fork, $fork" \
        '(name another with --remote-name NAME)'
    printf 'existing remote: %s\n' "$remote"
    return 0
  fi
  if ((rename)); then
    hub::git remote rename origin upstream || exit
    [[ ${HUB_NOOP-} == 1 ]] || printf 'renamed remote: origin to upstream\n'
  fi
  hub::git remote add -- "$remote" "$(hub::clone_url "$host" "${fork%%/*}" "${fork#*/}")" || exit
  [[ ${HUB_NOOP-} == 1 ]] || printf 'new remote: %s\n' "$remote"
}
