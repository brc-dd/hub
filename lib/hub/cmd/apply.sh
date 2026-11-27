# shellcheck shell=bash
# NAME
#     hub-apply - Apply the diff of a GitHub pull request, commit or comparison
#
# SYNOPSIS
#     hub apply [GIT-APPLY-OPTIONS...] (URL | PATCH)...
#
# DESCRIPTION
#     Extends `git apply`. hub downloads each GitHub URL on the command line
#     as one diff, through gh, and gives `git apply` the file in the URL's
#     place. `git apply` changes files and commits nothing. To get the
#     commits, use `hub am`. Every other argument stays as typed. Without
#     such a URL, this is plain `git apply`.
#
#     hub reads these URLs, with or without a `.patch` or `.diff` suffix:
#
#         https://github.com/OWNER/REPO/pull/N
#         https://github.com/OWNER/REPO/commit/SHA
#         https://github.com/OWNER/REPO/pull/N/commits/SHA
#         https://github.com/OWNER/REPO/compare/BASE...HEAD
#
#     Every option of `git apply` is accepted.
#
# EXAMPLES
#     Apply a pull request's changes to the work tree:
#
#         $ hub apply https://github.com/cli/cli/pull/55
#         > gh api --hostname github.com repos/cli/cli/pulls/55 \
#             -H 'Accept: application/vnd.github.diff' \
#             --allow-escape-sequences
#         > git apply TMPDIR/hub-apply.XXXXXX/1.diff
#
#     Stage them too:
#
#         $ hub apply --index https://github.com/cli/cli/pull/55
#
# NOTES
#     When a download fails, hub stops before `git apply` runs.
#
#     hub removes the downloaded files when it ends. With a gh that has the
#     option, hub adds `--allow-escape-sequences` to the download, so that
#     escape sequences in a diff arrive unchanged.
#
#     A pull request's other pages, such as `.../pull/N/files`, mean the
#     whole pull request. hub passes these to git as typed: a page of one of
#     its commits (`.../pull/N/files/SHA`), a two-dot comparison, and any URL
#     after `--`.
#
# SEE ALSO
#     hub-am(1), hub-cherry-pick(1), hub(1), git-apply(1)

hub_cmd_apply() {
  local valued='-p -C --exclude --include --directory --whitespace --build-fake-ancestor'
  local i end=$# urls=''
  local -a args=("$@")
  hub::scan "$valued" "$@"
  for i in "${HUB_OPTIONS[@]}"; do
    case ${args[i]} in -- | --end-of-options) end=$i && break ;; esac
  done
  for i in "${HUB_OPERANDS[@]}"; do
    ((i < end)) && hub::patch_url "${args[i]}" && urls+=" $i"
  done
  [[ -n $urls ]] || hub::exec_git apply "$@"
  # Always a diff: git apply reads a patch series as one input, and a file that the series
  # creates and later deletes would stay in the work tree.
  hub::download_patches diff "$urls" "$@"
  hub::git apply "${HUB_ARGS[@]}"
}
