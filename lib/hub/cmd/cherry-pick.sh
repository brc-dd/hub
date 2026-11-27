# shellcheck shell=bash
# NAME
#     hub-cherry-pick - Cherry-pick a commit by its GitHub URL
#
# SYNOPSIS
#     hub cherry-pick [GIT-CHERRY-PICK-OPTIONS...]
#                     (COMMIT-URL | USER@SHA | COMMIT)...
#
# DESCRIPTION
#     Extends `git cherry-pick`. hub fetches each commit that you name by URL
#     or as `USER@SHA`, and gives `git cherry-pick` the commit's full id in
#     its place. Everything else stays as typed. Without a URL or `USER@SHA`,
#     this is plain `git cherry-pick`.
#
#     hub reads these forms:
#
#         https://github.com/OWNER/REPO/commit/SHA
#         https://github.com/OWNER/REPO/pull/N/commits/SHA
#         USER@SHA
#
#     `USER@SHA` is the commit SHA in USER's copy of the project. SHA has 7 to
#     40 hex digits.
#
#     Every option of `git cherry-pick` is accepted.
#
# EXAMPLES
#     Pick a commit from a contributor's fork:
#
#         $ hub cherry-pick https://github.com/jingweno/gh/commit/a319d88
#         > gh api --hostname github.com repos/jingweno/gh/commits/a319d88 \
#             --jq .sha
#         > git fetch --quiet --no-tags --refmap= --no-write-fetch-head -- \
#             https://github.com/jingweno/gh.git FULL-SHA
#         > git cherry-pick FULL-SHA
#
#     The same, in a clone of the project or of any copy of it:
#
#         $ hub cherry-pick jingweno@a319d88
#
# NOTES
#     hub fetches the commit through a remote that points at its repository,
#     or from the repository's URL when there is no such remote. The fetch
#     brings no tags and changes no ref, not even `FETCH_HEAD`. No remote is
#     added. hub expands a short id through gh's API.
#
#     hub leaves a `USER@SHA` word to git when git reads it as a commit of
#     this repository. A branch of that name is one example. SHA-256 commit
#     ids are not supported.
#
# SEE ALSO
#     hub-am(1), hub-merge(1), hub(1), git-cherry-pick(1)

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
      # The API takes a branch or tag of that name too: only the id that was typed will do.
      [[ $sha =~ ^[0-9a-f]{40}$ && $sha == "${shas[i],,}"* ]] \
        || hub::die "no such commit: $(hub::shown "${args[i]}")"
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
