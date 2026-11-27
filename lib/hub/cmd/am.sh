# shellcheck shell=bash
# NAME
#     hub-am - Apply the commits of a GitHub pull request, commit or comparison
#
# SYNOPSIS
#     hub am [GIT-AM-OPTIONS...] (URL | MBOX)...
#
# DESCRIPTION
#     Extends `git am`. hub downloads each GitHub URL on the command line as a
#     series of patches, through gh, and gives `git am` the file in the URL's
#     place. The commits keep their authors and messages. Every other
#     argument stays as typed. Without such a URL, this is plain `git am`.
#
#     hub reads these URLs, with or without a `.patch` or `.diff` suffix:
#
#         https://github.com/OWNER/REPO/pull/N
#         https://github.com/OWNER/REPO/commit/SHA
#         https://github.com/OWNER/REPO/pull/N/commits/SHA
#         https://github.com/OWNER/REPO/compare/BASE...HEAD
#
#     Every option of `git am` is accepted. `-3` helps when a patch does not
#     apply cleanly.
#
# EXAMPLES
#     Apply a pull request's commits to the current branch:
#
#         $ hub am -3 https://github.com/cli/cli/pull/55
#         > gh api --hostname github.com repos/cli/cli/pulls/55 \
#             -H 'Accept: application/vnd.github.patch' \
#             --allow-escape-sequences
#         > git am -3 TMPDIR/hub-am.XXXXXX/1.patch
#
# NOTES
#     When a download fails, hub stops before `git am` runs. Outside a work
#     tree, hub stops before it downloads anything. While an am session is in
#     progress, hub downloads nothing and passes the command line to git
#     unchanged.
#
#     hub removes the downloaded files when it ends. With a gh that has the
#     option, hub adds `--allow-escape-sequences` to the download, so that
#     escape sequences in a patch arrive unchanged.
#
#     A pull request's other pages, such as `.../pull/N/files`, mean the
#     whole pull request. hub passes these to git as typed: a page of one of
#     its commits (`.../pull/N/files/SHA`), a two-dot comparison, and any URL
#     after `--`.
#
# SEE ALSO
#     hub-apply(1), hub-cherry-pick(1), hub-merge(1), hub(1), git-am(1)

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
