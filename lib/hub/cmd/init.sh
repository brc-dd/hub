# shellcheck shell=bash
# NAME
#     hub-init - Run git init and add your GitHub repository as origin
#
# SYNOPSIS
#     hub init -g [GIT-INIT-OPTIONS...] [DIR]
#
# DESCRIPTION
#     Extends `git init`. With `-g`, hub runs `git init`, then adds the remote
#     `origin` for `LOGIN/NAME`. LOGIN is your login, and NAME is the name of
#     the directory, DIR or the current one. Without `-g` this is plain `git
#     init`.
#
#     hub creates nothing on GitHub. `hub create` does that.
#
# OPTIONS
#     -g
#         Add the remote `origin` for `LOGIN/NAME`, where NAME is the
#         directory's name.
#
#     Every option of `git init` is accepted.
#
# EXAMPLES
#     Turn the current directory into a repository:
#
#         $ hub init -g
#         > git init
#         > git remote add -- origin https://github.com/LOGIN/NAME.git
#
#     Start a new project in its own directory:
#
#         $ hub init -g -b main dotfiles
#         > git init -b main dotfiles
#         > git -C dotfiles remote add -- origin \
#             https://github.com/LOGIN/dotfiles.git
#
# NOTES
#     The repository is on the default host, and the URL follows gh's
#     `git_protocol`. hub drops a `.git` suffix from the directory's name, and
#     turns characters that GitHub does not take in a name into hyphens.
#
#     hub reads your login before it creates anything. In a repository that
#     has an `origin` already, `git init` still runs, and git then refuses to
#     add the remote.
#
#     With `-g`, write git's options in full and one by one. hub stops at an
#     abbreviated option that takes a value, such as `--templ DIR`, and at a
#     cluster such as `-qb main`. git would create the repository and leave
#     the remote out.
#
# SEE ALSO
#     hub-create(1), hub-remote(1), hub(1), git-init(1)

hub_cmd_init() {
  local valued='--template --separate-git-dir --object-format --ref-format -b --initial-branch'
  local dir=. top host login name
  local -a line at=()
  # shellcheck disable=SC2034  # hub::scan reads it
  local HUB_FLAG=-g
  hub::drop_flag g "$valued" "$@" || hub::exec_git init "$@"
  line=("${HUB_ARGS[@]}")
  # Help is git's, without hub's -g. For any other line it cannot read hub stops (HUB_FLAG):
  # git would create the repository and leave the remote out without a word.
  hub::scan "$valued" "${line[@]}"
  # git init takes one directory: for more, its usage is the answer.
  ((${#HUB_OPERANDS[@]} <= 1)) || hub::exec_git init "${line[@]}"
  if ((${#HUB_OPERANDS[@]})); then
    dir=${line[HUB_OPERANDS[0]]}
    at=(-C "$dir")
  fi
  # git init creates a missing directory: its name is then the last part of the word.
  if [[ -d $dir ]]; then
    # With ./ in front, cd reads neither - as the previous directory nor CDPATH.
    top=$dir && [[ $top == /* ]] || top=./$top
    top=$(cd -- "$top" && pwd -P) || exit 1
  else
    top=${dir%"${dir##*[!/]}"}
  fi
  name=${top##*/} && name=${name%.git}
  name=${name//[^A-Za-z0-9_.-]/-}
  if ! hub::is_shorthand "$name"; then
    # The directory's own name, not the word typed: . says nothing.
    name=${top##*/}
    hub::die "cannot name a repository after $(hub::shown "${name:-$top}")" \
      '(run git init, then git remote add origin URL)'
  fi
  # The login first: without it nothing is created.
  host=$(hub::host) && login=$(hub::login "$host") || exit 1
  hub::git init "${line[@]}" || exit
  hub::git "${at[@]}" remote add -- origin "$(hub::clone_url "$host" "$login" "$name")"
}
