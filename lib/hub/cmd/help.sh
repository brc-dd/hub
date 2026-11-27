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
#     Without arguments, prints git's help, and then the list of hub's
#     commands. `hub help hub-COMMAND` prints hub's manual for a command, and
#     `hub help hub` prints the manual of hub itself.
#
#     `hub help COMMAND` does the same for a command git does not have, such
#     as `pull-request`. For a git command, including one that hub extends,
#     it runs `git help COMMAND`. So `hub help clone` shows git's manual, and
#     `hub help hub-clone` shows what hub adds to it.
#
#     hub passes any other command line to `git help` unchanged.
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
#     `hub COMMAND --help` prints the same manual for hub's own commands and
#     for gh's commands. For a git command that hub extends, it shows git's
#     manual, as `git COMMAND --help` does.
#
#     `hub --help` and `hub -h` mean `hub help`.
#
#     When hub was installed with its man pages, `man hub` and `man hub-fetch`
#     show the manuals too.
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
