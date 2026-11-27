# shellcheck shell=bash
# NAME
#     hub-fetch - Fetch from other users' copies of the project
#
# SYNOPSIS
#     hub fetch [GIT-FETCH-OPTIONS...] USER [REFSPEC...]
#     hub fetch [GIT-FETCH-OPTIONS...] USER,USER...
#     hub fetch [GIT-FETCH-OPTIONS...] --multiple USER...
#
# DESCRIPTION
#     Extends `git fetch`. When the repository argument is a GitHub user's
#     name and no remote has that name, hub adds that user's copy of the
#     project as the remote USER. Then it runs `git fetch` with the command
#     line as typed. Anything else is plain `git fetch`.
#
#     The user's copy is the repository under USER that has the project's
#     name, on the project's host. Without a project, hub uses the
#     directory's name and the default host.
#
#     A comma-separated list, or `--multiple` with several names, fetches from
#     all of them in one command. hub adds the remotes that are missing first.
#
#     Every option of `git fetch` is accepted.
#
# EXAMPLES
#     Fetch a contributor's branches:
#
#         $ hub fetch alice
#         > git remote add alice https://github.com/alice/REPO.git
#         > git fetch alice
#
#     Fetch from two contributors and from origin, pruning deleted branches:
#
#         $ hub fetch --prune alice,bob,origin
#         > git remote add alice https://github.com/alice/REPO.git
#         > git remote add bob https://github.com/bob/REPO.git
#         > git fetch --multiple --prune alice bob origin
#
# NOTES
#     hub asks gh whether the copy exists before it adds any remote. It adds
#     the remote before git runs, even with `--dry-run`. The remote's URL
#     follows gh's `git_protocol`.
#
#     Names that are remotes or remote groups already stay as they are. A name
#     that differs from a remote's name only in case is an error. Use the
#     remote's spelling.
#
#     hub passes the command line to git unchanged when it has `--all`,
#     `--no-multiple`, `-m` or an abbreviated `--multiple`, and when it names
#     no repository.
#
# SEE ALSO
#     hub-remote(1), hub-sync(1), hub(1), git-fetch(1)

hub_cmd_fetch() {
  local valued='--depth --deepen --shallow-since --shallow-exclude --refmap -j --jobs -o'
  valued+=' --server-option --upload-pack --negotiation-tip --filter'
  local op name user other project host repo protocol out top multiple=0
  local -a args=("$@") members=() missing=()
  hub::scan "$valued" "$@"
  ((${#HUB_OPERANDS[@]})) || hub::exec_git fetch "$@"
  if _hub_fetch_git_only "$@"; then hub::exec_git fetch "$@"; fi
  for op in "${HUB_OPTIONS[@]}"; do [[ ${args[op]} != --multiple ]] || multiple=1; done
  op=${HUB_OPERANDS[0]} name=${args[op]}
  hub::git_query rev-parse --git-dir >/dev/null || hub::exec_git fetch "$@"
  top=$(hub::toplevel) || top=$(hub::git_query rev-parse --absolute-git-dir)
  if ((multiple)); then
    # git reads every operand as a remote or a group.
    for user in "${HUB_OPERANDS[@]}"; do members+=("${args[user]}"); done
  else
    # git prints the word unchanged unless it is a remote or an insteadOf rewrite.
    if _hub_fetch_remote "$name" || _hub_fetch_local "$top" "$name" \
      || [[ $(hub::git_query ls-remote --get-url -- "$name") != "$name" ]]; then
      hub::exec_git fetch "$@"
    fi
    # read would stop at a newline and drop the rest of the list.
    [[ $name != *$'\n'* ]] || hub::exec_git fetch "$@"
    # A URL or host:path is one destination; no remote name or login has a colon.
    [[ $name != *:* ]] || hub::exec_git fetch "$@"
    if [[ $name == *,* ]]; then
      [[ $name != ,* && $name != *, && $name != *,,* ]] \
        || hub::die "empty name in the list: $(hub::shown "$name")"
      IFS=, read -r -a members <<<"$name"
      for user in "${members[@]}"; do
        [[ $user != -* ]] || hub::die "not a remote name: $(hub::shown "$user")" \
          '(write options outside the list)'
      done
    else
      members=("$name")
    fi
  fi
  for user in "${members[@]}"; do
    _hub_fetch_remote "$user" && continue
    hub::is_owner "$user" || hub::exec_git fetch "$@"
    # With --multiple git takes no path: a directory of that name is not in the way.
    ((multiple)) || ! _hub_fetch_local "$top" "$user" || hub::exec_git fetch "$@"
    # A member of --multiple that an insteadOf rule rewrites is no login either.
    ((! multiple)) || [[ $(hub::git_query ls-remote --get-url -- "$user") == "$user" ]] \
      || hub::exec_git fetch "$@"
    # GitHub logins ignore case, git's remote names do not.
    while read -r other; do
      [[ ${other,,} != "${user,,}" ]] \
        || hub::die "$user is not a remote, but $other is (use $other)"
    done < <(hub::remotes)
    ! hub::git_query config --get "remotes.$user" >/dev/null \
      || hub::die "$user is not a remote group, but ${user,,} is (use ${user,,})"
    for other in "${missing[@]}"; do
      [[ $other == "$user" || ${other,,} != "${user,,}" ]] \
        || hub::die "$(hub::shown "$other") is listed twice as $(hub::shown "$user")" \
          '(use one spelling)'
    done
    [[ " ${missing[*]} " == *" $user "* ]] || missing+=("$user")
  done
  if ((${#missing[@]})); then
    hub::require_gh
    if project=$(hub::project 2>/dev/null); then
      host=${project%% *} repo=${project##* }
    else
      host=$(hub::host) && repo=$(hub::repo_name) || exit 1
    fi
    for user in "${missing[@]}"; do
      out=$(gh repo view "$host/$user/$repo" --json name 2>&1) && continue
      # gh's answer for a missing repository; an auth or network failure is relayed as it is.
      [[ $out == *'Could not resolve to a Repository'* ]] || { printf '%s\n' "$out" >&2 && exit 1; }
      hub::die "$user is not a remote, and $host/$user/$repo does not exist"
    done
    protocol=$(hub::protocol "$host")
    for user in "${missing[@]}"; do
      hub::git remote add "$user" "$(hub::clone_url "$host" "$user" "$repo" "$protocol")" || exit
    done
  fi
  ((multiple == 0 && ${#members[@]} > 1)) || hub::exec_git fetch "$@"
  hub::exec_git fetch --multiple "${args[@]:0:op}" "${members[@]}" "${args[@]:op+1}"
}

# _hub_fetch_remote NAME : NAME is a remote or a remote group.
_hub_fetch_remote() {
  # git config ignores case in the key; git fetch takes a group only by its lowercase key.
  hub::remote_exists "$1" \
    || { [[ $1 == "${1,,}" ]] && hub::git_query config --get "remotes.$1" >/dev/null; }
}

# _hub_fetch_local TOP NAME : git would read NAME as a local repository, from here or from TOP.
_hub_fetch_local() {
  # git resolves a relative path from the top of the work tree; one that exists here counts too.
  hub::local_source "$2" || (cd "$1" && hub::local_source "$2")
}

# _hub_fetch_git_only ARGS... : one of the option words (HUB_OPTIONS) makes the line git's.
_hub_fetch_git_only() {
  local i word name
  local -a args=("$@")
  for i in "${HUB_OPTIONS[@]}"; do
    word=${args[i]%%=*}
    case $word in
      # --multiple in full, without a value, is the form hub reads.
      --recurse-submodules) ;;
      --multiple) [[ ${args[i]} == --multiple ]] || return 0 ;;
      --?*)
        # git expands abbreviations (--mul); the last two are hidden and take a separate value.
        for name in --multiple --no-multiple --all --submodule-prefix \
          --recurse-submodules-default; do
          [[ $name != "$word"* ]] || return 0
        done
        ;;
      # -qm is --multiple. An attached value spelled with m also sends the line to git.
      -?*) [[ $word != *m* ]] || return 0 ;;
    esac
  done
  return 1
}
