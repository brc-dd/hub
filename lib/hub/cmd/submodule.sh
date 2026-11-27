# shellcheck shell=bash
# NAME
#     hub-submodule - Add a GitHub repository as a submodule by its name
#
# SYNOPSIS
#     hub submodule add [-p] [GIT-SUBMODULE-ADD-OPTIONS...] [OWNER/]REPO [PATH]
#
# DESCRIPTION
#     Extends `git submodule`. When the repository of `submodule add` is
#     `OWNER/REPO`, or `REPO` for one of your own, hub replaces the name with
#     the repository's GitHub URL and runs `git submodule add` with every
#     other argument as typed. Anything else is plain `git submodule`,
#     including the other subcommands.
#
#     The URL is on the default host. It is https, or ssh when gh's
#     `git_protocol` is ssh.
#
# OPTIONS
#     -p
#         Use an ssh URL this time.
#
#     Every option of `git submodule add` is accepted.
#
# EXAMPLES
#     Add a library under `vendor`:
#
#         $ hub submodule add rtomayko/ronn vendor/ronn
#         > git submodule add https://github.com/rtomayko/ronn.git vendor/ronn
#
#     Add one of your own repositories over ssh, at a branch:
#
#         $ hub submodule add -p -b main dotfiles
#         > git submodule add -b main git@github.com:LOGIN/dotfiles.git
#
# NOTES
#     For the repository, git itself takes only a URL, an absolute path, or a
#     path that starts with `./` or `../`. hub passes those to git unchanged.
#
# SEE ALSO
#     hub-clone(1), hub-remote(1), hub(1), git-submodule(1)

hub_cmd_submodule() {
  local valued='-b --branch --name --reference --ref-format --depth'
  local protocol='' sub=0 word repo owner host i slot=-1
  local -a words=("$@") args
  # git submodule takes --quiet and --cached before its subcommand.
  for word; do
    [[ $word == -q || $word == --quiet || $word == --cached ]] || break
    ((sub += 1))
  done
  [[ ${words[sub]-} == add ]] || hub::exec_git submodule "$@"
  # hub's -p is dropped first, so no line handed to git, by hub::scan either, carries it.
  # shellcheck disable=SC2034  # hub::scan reads it
  local HUB_FLAG=''
  # shellcheck disable=SC2034
  ! hub::drop_flag p "$valued" "${words[@]:sub+1}" || protocol=ssh HUB_FLAG=-p
  args=("${words[@]:0:sub+1}" "${HUB_ARGS[@]}")
  hub::scan "$valued" "${args[@]}"
  for i in "${HUB_OPERANDS[@]}"; do
    if ((i > sub)); then slot=$i && break; fi
  done
  ((slot >= 0)) || hub::exec_git submodule "${args[@]}"
  repo=${args[slot]%.git}
  hub::is_shorthand "$repo" || hub::exec_git submodule "${args[@]}"
  host=$(hub::host) || exit 1
  if [[ $repo == */* ]]; then
    owner=${repo%%/*} repo=${repo#*/}
  else
    owner=$(hub::login "$host") || exit 1
  fi
  args[slot]=$(hub::clone_url "$host" "$owner" "$repo" "$protocol")
  hub::exec_git submodule "${args[@]}"
}
