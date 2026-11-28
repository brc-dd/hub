# shellcheck shell=bash
# NAME
#     hub-pull-request - Open a pull request for the current branch
#
# SYNOPSIS
#     hub pull-request [-fpdoc] [-b BASE] [-h HEAD] [(-m MESSAGE)... | -F FILE]
#                      [-e | --no-edit] [-r USERS] [-a USERS] [-M MILESTONE]
#                      [-l LABELS] [--no-maintainer-edits]
#
# DESCRIPTION
#     Opens a pull request with `gh pr create`, from the current branch into
#     the project's default branch.
#
#     The branch must be pushed already, unless `-p` pushes it or `-f` skips
#     the check. hub tells gh which branch the pull request comes from: the
#     current branch, in the repository it is pushed to. When that repository
#     is a fork, hub writes the branch as `OWNER:BRANCH`.
#
#     The first paragraph of a message given with `-m` or `-F` is the title,
#     and the rest is the body. Without a message your editor opens, as in the
#     original hub. gh fills in the text from the branch's commits.
#
# OPTIONS
#     -m, --message MESSAGE
#         A paragraph of the message. Repeat it for more paragraphs.
#
#     -F, --file FILE
#         Read the message from FILE. `-` is standard input.
#
#     -e, --edit
#         Open the editor on the message from `-m` or `-F` before it is sent.
#
#     --no-edit
#         Take the message from the branch's first commit.
#
#     -b, --base BASE
#         The branch to merge into: `BRANCH`, `OWNER:BRANCH` for OWNER's copy
#         of the project, or `OWNER/REPO:BRANCH`. Without `-b`, gh uses the
#         branch's `gh-merge-base` setting, or the default branch when that
#         setting is missing.
#
#     -h, --head HEAD
#         The branch with the changes, instead of the current branch. `BRANCH`
#         is a branch in the repository that the current branch is pushed to:
#         your fork, when you work from one. When hub cannot tell where the
#         current branch is pushed, `BRANCH` is a branch of the project.
#         `OWNER:BRANCH` names the owner, and the project's own branches are
#         `PROJECT-OWNER:BRANCH`. hub does not check that the branch is
#         pushed. Cannot be combined with `-p`.
#
#     -p, --push
#         Push the current branch first. The pushed branch becomes its
#         upstream branch, unless it already tracks a branch of its own name.
#
#     -f, --force
#         Skip the check that the current branch is pushed.
#
#     -d, --draft
#         Open the pull request as a draft.
#
#     -r, --reviewer USERS
#         Request reviews from these users or teams, separated by commas.
#         Write a team as `ORG/TEAM`.
#
#     -a, --assign USERS
#         Assign these users, separated by commas.
#
#     -M, --milestone MILESTONE
#         Add the pull request to this milestone, by name.
#
#     -l, --labels LABELS
#         Add these labels, separated by commas. gh takes only labels that
#         exist. Create a new one first with `gh label create NAME`.
#
#     --no-maintainer-edits
#         Do not let the project's maintainers push to the head branch.
#
#     -o, --browse
#         Open the new pull request in the browser.
#
#     -c, --copy
#         Copy the new pull request's URL to the clipboard.
#
# EXAMPLES
#     Push the branch and open a pull request for it:
#
#         $ hub pull-request -p -m 'Fix the bug'
#         > git push --set-upstream -- origin HEAD:refs/heads/feature
#         > gh pr create --repo github.com/LOGIN/dotfiles --head feature \
#             --title 'Fix the bug' --body ''
#
#     From your fork into another branch, with a message from a file:
#
#         $ hub pull-request -b develop -F message.md -r bob
#         > gh pr create --repo github.com/rails/rails --base develop \
#             --head LOGIN:feature --title TITLE --body BODY --reviewer bob
#
#     From one branch of the project into another, whatever is checked out:
#
#         $ hub pull-request -b stable -h rails:main -m 'Release 2.0'
#         > gh pr create --repo github.com/rails/rails --base stable \
#             --head main --title 'Release 2.0' --body ''
#
# NOTES
#     hub(1) lists how hub finds the remote that a branch is pushed to. When
#     hub cannot tell, name the branch with `-h OWNER:BRANCH`.
#
#     The editor is the one git uses: `GIT_EDITOR`, git's `core.editor`,
#     `VISUAL`, then `EDITOR`. gh's own `GH_EDITOR` and `editor` setting are
#     not used. gh opens the editor, and only in a terminal with gh's prompts
#     on. Otherwise hub stops and asks for `-m` or `-F`. The prompts are off
#     when `GH_PROMPT_DISABLED` is set, or when gh's `prompt` setting is
#     `disabled`.
#
#     In the editor, the first line is the title and the rest is the body.
#     An empty title cancels. The project's pull request template is not
#     filled in. For gh's own questions, which offer the templates, run `hub
#     pr create`.
#
#     `-m` and `-F` cannot be combined. `--no-edit` cannot be combined with
#     `-m`, `-F`, `-e` or `-h`. `-h` is `--head` here, so only `--help` prints
#     this manual.
#
#     `-p` leaves the upstream branch as it is when that branch is on another
#     remote and `branch.NAME.pushRemote` or `remote.pushDefault` names the
#     remote to push to.
#
#     gh does not take an organization as the OWNER of `--head OWNER:BRANCH`.
#     A branch that is pushed to an organization's fork cannot become a pull
#     request this way. `gh pr create --help` has the details.
#
#     The original hub's `-i ISSUE` is not supported. Mention the issue in
#     the message instead, as in "Closes #123".
#
# EXIT STATUS
#     The status of git or gh when one of them fails. Otherwise, with `-o` or
#     `-c`, the status of the browser or of the clipboard tool.
#
# SEE ALSO
#     hub-pr(1), hub-compare(1), hub-ci-status(1), hub(1), gh-pr-create(1)

hub_cmd_pull_request() {
  local push=0 force=0 edit=0 no_edit=0 browse=0 copy=0 draft=0 no_maintainer=0 have_file=0
  local file='' base='' head=''
  local host owner repo project branch remote label text title body url milestone='' rc=0
  local head_owner path
  local -a messages=() create=() reviewers=() assignees=() labels=() head_project
  hub::normalize_opts bhmFraMl \
    '--base --head --message --file --reviewer --assign --milestone --labels' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -p | --push) push=1 ;;
      -f | --force) force=1 ;;
      -d | --draft) draft=1 ;;
      -o | --browse) browse=1 ;;
      -c | --copy) copy=1 ;;
      -e | --edit) edit=1 ;;
      --no-edit) no_edit=1 ;;
      --no-maintainer-edits) no_maintainer=1 ;;
      --help) hub::usage ;;
      -b | --base | -h | --head | -m | --message | -F | --file | -r | --reviewer | -a | --assign | \
        -M | --milestone | -l | --labels)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -b | --base | -h | --head) [[ -n $2 ]] || hub::usage_error "$1 needs a branch name" ;;&
          -b | --base) base=$2 ;;
          -h | --head) head=$2 ;;
          -m | --message) messages+=("$2") ;;
          -F | --file) file=$2 have_file=1 ;;
          -r | --reviewer) reviewers+=(--reviewer "$2") ;;
          -a | --assign) assignees+=(--assignee "$2") ;;
          -M | --milestone) milestone=$2 ;;
          -l | --labels) labels+=(--label "$2") ;;
        esac
        shift
        ;;
      -i | --issue)
        text='use gh api to attach a pull request to an issue, or link it in the body'
        hub::usage_error "$1 is not supported ($text)"
        ;;
      --) (($# == 1)) || hub::usage_error "unexpected argument: $(hub::shown "$2")" ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) hub::usage_error "unexpected argument: $(hub::shown "$1")" ;;
    esac
    shift
  done

  ((${#messages[@]} == 0 || have_file == 0)) || hub::usage_error '-m and -F cannot be combined'
  ((edit == 0 || no_edit == 0)) || hub::usage_error '-e and --no-edit cannot be combined'
  ((no_edit == 0 || ${#messages[@]} + have_file == 0)) \
    || hub::usage_error '--no-edit takes the message from the first commit (drop -m and -F)'
  [[ -z $head || $no_edit == 0 ]] \
    || hub::usage_error '--no-edit cannot be used with -h (give the message with -m or -F)'
  [[ -z $head || $push == 0 ]] \
    || hub::die '-p pushes the current branch (push the head yourself, and name it with -h)'
  ((! have_file)) || [[ -n $file ]] || hub::usage_error '-F needs a file name'

  if ((have_file || ${#messages[@]})); then
    text=$(hub::message "$file" "${messages[@]}") || exit
    title=${text%%$'\n'*} body=''
    [[ $text != *$'\n'* ]] || body=${text#*$'\n'}
    # -e takes a message that is empty, but not a body without a title: the editor would open
    # without it.
    [[ -n $title || ($edit == 1 && -z $body) ]] \
      || hub::die 'the title is empty (give it with -m or -F)'
    [[ -z $title ]] || create+=(--title "$title" --body "$body")
  fi
  hub::require_gh
  # Without a message the editor opens, as in the original hub. gh opens it only when it can
  # prompt, as gh decides: a terminal, and its prompts not turned off.
  if ((edit || ! (have_file || ${#messages[@]} || no_edit))); then
    if hub::no_prompt; then
      ((! edit || ${#create[@]} == 0)) \
        || hub::die "-e opens the editor, which $HUB_WHY (drop -e to send the message as it is)"
      hub::die "the editor for the message $HUB_WHY (give the message with -m or -F)"
    fi
    create+=(--editor)
  fi
  # Also where gh opens the editor on its own, as its prefer_editor_prompt setting has it do.
  hub::use_git_editor
  ((! no_edit)) || create+=(--fill-first)
  ((! draft)) || create+=(--draft)
  create+=("${reviewers[@]}" "${assignees[@]}" ${milestone:+--milestone "$milestone"})
  create+=("${labels[@]}")
  ((! no_maintainer)) || create+=(--no-maintainer-edit)

  if [[ -z $head ]]; then
    hub::require_repo
  fi
  project=$(hub::project) || exit 1
  read -r host owner repo <<<"$project"
  if [[ $base == *:* ]]; then
    text=$base owner=${base%%:*} base=${base#*:}
    [[ $owner != */* ]] || repo=${owner#*/} owner=${owner%%/*}
    hub::is_shorthand "$owner/$repo" && [[ -n $base ]] \
      || hub::usage_error "not a base: $(hub::shown "$text") (use -b [OWNER[/REPO]:]BRANCH)"
  fi

  if [[ -n $head ]]; then
    label=$head
    # A branch without an owner is one in the repository the current branch is pushed to, as in
    # the original hub: your fork, when you work from one. Else it is the project's.
    if [[ $head != *:* ]] && branch=$(hub::current_branch 2>/dev/null) \
      && remote=$(hub::push_remote "$branch" 2>/dev/null) \
      && read -r -a head_project < <(hub::remote_project "$remote" push) \
      && [[ ${head_project[0]} == "$host" ]] \
      && [[ "${head_project[1],,}/${head_project[2],,}" != "${owner,,}/${repo,,}" ]]; then
      label=${head_project[1]}:$head
    elif [[ ${head,,} == "${owner,,}":?* ]]; then
      # The project's own branch needs no owner, and gh takes none that is an organization.
      label=${head#*:}
    fi
  else
    branch=$(hub::current_branch) \
      || hub::die 'not on a branch (name the head with -h [OWNER:]BRANCH)'
    remote=$(hub::push_remote "$branch") \
      || hub::die "cannot tell where $branch pushes (git push -u REMOTE $branch first, or name" \
        'the head with -h)'
    read -r -a head_project < <(hub::remote_project "$remote" push) \
      || hub::die "$remote does not push to a GitHub repository (name the head with -h)"
    [[ ${head_project[0]} == "$host" ]] \
      || hub::die "$remote pushes to ${head_project[0]}, not to $host (name the head with -h)"
    label=$branch
    [[ "${head_project[1],,}/${head_project[2],,}" == "${owner,,}/${repo,,}" ]] \
      || label=${head_project[1]}:$branch
    if ((! push && ! force)); then
      _hub_pull_request_check_pushed "$branch" "$remote"
    fi
  fi

  if ((push)); then
    _hub_pull_request_push "$branch" "$remote" || exit
  fi
  hub::gh pr create --repo "$host/$owner/$repo" ${base:+--base "$base"} --head "$label" \
    "${create[@]}" || exit
  ((browse || copy)) || return 0
  # By its head, newest first: gh pr view would read a numeric branch name as a number.
  head_owner=$owner
  [[ $label != *:* ]] || head_owner=${label%%:*}
  path="repos/$owner/$repo/pulls?head=$(hub::url_escape "$head_owner:${label#*:}")&state=open"
  if [[ ${HUB_NOOP-} == 1 ]]; then
    url='URL'
    hub::quote gh api --hostname "$host" "$path" --jq '.[0].html_url'
  else
    url=$(gh api --hostname "$host" "$path" --jq '.[0].html_url')
    # gh exits 0 without creating one when the user picks its prompt's "Continue in browser".
    [[ $url == http* ]] \
      || hub::die "no open pull request from $(hub::shown "$label") was found after gh pr create" \
        "(gh api --hostname $host '$path')"
  fi
  # Subshells, so that a missing clipboard tool or browser does not cancel the other action.
  if ((copy)); then (hub::copy "$url") || rc=$?; fi
  if ((browse)); then (hub::open_url "$url") || rc=$?; fi
  return "$rc"
}

# _hub_pull_request_check_pushed BRANCH REMOTE : die unless BRANCH is pushed to REMOTE.
_hub_pull_request_check_pushed() {
  local count rc=0
  count=$(hub::pushed "$1" "$2") || rc=$?
  case $rc in
    0) ;;
    1) hub::die "$1 is not pushed to $2 (use -p to push it, or -f to skip the check)" ;;
    *)
      if ((count == 1)); then
        hub::die "1 commit of $1 is not pushed to $2/$1 (use -p to push it, or -f to skip" \
          'the check)'
      fi
      hub::die "$count commits of $1 are not pushed to $2/$1 (use -p to push them, or -f to skip" \
        'the check)'
      ;;
  esac
}

# _hub_pull_request_push BRANCH REMOTE : push HEAD as BRANCH to REMOTE, -u unless it is tracked.
_hub_pull_request_push() {
  local up_remote up_ref set_upstream=1
  read -r up_remote up_ref < <(git for-each-ref \
    --format='%(upstream:remotename) %(upstream:remoteref)' "refs/heads/$1")
  # An upstream of the branch's own name is where it is tracked (on another remote: a triangular
  # setup). Another one is a start point (checkout -b fix origin/main) that git push refuses,
  # unless pushRemote or pushDefault sends pushes elsewhere on purpose.
  if [[ $up_remote != . && $up_ref == "refs/heads/$1" ]]; then
    set_upstream=0
  elif [[ -n $up_remote && $up_remote != . && $up_remote != "$2" ]] \
    && { git config "branch.$1.pushRemote" || git config remote.pushDefault; } >/dev/null; then
    set_upstream=0
  fi
  # -- keeps a remote whose name starts with a dash from being read as an option.
  if ((set_upstream)); then
    hub::git push --set-upstream -- "$2" "HEAD:refs/heads/$1"
  else
    hub::git push -- "$2" "HEAD:refs/heads/$1"
  fi
}
