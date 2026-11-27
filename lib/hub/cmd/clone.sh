# shellcheck shell=bash
# NAME
#     hub-clone - Clone a GitHub repository by its name
#
# SYNOPSIS
#     hub clone [-p] [GIT-CLONE-OPTIONS...] [OWNER/]REPO [DIR]
#
# DESCRIPTION
#     Extends `git clone`. When the repository is `OWNER/REPO`, or `REPO` for
#     one of your own, hub replaces the name with the repository's GitHub URL
#     and runs `git clone` with every other argument as typed. `REPO.wiki` is
#     the repository's wiki. Anything else is plain `git clone`.
#
#     The URL is on the default host. It is https, or ssh when gh's
#     `git_protocol` is ssh. hub(1) describes both.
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
#     hub does not check that the repository exists. It asks gh for the
#     `git_protocol` setting, unless you pass `-p`, and for your login when
#     the name is `REPO` alone.
#
#     A name that git reads as a local repository stays a path: an existing
#     path, `NAME.git` that holds a repository, or a `NAME.bundle` file. So
#     does `HOST/OWNER/REPO`. To clone your GitHub repository when a path of
#     its name exists here, write `LOGIN/NAME`. To clone from another host,
#     set `GH_HOST` or give the URL.
#
#     With a URL, `-p` has no effect.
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
  # shellcheck disable=SC2034  # hub::scan reads it
  local HUB_FLAG=''
  # shellcheck disable=SC2034
  ! hub::drop_flag p "$valued" "$@" || protocol=ssh HUB_FLAG=-p
  line=("${HUB_ARGS[@]}")
  hub::scan "$valued" "${line[@]}"
  ((${#HUB_OPERANDS[@]})) || hub::exec_git clone "${line[@]}"
  i=${HUB_OPERANDS[0]}
  repo=${line[i]%.git}
  # A word that git rewrites through url.BASE.insteadOf names another repository to git.
  if ! hub::is_shorthand "$repo" || hub::local_source "${line[i]}" bundle \
    || hub::rewritten "${line[i]}"; then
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
