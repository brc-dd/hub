# shellcheck shell=bash
# NAME
#     hub-merge - Merge a pull request locally, as GitHub's merge button would
#
# SYNOPSIS
#     hub merge [GIT-MERGE-OPTIONS...] PULL-REQUEST-URL
#
# DESCRIPTION
#     Extends `git merge`. With the URL of a pull request, hub asks gh for the
#     pull request's number, title and branch. Then it fetches the pull
#     request and merges it into the current branch, with `--no-ff` and the
#     message of GitHub's merge button: "Merge pull request #N from
#     OWNER/BRANCH", then the title. Without such a URL, this is plain `git
#     merge`.
#
#     Nothing is pushed. GitHub marks the pull request as merged once you push
#     the merge to its base branch. To merge on GitHub instead, use `gh pr
#     merge`.
#
#     Every option of `git merge` is accepted. `--ff`, `--no-ff` and
#     `--ff-only` replace hub's `--no-ff`. `-m`, `-F` and `--no-message`
#     replace hub's message. `--squash` leaves both out.
#
# EXAMPLES
#     Merge a pull request into the current branch:
#
#         $ hub merge https://github.com/jingweno/gh/pull/73
#         > git fetch --quiet --no-tags --refmap= -- origin refs/pull/73/head
#         > git merge --no-ff \
#             -m 'Merge pull request #73 from jingweno/feature' \
#             -m TITLE FULL-SHA
#
# NOTES
#     hub fetches the pull request through a remote that points at its
#     repository, or from the repository's URL when there is no such remote.
#     The fetch brings no tags and moves no branch.
#
#     hub merges one pull request at a time. Any other argument that is not
#     an option is an error.
#
#     When the account that owned the pull request's branch is gone, hub
#     cannot write the message, which names that owner. Give a message of
#     your own with `-m`.
#
#     hub passes the command line to git unchanged when it has `--abort`,
#     `--quit` or `--continue`. It does the same for a URL that names only
#     some of the pull request's changes (`.../pull/N/commits/SHA`,
#     `.../pull/N/files/SHA`), and for the URL of its patch or diff.
#
# SEE ALSO
#     hub-checkout(1), hub-am(1), hub-pr(1), hub(1), git-merge(1),
#     gh-pr-merge(1)

hub_cmd_merge() {
  local valued='-m --message -F --file -s --strategy -X --strategy-option --into-name --cleanup'
  local cares=' --squash --no-squash --ff --no-ff --ff-only --message --file --no-message'
  cares+=' --abort --quit --continue '
  local word name care i url=-1 extra=-1 end=$# squash=0 ff=0 ff_only=0 message=0 number out
  local source oid
  local -a args=("$@") opts=()
  hub::scan "$valued -S=" "$@"
  for i in "${HUB_OPTIONS[@]}"; do
    word=${args[i]} name=${args[i]%%=*}
    # git expands an abbreviation (--squ, --no-mess=X): hub could misread it.
    if [[ $name == --?* && $cares != *" $name "* ]]; then
      for care in $cares; do
        [[ $care != "$name"?* ]] || hub::exec_git merge "$@"
      done
    fi
    case $word in
      -- | --end-of-options) end=$i ;;
      --abort | --quit | --continue) hub::exec_git merge "$@" ;;
      --squash) squash=1 ;;
      --no-squash) squash=0 ;;
      --ff | --no-ff) ff=1 ff_only=0 ;;
      --ff-only) ff=1 ff_only=1 ;;
      -m* | -F* | --message* | --file* | --no-message) message=1 ;;
    esac
  done
  for i in "${HUB_OPERANDS[@]}"; do
    # The pull request itself, not a commit, a patch or a page of some of its changes.
    if ((i < end && url < 0)) && hub::patch_url "${args[i]}" && [[ ${HUB_URL[kind]} == pull ]] \
      && [[ -z ${HUB_URL[sha]-}${HUB_URL[format]-} ]]; then
      url=$i
    elif ((extra < 0)); then
      extra=$i
    fi
  done
  ((url >= 0)) || hub::exec_git merge "$@"
  if ((extra >= 0)); then
    hub::usage_error \
      "unexpected argument: $(hub::shown "${args[extra]}") (a pull request is merged alone)"
  fi
  hub::require_repo
  hub::require_gh
  # A branch whose owner's account is gone has no owner: the first line is empty then. A fork
  # that was deleted still has its owner.
  # shellcheck disable=SC2016  # $owner is jq's variable
  out=$(gh pr view "${args[url]}" --json number,title,headRepositoryOwner,headRefName --jq \
    '(.headRepositoryOwner.login // "") as $owner | (if $owner == "" then "" else
      "Merge pull request #\(.number) from \($owner)/\(.headRefName)" end), .title') \
    || exit
  ((squash || ff)) || opts+=(--no-ff)
  if ((! (squash || message))); then
    if [[ -n ${out%%$'\n'*} ]]; then
      opts+=(-m "${out%%$'\n'*}" -m "${out#*$'\n'}")
    elif ((! ff_only)); then
      # --ff-only writes no merge commit, and needs no message.
      hub::die "the owner of the pull request's branch is gone, so the merge message cannot" \
        'name it (give a message with -m)'
    fi
  fi
  hub::parse_github_url "${args[url]}"
  # gh reads the number in decimal (pull/012 is #12); the ref must name that pull request too.
  number=$((10#${HUB_URL[number]}))
  source=$(hub::fetch_source "${HUB_URL[host]}" "${HUB_URL[owner]}" "${HUB_URL[repo]}")
  # --refmap= keeps a configured refs/pull/* refspec from updating local branches.
  hub::git fetch --quiet --no-tags --refmap= -- "$source" "refs/pull/$number/head" || exit
  oid=FETCH_HEAD
  # FETCH_HEAD is shared with every other fetch: read it at once and merge by the oid.
  [[ ${HUB_NOOP-} == 1 ]] || oid=$(git rev-parse --verify --quiet FETCH_HEAD) \
    || hub::die "could not read refs/pull/$number/head from FETCH_HEAD"
  args[url]=$oid
  hub::exec_git merge "${opts[@]}" "${args[@]}"
}
