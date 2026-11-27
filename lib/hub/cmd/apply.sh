# shellcheck shell=bash
# NAME
#     hub-apply - Apply the changes of a GitHub pull request, commit or comparison
#
# SYNOPSIS
#     hub apply [GIT-APPLY-OPTIONS...] (URL | PATCH)...
#
# DESCRIPTION
#     Extends `git apply`. Each GitHub URL among the operands is downloaded
#     through gh as one diff, and `git apply` gets the file in the URL's place.
#     Nothing is committed: `hub am` makes commits. Everything else stays as
#     typed, and without such a URL this is plain `git apply`.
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
#             -H 'Accept: application/vnd.github.diff'
#         > git apply TMPDIR/hub-apply.XXXXXX/1.diff
#
#     Stage them too:
#
#         $ hub apply --index https://github.com/cli/cli/pull/55
#
# NOTES
#     A failed download stops hub before `git apply` runs.
#
#     A pull request's other pages, such as `.../pull/N/files`, name the whole
#     pull request. A page of one of its commits (`.../pull/N/files/SHA`), a
#     two-dot comparison and any URL after `--` go to git as typed.
#
# SEE ALSO
#     hub-am(1), hub-cherry-pick(1), git-apply(1)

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
