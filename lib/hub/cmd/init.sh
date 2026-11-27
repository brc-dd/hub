# shellcheck shell=bash
# Summary: Create a repository with your GitHub repository as its origin.
# Usage: hub init -g [GIT-INIT-OPTIONS...] [DIR]
#
# A git command hub extends: git init's options apply. With -g, hub runs git init without it,
# then adds the remote origin for LOGIN/NAME on the default host (GH_HOST, else the one host gh
# is logged in to, else github.com). LOGIN is your login, and NAME is the name of the directory,
# DIR or the current one, without a .git suffix. Nothing is created on GitHub: hub create does
# that. The URL uses gh's git_protocol for the host (gh config set git_protocol ssh), else
# https. Without -g, this is plain git init.
#
# Options:
#   -g   Add the remote origin for your GitHub repository of the directory's name.
#
#   $ hub init -g
#   > git init
#   > git remote add -- origin https://github.com/LOGIN/NAME.git
#   $ hub init -g -b main dotfiles
#   > git init -b main dotfiles
#   > git -C dotfiles remote add -- origin https://github.com/LOGIN/dotfiles.git
#
# git's own manual: git init --help

hub_cmd_init() {
  local valued='--template --separate-git-dir --object-format --ref-format -b --initial-branch'
  local dir=. top host login name
  local -a line at=()
  hub::drop_flag g "$valued" "$@" || hub::exec_git init "$@"
  line=("${HUB_ARGS[@]}")
  hub::scan "$valued" "${line[@]}"
  # git init takes one directory: for more, its usage is the answer.
  ((${#HUB_OPERANDS[@]} <= 1)) || hub::exec_git init "${line[@]}"
  if ((${#HUB_OPERANDS[@]})); then
    dir=${line[HUB_OPERANDS[0]]}
    at=(-C "$dir")
  fi
  # git init creates a missing directory: its name is then the last part of the word.
  if [[ -d $dir ]]; then
    top=$(cd -- "$dir" && pwd -P) || exit 1
  else
    top=${dir%"${dir##*[!/]}"}
  fi
  name=${top##*/} && name=${name%.git}
  name=${name//[^A-Za-z0-9_.-]/-}
  hub::is_shorthand "$name" || hub::die "cannot name a repository after $(hub::shown "$dir")" \
    '(run git init, then git remote add origin URL)'
  # The login first: without it nothing is created.
  host=$(hub::host) && login=$(hub::login "$host") || exit 1
  hub::git init "${line[@]}" || exit
  hub::git "${at[@]}" remote add -- origin "$(hub::clone_url "$host" "$login" "$name")"
}
