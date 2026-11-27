# shellcheck shell=bash
# NAME
#     hub-alias - Show how to alias git to hub
#
# SYNOPSIS
#     hub alias [-s] [SHELL]
#
# DESCRIPTION
#     Prints the line that makes your interactive shell run hub when you type
#     `git`, and the startup file to put it in. hub writes nothing itself.
#
#     SHELL is `bash`, `zsh`, `sh`, `ksh`, `dash`, `fish`, `csh` or `tcsh`. The
#     default is the name of `$SHELL`.
#
#     git ignores a git alias that has the name of a git command, so a shell
#     alias is how hub sees `git clone`. The alias exists only in interactive
#     shells, and scripts keep running plain git. csh and tcsh are the
#     exception: they read their startup file for scripts too.
#
# OPTIONS
#     -s
#         Print only the alias, for `eval`.
#
# EXAMPLES
#     The instructions for your shell:
#
#         $ hub alias
#         # Add this line to ~/.zshrc, after the lines that set up PATH:
#         eval "$(hub alias -s zsh)"
#
#     The alias itself:
#
#         $ hub alias -s zsh
#         alias git=hub
#
# NOTES
#     bash reads `~/.bashrc` in an interactive shell that is not a login
#     shell. A terminal on macOS starts a login shell, which reads
#     `~/.bash_profile` instead.
#
#     The line for fish starts with `status is-interactive`, because fish
#     reads its startup file for scripts too.
#
# SEE ALSO
#     hub(1)

hub_cmd_alias() {
  local script=0 rc alias='alias git=hub' line
  local -a shells=()
  hub::normalize_opts '' '' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -s) script=1 ;;
      -h | --help) hub::usage ;;
      --) shift && shells+=("$@") && break ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) shells+=("$1") ;;
    esac
    shift
  done
  ((${#shells[@]} <= 1)) || hub::usage_error "unexpected argument: $(hub::shown "${shells[1]}")"
  set -- "${shells[0]:-${SHELL##*/}}"
  [[ -n $1 ]] || hub::die 'cannot tell your shell from SHELL (name it: hub alias SHELL)'
  line="eval \"\$(hub alias -s $1)\""
  # shellcheck disable=SC2088  # the ~ is for the reader
  case $1 in
    # A login shell, which a macOS terminal starts, reads ~/.bash_profile and not ~/.bashrc.
    bash) rc='~/.bashrc (on macOS, ~/.bash_profile)' ;;
    zsh | ksh) rc="~/.${1}rc" ;;
    sh | dash) rc='~/.profile' ;;
    # fish reads config.fish for scripts too: the alias is for the interactive shell.
    fish)
      rc='~/.config/fish/config.fish'
      line='status is-interactive; and hub alias -s fish | source'
      ;;
    csh | tcsh) rc="~/.${1}rc" alias='alias git hub' line="eval \"\`hub alias -s $1\`\"" ;;
    *)
      local known='bash, zsh, sh, ksh, dash, fish, csh, tcsh'
      hub::die "unsupported shell: $(hub::shown "$1") (use one of $known)"
      ;;
  esac
  if ((script)); then
    printf '%s\n' "$alias"
  else
    printf '# Add this line to %s, after the lines that set up PATH:\n%s\n' "$rc" "$line"
  fi
}
