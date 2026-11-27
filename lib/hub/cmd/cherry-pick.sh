# shellcheck shell=bash
# Summary: Cherry-pick a commit from its GitHub URL.
# Usage: hub cherry-pick [GIT-CHERRY-PICK-OPTIONS...] (COMMIT-URL | USER@SHA | COMMIT)...
#
# A git command hub extends: git cherry-pick's options apply. Every operand before -- (or
# --end-of-options) that is the URL of a commit (.../commit/SHA) or of a pull request's commit
# (.../pull/N/commits/SHA) names that commit of the URL's repository: a short id is expanded
# through gh's API, the commit is fetched from the repository (through a remote that points at
# it, else its URL) without tags and without updating any ref, FETCH_HEAD included, and git
# cherry-pick gets the full id in the URL's place. USER@SHA, with 7 to 40 hex digits, names the
# commit SHA of USER's copy of the project (the project's repository name, on its host), unless
# git reads the word as a commit of this repository. The other words stay as given. SHA-256
# commit ids (64 hex digits) are not supported. Without such a URL or word, this is plain git
# cherry-pick.
#
#   $ hub cherry-pick https://github.com/jingweno/gh/commit/a319d88
#   > gh api --hostname github.com repos/jingweno/gh/commits/a319d88 --jq .sha
#   > git fetch --quiet --no-tags --refmap= --no-write-fetch-head -- \
#   >   https://github.com/jingweno/gh.git FULL-SHA
#   > git cherry-pick FULL-SHA
#   $ hub cherry-pick jingweno@a319d88
#   (the same, in a clone of any copy of gh)
#
# git's own manual: git cherry-pick --help

hub_cmd_cherry_pick() {
  local valued='-m --mainline --strategy -X --strategy-option --cleanup --empty'
  local i sha user project end=$#
  local -a args=("$@") urls=() hosts=() owners=() repos=() shas=() sources=()
  hub::scan "$valued -S=" "$@"
  for i in "${HUB_OPTIONS[@]}"; do
    case ${args[i]} in -- | --end-of-options) end=$i && break ;; esac
  done
  for i in "${HUB_OPERANDS[@]}"; do
    ((i < end)) || break
    if hub::patch_url "${args[i]}" && [[ -n ${HUB_URL[sha]-} ]]; then
      hosts[i]=${HUB_URL[host]} owners[i]=${HUB_URL[owner]} repos[i]=${HUB_URL[repo]}
      shas[i]=${HUB_URL[sha],,}
    elif [[ ${args[i]} =~ ^([^@]+)@([0-9a-fA-F]{7,40})$ ]]; then
      user=${BASH_REMATCH[1]} sha=${BASH_REMATCH[2],,}
      hub::is_owner "$user" || continue
      # A branch or a tag can have such a name: a word git reads as a commit is git's.
      ! hub::git_query rev-parse --verify --quiet --end-of-options "${args[i]}^{commit}" \
        >/dev/null || continue
      hub::require_repo
      project=$(hub::project) || exit 1
      hosts[i]=${project%% *} owners[i]=$user repos[i]=${project##* } shas[i]=$sha
    else
      continue
    fi
    urls+=("$i")
  done
  ((${#urls[@]})) || hub::exec_git cherry-pick "$@"
  hub::require_repo
  for i in "${urls[@]}"; do
    sha=${shas[i]}
    if ((${#sha} < 40)); then
      hub::require_gh
      sha=$(gh api --hostname "${hosts[i]}" \
        "repos/${owners[i]}/${repos[i]}/commits/$sha" --jq .sha) || exit
      sha=${sha,,}
      [[ $sha =~ ^[0-9a-f]{40}$ ]] || hub::die "no such commit: $(hub::shown "${args[i]}")"
    elif ((${#sha} > 40)); then
      hub::die "not a commit id: $(hub::shown "${args[i]}")"
    fi
    args[i]=$sha
    sources[i]=$(hub::fetch_source "${hosts[i]}" "${owners[i]}" "${repos[i]}")
  done
  for i in "${urls[@]}"; do
    hub::git fetch --quiet --no-tags --refmap= --no-write-fetch-head -- "${sources[i]}" \
      "${args[i]}" || exit
  done
  hub::exec_git cherry-pick "${args[@]}"
}
