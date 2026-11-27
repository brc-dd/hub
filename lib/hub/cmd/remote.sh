# shellcheck shell=bash
# NAME
#     hub-remote - Add a remote by its GitHub name
#
# SYNOPSIS
#     hub remote add [-p] [GIT-REMOTE-ADD-OPTIONS...] USER[/REPO]
#     hub remote add [-p] [GIT-REMOTE-ADD-OPTIONS...] NAME OWNER[/REPO]
#     hub remote set-url [-p] [--push] [--add] NAME OWNER[/REPO]
#
# DESCRIPTION
#     Extends `git remote`. hub puts a GitHub URL in the place of
#     `OWNER[/REPO]` and runs `git remote` with every other argument as typed.
#     Anything else is plain `git remote`.
#
#     With `USER[/REPO]` alone, the remote is named USER. `hub remote add
#     origin` adds your own copy of the repository as `origin`. Without REPO,
#     hub uses the project's repository name, or the directory's name when
#     there is no project.
#
# OPTIONS
#     -p
#         Use an ssh URL this time.
#
#     Every option of `git remote add` and `git remote set-url` is accepted.
#
# EXAMPLES
#     Add a contributor's copy of the project, or your own as `origin`:
#
#         $ hub remote add alice
#         > git remote add alice https://github.com/alice/REPO.git
#         $ hub remote add origin
#         > git remote add origin https://github.com/LOGIN/REPO.git
#
#     Name the remote yourself, or point it elsewhere later:
#
#         $ hub remote add upstream rails/rails
#         > git remote add upstream https://github.com/rails/rails.git
#         $ hub remote set-url -p upstream rails/rails
#         > git remote set-url upstream git@github.com:rails/rails.git
#
# NOTES
#     The URL is on the project's host, or on the default host when there is
#     no project. It follows gh's `git_protocol`.
#
#     hub passes the command line to git unchanged when the argument after
#     NAME is a URL or a word that git reads as a local path, for `set-url
#     --delete`, for `set-url` with an old URL, and for the other
#     subcommands.
#
# SEE ALSO
#     hub-fetch(1), hub-fork(1), hub-clone(1), hub(1), git-remote(1)

hub_cmd_remote() {
  local valued='' proto='' delete=0 sub=0 cmd slot name='' spec owner repo project host top w i
  local -a words=("$@") args=() ops=()
  # git remote takes -v before its subcommand.
  for w in "$@"; do
    [[ $w =~ ^-v+$ || (${#w} -ge 3 && --verbose == "$w"*) ]] \
      || [[ ${#w} -ge 6 && --no-verbose == "$w"* ]] || break
    ((sub += 1))
  done
  cmd=${words[sub]-}
  case $cmd in
    add) valued='-t --track -m --master' ;;
    set-url) ;;
    *) hub::exec_git remote "$@" ;;
  esac
  # hub's -p is dropped first, so no line handed to git, by hub::scan either, carries it.
  # shellcheck disable=SC2034  # hub::scan reads it
  local HUB_FLAG=''
  # shellcheck disable=SC2034
  ! hub::drop_flag p "$valued" "${words[@]:sub+1}" || proto=ssh HUB_FLAG=-p
  args=("${words[@]:0:sub+1}" "${HUB_ARGS[@]}")
  hub::scan "$valued" "${args[@]}"
  for i in "${HUB_OPTIONS[@]}"; do
    w=${args[i]}
    [[ $cmd != set-url || $w != --* || ${#w} -lt 3 || --delete != "$w"* ]] || delete=1
  done
  for i in "${HUB_OPERANDS[@]}"; do ((i <= sub)) || ops+=("$i"); done
  # With --delete the URL operand is a regular expression for git.
  ((delete == 0)) || hub::exec_git remote "${args[@]}"
  hub::git_query rev-parse --git-dir >/dev/null || hub::exec_git remote "${args[@]}"
  case $cmd:${#ops[@]} in
    add:1)
      # git remote add takes a name and a URL: one word is never a line of its own.
      slot=${ops[0]} name=${args[slot]%%/*}
      hub::is_owner "$name" || hub::exec_git remote "${args[@]}"
      [[ ${args[slot]} != */* ]] || hub::is_shorthand "${args[slot]%.git}" \
        || hub::exec_git remote "${args[@]}"
      ;;
    add:2 | set-url:2)
      slot=${ops[1]}
      spec=${args[slot]}
      # git resolves a relative path from the top of the work tree; one that exists here counts too.
      top=$(hub::toplevel) || top=$(hub::git_query rev-parse --absolute-git-dir)
      # x/..git and .git stay git's, as for clone; a remote's name still reads as an owner.
      if ! hub::is_shorthand "${spec%.git}" || hub::local_source "$spec" \
        || (cd "$top" && hub::local_source "$spec") \
        || { [[ $spec != */* ]] && ! hub::is_owner "$spec"; } || hub::rewritten "$spec"; then
        hub::exec_git remote "${args[@]}"
      fi
      ;;
    *) hub::exec_git remote "${args[@]}" ;;
  esac
  spec=${args[slot]}
  # hub::repo_name also refuses an invalid GH_REPO.
  repo=$(hub::repo_name) || exit 1
  project=$(hub::project 2>/dev/null)
  host=${project%% *}
  [[ -n $host ]] || host=$(hub::host) || exit 1
  if [[ $spec == */* ]]; then
    owner=${spec%%/*} repo=${spec#*/}
    repo=${repo%.git}
  else
    owner=$spec
    # origin alone means your own copy.
    if [[ $name == origin ]]; then owner=$(hub::login "$host") || exit 1; fi
  fi
  hub::exec_git remote "${args[@]:0:slot}" ${name:+"$name"} \
    "$(hub::clone_url "$host" "$owner" "$repo" "$proto")" "${args[@]:slot+1}"
}
