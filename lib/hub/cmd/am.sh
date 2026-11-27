# shellcheck shell=bash
# NAME
#     hub-am - Apply the commits of a GitHub pull request, commit or comparison
#
# SYNOPSIS
#     hub am [GIT-AM-OPTIONS...] (URL | MBOX)...
#
# DESCRIPTION
#     Extends `git am`. Each GitHub URL among the operands is downloaded through
#     gh as a patch series, and `git am` gets the file in the URL's place, so
#     the commits keep their authors and messages. Everything else stays as
#     typed, and without such a URL this is plain `git am`.
#
#     hub reads these URLs, with or without a `.patch` or `.diff` suffix:
#
#         https://github.com/OWNER/REPO/pull/N
#         https://github.com/OWNER/REPO/commit/SHA
#         https://github.com/OWNER/REPO/pull/N/commits/SHA
#         https://github.com/OWNER/REPO/compare/BASE...HEAD
#
#     Every option of `git am` is accepted. `-3` helps when the patch does not
#     apply cleanly.
#
# EXAMPLES
#     Apply a pull request's commits to the current branch:
#
#         $ hub am -3 https://github.com/cli/cli/pull/55
#         > gh api --hostname github.com repos/cli/cli/pulls/55 \
#             -H 'Accept: application/vnd.github.patch'
#         > git am -3 TMPDIR/hub-am.XXXXXX/1.patch
#
# NOTES
#     A failed download stops hub before `git am` runs. Outside a work tree hub
#     stops before downloading. While an am session is in progress nothing is
#     downloaded, and `git am` answers.
#
#     A pull request's other pages, such as `.../pull/N/files`, name the whole
#     pull request. A page of one of its commits (`.../pull/N/files/SHA`), a
#     two-dot comparison and any URL after `--` go to git as typed.
#
# SEE ALSO
#     hub-apply(1), hub-cherry-pick(1), hub-merge(1), git-am(1)

hub_cmd_am() {
  local valued='-p -C --exclude --include --directory --whitespace --patch-format --resolvemsg'
  valued+=' --quoted-cr --empty'
  local i end=$# urls=''
  local -a args=("$@")
  hub::scan "$valued -S=" "$@"
  for i in "${HUB_OPTIONS[@]}"; do
    case ${args[i]} in -- | --end-of-options) end=$i && break ;; esac
  done
  for i in "${HUB_OPERANDS[@]}"; do
    ((i < end)) && hub::patch_url "${args[i]}" && urls+=" $i"
  done
  [[ -n $urls ]] || hub::exec_git am "$@"
  hub::require_repo
  # git am refuses new mailboxes during a session: let it say so before anything is fetched.
  [[ ! -d $(hub::git_query rev-parse --git-path rebase-apply) ]] || hub::exec_git am "$@"
  # git am copies the patches into .git/rebase-apply, so the files can go when hub ends.
  hub::download_patches patch "$urls" "$@"
  hub::git am "${HUB_ARGS[@]}"
}
