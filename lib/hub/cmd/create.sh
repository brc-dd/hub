# shellcheck shell=bash
# NAME
#     hub-create - Create a repository on GitHub for the local one
#
# SYNOPSIS
#     hub create [-p | --public | --internal] [-d DESCRIPTION] [-h HOMEPAGE]
#                [--remote-name NAME] [--push] [-o] [-c] [[[HOST/]OWNER/]NAME]
#
# DESCRIPTION
#     Creates a repository on GitHub with `gh repo create`, and adds it to the
#     local repository as the remote `origin`. When `origin` points at the new
#     repository already, as it does after `hub init -g`, hub keeps it.
#
#     The new repository is private unless you pass `--public` or
#     `--internal`. Without NAME, it is named after the project, or after the
#     top directory when there is no project. It is yours unless `OWNER/NAME`
#     names an organization. NAME can also be a repository URL.
#
# OPTIONS
#     -p, --private
#         Make the repository private. This is the default.
#
#     --public
#         Make it public.
#
#     --internal
#         Make it readable by every member of the enterprise.
#
#     -d, --description DESCRIPTION
#         The repository's description.
#
#     -h, --homepage HOMEPAGE
#         The repository's home page URL.
#
#     --remote-name NAME
#         Name the remote NAME instead of `origin`.
#
#     --push
#         Push the current branch to the new repository and track it there.
#
#     -o, --browse
#         Open the new repository in the browser.
#
#     -c, --copy
#         Copy the new repository's URL to the clipboard.
#
# EXAMPLES
#     Start a project and publish it:
#
#         $ git init && git add . && git commit -m 'And so, it begins.'
#         $ hub create --public --push
#         > gh repo create github.com/LOGIN/dotfiles --public
#         > git remote add -- origin https://github.com/LOGIN/dotfiles.git
#         > git push --set-upstream origin HEAD
#
#     Create a private repository in an organization:
#
#         $ hub create sinatra/recipes
#         > gh repo create github.com/sinatra/recipes --private
#         > git remote add -- origin https://github.com/sinatra/recipes.git
#
#     After `hub init -g`, the remote is there already:
#
#         $ hub init -g
#         $ hub create
#         > gh repo create github.com/LOGIN/dotfiles --private
#
# NOTES
#     The original hub created public repositories by default.
#
#     Before it creates anything, hub checks the name, the remote and, with
#     `--push`, the current branch. A remote of that name that points or
#     pushes anywhere else is an error. Name another one with
#     `--remote-name`.
#
#     When the repository exists on GitHub already, hub creates nothing. It
#     prints `existing repository: OWNER/NAME`, adds the remote for it and
#     fetches it, as the original hub did. The repository must be what hub
#     would have created: private, unless `--public` or `--internal` says
#     otherwise. Its description and homepage stay as they are.
#
#     The repository is created on the default host, unless NAME has a host
#     or is a URL. The URL of a new remote follows gh's `git_protocol`.
#
#     `hub create` runs in any work tree, including a linked one, but not in
#     a bare repository. `-h` is `--homepage` here, so only `--help` prints
#     this manual.
#
# EXIT STATUS
#     When git or gh fails, hub exits with its status. Otherwise, with `-o` or
#     `-c`, hub exits with the status of the browser or of the clipboard
#     tool.
#
# SEE ALSO
#     hub-init(1), hub-delete(1), hub-fork(1), hub(1), gh-repo-create(1)

hub_cmd_create() {
  local visibility=--private description='' homepage='' remote=origin push=0 browse=0 copy=0
  local host owner='' repo url branch rc=0 found there who what pushes have_remote=0
  local exists=''
  local -a operands=() cmd
  hub::normalize_opts dh '--description --homepage --remote-name' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -p | --private) visibility=--private ;;
      --public | --internal) visibility=$1 ;;
      -d | --description | -h | --homepage | --remote-name)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -d | --description) description=$2 ;;
          -h | --homepage) homepage=$2 ;;
          *) remote=$2 ;;
        esac
        shift
        ;;
      --push) push=1 ;;
      -o | --browse) browse=1 ;;
      -c | --copy) copy=1 ;;
      --help) hub::usage ;;
      --) shift && operands+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done
  ((${#operands[@]} <= 1)) \
    || hub::usage_error "unexpected argument: $(hub::shown "${operands[1]}")"

  hub::require_gh
  hub::require_repo
  if ((${#operands[@]} == 0)); then
    host=$(hub::host) && repo=$(hub::repo_name) || exit 1
  else
    # The default host first: a bad GH_HOST is the only message.
    host=$(hub::host) || exit 1
    if [[ ${operands[0]} == */* ]]; then
      read -r host owner repo < <(hub::parse_project "${operands[0]}")
    else
      repo=${operands[0]%.git}
    fi
  fi
  if ! hub::is_shorthand "${owner:+$owner/}$repo"; then
    hub::die "not a repository: $(hub::shown "${operands[0]-$repo}")" \
      '(use NAME, OWNER/NAME, HOST/OWNER/NAME or a repository URL)'
  fi
  # A kept remote's name goes to git push too: it must not read as an option.
  hub::valid_remote_name "$remote" || hub::die "not a remote name: $(hub::shown "$remote")"
  # A remote that points at the new repository already, as after hub init -g, is kept.
  if found=$(hub::remote_project "$remote"); then
    read -r there who what <<<"$found"
    if [[ $there == "$host" && ${what,,} == "${repo,,}" ]]; then
      [[ -n $owner ]] || owner=$(hub::login "$host") || exit 1
      # The push URL too: --push sends the branch there.
      pushes=$(hub::remote_project "$remote" push) || pushes=''
      [[ ${who,,} != "${owner,,}" || ${pushes,,} != "${found,,}" ]] || have_remote=1
    fi
  fi
  ((have_remote)) || hub::require_new_remote "$remote"
  if ((push)); then
    branch=$(hub::current_branch) || hub::die 'not on a branch (--push pushes the current branch)'
    git rev-parse --verify --quiet HEAD >/dev/null \
      || hub::die "$branch has no commits to push (commit first, or leave out --push)"
  fi
  [[ -n $owner ]] || owner=$(hub::login "$host") || exit 1
  url=$(hub::clone_url "$host" "$owner" "$repo")

  # Not gh's --source and --remote: gh refuses a linked or separate git directory.
  cmd=(repo create "$host/$owner/$repo" "$visibility")
  [[ -z $description ]] || cmd+=(--description "$description")
  [[ -z $homepage ]] || cmd+=(--homepage "$homepage")
  # A repository that is there already gets its remote, as in the original hub, and nothing is
  # created. GitHub answers for a renamed repository under its new name: that one is another.
  if found=$(hub::gh_query repo view "$host/$owner/$repo" --json nameWithOwner,visibility \
    --jq '.nameWithOwner + " " + .visibility') \
    && [[ ${found,,} == "${owner,,}/${repo,,} "* ]]; then
    what=${found##* }
    # Without an option the repository would have been private: one that is not is no stand-in
    # for it, and --push would publish the branch there.
    [[ ${what,,} == "${visibility#--}" ]] \
      || hub::die "$owner/$repo exists already and is ${what,,}" \
        "(use --${what,,} to take it as it is)"
    exists=1
    printf 'existing repository: %s\n' "${found%% *}"
  fi
  ((exists)) || hub::gh "${cmd[@]}" || exit
  if ((! have_remote)); then
    # A repository that was there has branches: git fetches them, as in the original hub.
    hub::git remote add ${exists:+-f} -- "$remote" "$url" || exit
  fi
  # Not gh's --push: from some layouts it mirrors every ref.
  if ((push)); then hub::git push --set-upstream "$remote" HEAD || exit; fi
  url=https://$host/$owner/$repo
  # Subshells, so that a missing clipboard tool or browser does not cancel the other action.
  if ((copy)); then (hub::copy "$url") || rc=$?; fi
  if ((browse)); then (hub::open_url "$url") || rc=$?; fi
  return "$rc"
}
