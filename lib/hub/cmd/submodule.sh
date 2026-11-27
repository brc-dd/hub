# shellcheck shell=bash
# Summary: Add a GitHub repository as a submodule by its [OWNER/]REPO name.
# Usage: hub submodule add [-p] [GIT-SUBMODULE-ADD-OPTIONS...] [OWNER/]REPO [PATH]
#
# A git command hub extends: git submodule's options apply. When the repository operand of
# submodule add is a shorthand, OWNER/REPO or REPO (one of your own repositories), hub replaces
# it with its clone URL on the default host and runs git submodule add with every other argument
# in place. git itself takes only a URL, an absolute path or a path that starts with ./ or ../
# there, so those stay git's, and so do the other subcommands. The URL uses gh's git_protocol
# for the host (gh config set git_protocol ssh), else https.
#
# Options:
#   -p   Use an ssh URL this time.
#
#   $ hub submodule add jingweno/gh vendor/gh
#   > git submodule add https://github.com/jingweno/gh.git vendor/gh
#   $ hub submodule add -p -b main dotfiles
#   > git submodule add -b main git@github.com:LOGIN/dotfiles.git
#
# git's own manual: git submodule --help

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
  ! hub::drop_flag p "$valued" "${words[@]:sub+1}" || protocol=ssh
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
