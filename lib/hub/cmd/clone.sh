# shellcheck shell=bash
# NAME
#     hub-clone - Clone a GitHub repository by its name
#
# SYNOPSIS
#     hub clone [-p] [GIT-CLONE-OPTIONS...] [OWNER/]REPO [DIR]
#
# DESCRIPTION
#     Extends `git clone`. When the repository is `OWNER/REPO`, or `REPO` for
#     one of your own, hub puts its GitHub URL in its place and runs `git
#     clone` with every other argument as typed. `REPO.wiki` is the
#     repository's wiki. Anything else is plain `git clone`.
#
#     The URL is on the default host and is https, or ssh when gh's
#     `git_protocol` is ssh (`gh config set git_protocol ssh`).
#
# OPTIONS
#     -p
#         Clone over ssh this time.
#
#     Every option of `git clone` is accepted.
#
# EXAMPLES
#     Clone someone's repository:
#
#         $ hub clone rtomayko/ronn
#         > git clone https://github.com/rtomayko/ronn.git
#
#     Clone one of your own over ssh, without its history:
#
#         $ hub clone -p dotfiles --depth 1
#         > git clone git@github.com:LOGIN/dotfiles.git --depth 1
#
# NOTES
#     hub asks gh only for your login, and only for `REPO` alone. Nothing is
#     looked up on GitHub.
#
#     A URL, a path, `HOST/OWNER/REPO`, and a name git reads as a local
#     repository (an existing path, `NAME.git` holding a repository, a
#     `NAME.bundle` file) stay git's. Write `./NAME` to clone a local
#     repository named like a GitHub one.
#
# SEE ALSO
#     hub-fork(1), hub-remote(1), hub(1), git-clone(1)

hub_cmd_clone() {
  local -a table=(-o --origin -b --branch -u --upload-pack --reference --reference-if-able
    --separate-git-dir --depth --shallow-since --shallow-exclude -j --jobs --template -c
    --config --filter --bundle-uri --server-option --ref-format --revision)
  local valued="${table[*]}" repo owner host protocol="" i
  local -a line
  # hub's -p is dropped first, so no line handed to git, by hub::scan either, carries it.
  ! hub::drop_flag p "$valued" "$@" || protocol=ssh
  line=("${HUB_ARGS[@]}")
  hub::scan "$valued" "${line[@]}"
  ((${#HUB_OPERANDS[@]})) || hub::exec_git clone "${line[@]}"
  i=${HUB_OPERANDS[0]}
  repo=${line[i]%.git}
  if ! hub::is_shorthand "$repo" || hub::local_source "${line[i]}" bundle; then
    hub::exec_git clone "${line[@]}"
  fi
  host=$(hub::host) || exit 1
  if [[ $repo == */* ]]; then
    owner=${repo%%/*} repo=${repo#*/}
  else
    owner=$(hub::login "$host") || exit 1
  fi
  line[i]=$(hub::clone_url "$host" "$owner" "$repo" "$protocol")
  hub::exec_git clone "${line[@]}"
}
