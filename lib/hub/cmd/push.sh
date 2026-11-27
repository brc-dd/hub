# shellcheck shell=bash
# NAME
#     hub-push - Push to several remotes with one command
#
# SYNOPSIS
#     hub push [GIT-PUSH-OPTIONS...] REMOTE1,REMOTE2[,...] [GIT-PUSH-ARGS...]
#
# DESCRIPTION
#     Extends `git push`. When the repository is a comma-separated list of
#     remotes, hub runs `git push` once per remote, in order, with the other
#     arguments as typed. It stops at the first push that fails. The remotes
#     before it keep what they got. Anything else is plain `git push`.
#
#     When the list is the only argument that is not an option, hub pushes the
#     current branch under its own name.
#
#     Every option of `git push` is accepted.
#
# EXAMPLES
#     Push the current branch to two remotes:
#
#         $ hub push origin,staging
#         > git push origin HEAD
#         > git push staging HEAD
#
#     Force-push a branch under another name:
#
#         $ hub push -f origin,staging main:release
#         > git push -f origin main:release
#         > git push -f staging main:release
#
# NOTES
#     hub checks that every name in the list is a remote before it pushes
#     anything.
#
#     hub does not add the current branch when an option chooses what to push
#     (`--all`, `--branches`, `--mirror`, `--tags`, `--delete`), or when the
#     remote does (`remote.NAME.push`, `remote.NAME.mirror`).
#
#     A remote, a path or a URL with a comma in its name is one destination.
#
# SEE ALSO
#     hub(1), git-push(1)

hub_cmd_push() {
  local valued='-o --push-option --repo --receive-pack --exec --recurse-submodules'
  local -a args=("$@") remotes=() heads=() flags=()
  local list rest remote at top head=0 i
  hub::scan "$valued" "$@"
  ((${#HUB_OPERANDS[@]})) || hub::exec_git push "$@"
  at=${HUB_OPERANDS[0]} list=${args[at]}
  [[ $list == *,* && $list != *:* ]] || hub::exec_git push "$@"
  for i in "${HUB_OPTIONS[@]}"; do flags+=("${args[i]}"); done
  # Outside a repository git says so itself.
  hub::git_query rev-parse --git-dir >/dev/null || hub::exec_git push "$@"
  # git resolves a relative path from the top of the work tree; one that exists here counts too.
  top=$(hub::toplevel) || top=$(hub::git_query rev-parse --absolute-git-dir)
  # git prints the word unchanged unless it is a remote or an insteadOf rewrite.
  if hub::remote_exists "$list" || hub::local_source "$list" \
    || (cd "$top" && hub::local_source "$list") \
    || [[ $(hub::git_query ls-remote --get-url -- "$list") != "$list" ]]; then
    hub::exec_git push "$@"
  fi
  if ((${#HUB_OPERANDS[@]} == 1)) && ! _hub_push_chooses_refs "${flags[@]}"; then head=1; fi
  rest=$list,
  while [[ -n $rest ]]; do
    remote=${rest%%,*} rest=${rest#*,}
    [[ -n $remote ]] || hub::die "empty name in the list: $(hub::shown "$list")"
    [[ $remote != -* ]] \
      || hub::die "not a remote name: $(hub::shown "$remote")" '(write options outside the list)'
    hub::remote_exists "$remote" || hub::die "not a remote: $(hub::shown "$remote")"
    remotes+=("$remote")
    # git push REMOTE uses the remote's own refspecs, and refuses any refspec for a mirror.
    if ((head)) && [[ $(hub::git_query config --type=bool remote."$remote".mirror) != true ]] \
      && ! hub::git_query config --get-all remote."$remote".push >/dev/null; then
      heads+=(HEAD)
    else
      heads+=('')
    fi
  done
  for i in "${!remotes[@]}"; do
    args[at]=${remotes[i]}
    hub::git push "${args[@]}" ${heads[i]:+"${heads[i]}"} || return
  done
}

# _hub_push_chooses_refs FLAGS... : a flag picks the refs itself and no later --no-FLAG cancels
# it, so HEAD is not added.
_hub_push_chooses_refs() {
  local word name long mode chosen=' '
  for word; do
    case $word in
      --?*)
        # git expands abbreviations (--del, --no-al).
        name=${word%%=*}
        for long in --all --branches --mirror --tags --delete; do
          # --branches is git's alias of --all: one mode.
          mode=${long/#--branches/--all}
          if [[ $name == --no-?* && $long == "--${name#--no-}"* ]]; then
            chosen=${chosen// $mode / }
          elif [[ $long == "$name"* && $chosen != *" $mode "* ]]; then
            chosen+="$mode "
          fi
        done
        ;;
      # -o takes the rest of the cluster as its value.
      -*) [[ ${word%%o*} != -*d* || $chosen == *' --delete '* ]] || chosen+='--delete ' ;;
    esac
  done
  [[ -n ${chosen// /} ]]
}
