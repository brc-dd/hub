# shellcheck shell=bash
# NAME
#     hub-help - Show the manual of a command
#
# SYNOPSIS
#     hub help [COMMAND]
#     hub help hub-COMMAND
#     hub help GIT-HELP-ARGS...
#
# DESCRIPTION
#     Without arguments, prints git's help, then the commands hub provides or
#     extends. `hub help hub-COMMAND` prints hub's manual for a command, and
#     `hub help hub` prints hub's own.
#
#     `hub help COMMAND` does the same for a command git does not have, such
#     as `pull-request`. For a git command, also one that hub extends, it is
#     `git help COMMAND`: `hub help clone` shows git's manual, and `hub help
#     hub-clone` what hub adds to it.
#
#     Any other command line is plain `git help`.
#
# EXAMPLES
#     The manual of one of hub's commands:
#
#         $ hub help pull-request
#
#     git's manual for `fetch`, then hub's:
#
#         $ hub help fetch
#         > git help fetch
#         $ hub help hub-fetch
#
# NOTES
#     `hub COMMAND --help` prints the same manual for one of hub's commands,
#     and git's manual for a git command. Where hub was installed with its man
#     pages, `man hub` and `man hub-fetch` show them too.
#
# SEE ALSO
#     hub(1), git-help(1)

hub_cmd_help() {
  local file name=${1-}
  case $name in
    -h | --help) hub::usage ;;
  esac
  if (($# == 1)) && [[ $name == hub ]]; then
    hub::module_doc "$HUB_ROOT/bin/hub"
    return 0
  fi
  name=${name#hub-}
  # A git command keeps git's manual: hub's is under hub-NAME.
  if (($# == 1)) && [[ $name =~ ^[a-z][a-z0-9-]*$ && -f $HUB_LIB/cmd/$name.sh ]] \
    && { [[ $1 == hub-* ]] || ! _hub_help_is_git "$name"; }; then
    hub::module_doc "$HUB_LIB/cmd/$name.sh"
    return 0
  fi
  (($# == 0)) || hub::exec_git help "$@"
  git help
  printf '\nGitHub commands provided or extended by hub (hub help hub-COMMAND for details):\n\n'
  for file in "$HUB_LIB"/cmd/*.sh; do
    name=${file##*/}
    printf '   %-14s %s\n' "${name%.sh}" "$(hub::summary "$file")"
  done
}

# _hub_help_is_git NAME : NAME is one of git's own commands.
_hub_help_is_git() { [[ $'\n'$(git --list-cmds=main)$'\n' == *$'\n'"$1"$'\n'* ]]; }
