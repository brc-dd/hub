# shellcheck shell=bash
# NAME
#     hub-issue - List, view and create issues
#
# SYNOPSIS
#     hub issue [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-ISSUE-ARGS...]
#     hub issue [-R [HOST/]OWNER/REPO] create [-oc] [(-m MESSAGE)... | -F FILE]
#               [-e] [-a USERS] [-M MILESTONE] [-l LABELS]
#               [GH-CREATE-OPTIONS...]
#     hub issue [-R [HOST/]OWNER/REPO] update NUMBER
#               [(-m MESSAGE)... | -F FILE] [-a USERS] [-M MILESTONE]
#               [-l LABELS] [-s STATE]
#
# DESCRIPTION
#     `create` and `update` take the options of the original hub. The other
#     subcommands are gh's: hub runs `gh issue` with your arguments and
#     changes three things. `show` becomes gh's `view`. Without a subcommand
#     hub runs `list`. And gh works on the project: hub names it to gh in
#     `GH_REPO`. See `gh issue --help` for the subcommands, their options and
#     the output.
#
#     `create` opens an issue with `gh issue create`. The first paragraph of
#     the message is the title, and the rest is the body. Without `-m` or
#     `-F`, you write the message in your editor.
#
#     `update` changes the issue NUMBER with one PATCH request to GitHub,
#     through `gh api`. It changes only what its options name, and prints
#     nothing.
#
#     For another repository, name it with `-R`, or set `GH_REPO` yourself.
#     Outside a project hub adds nothing, and gh decides. `update` needs a
#     project, `-R` or `GH_REPO`. hub-pr(1) says how this differs from gh on
#     its own.
#
# OPTIONS
#     `create` takes these options. It passes anything else to `gh issue
#     create`, so gh's own options work too:
#
#     -m, --message MESSAGE
#         A paragraph of the message. Repeat it for more paragraphs.
#
#     -F, --file FILE
#         Read the message from FILE. `-` is standard input.
#
#     -e, --edit
#         Open the editor on the message from `-m` or `-F` before it is sent.
#
#     -a, --assign USERS
#         Assign these users, separated by commas.
#
#     -M, --milestone MILESTONE
#         Add the issue to this milestone, by name.
#
#     -l, --labels LABELS
#         Add these labels, separated by commas. gh takes only labels that
#         exist. Create a new one first with `gh label create NAME`.
#
#     -o, --browse
#         Open the new issue in the browser.
#
#     -c, --copy
#         Copy the new issue's URL to the clipboard.
#
#     `update` takes these options:
#
#     -m, --message MESSAGE
#         A paragraph of the new message. The message replaces the title and
#         the body: without a second paragraph, the issue loses its body.
#
#     -F, --file FILE
#         Read the new message from FILE. `-` is standard input.
#
#     -a, --assign USERS
#         Assign these users, separated by commas, in place of the users
#         assigned now. An empty USERS unassigns everybody.
#
#     -M, --milestone MILESTONE
#         Move the issue to this milestone, given by its name or its number.
#         Capitals in the name do not matter. An empty MILESTONE, or 0, takes
#         the issue out of its milestone.
#
#     -l, --labels LABELS
#         Give the issue these labels, separated by commas, in place of the
#         labels it has now. An empty LABELS removes them all.
#
#     -s, --state STATE
#         Set the state: `open` or `closed`.
#
# EXAMPLES
#     The project's open issues, or the latest closed ones:
#
#         $ hub issue
#         > GH_REPO=github.com/rails/rails gh issue list
#         $ hub issue -s closed -L 5
#         > GH_REPO=github.com/rails/rails gh issue list -s closed -L 5
#
#     Read one issue of another repository:
#
#         $ hub issue -R cli/cli show 12
#         > gh issue -R cli/cli view 12
#
#     Report a bug with a label, and open the new issue in the browser:
#
#         $ hub issue create -o -l bug -m 'Crash on start' -m 'No output.'
#         > GH_REPO=github.com/rails/rails gh issue create \
#             --title 'Crash on start' --body 'No output.' --label bug
#         > open URL
#
#     Close an issue, and replace its labels:
#
#         $ hub issue update 1234 -s closed -l bug,wontfix
#         > gh api --hostname github.com --method PATCH \
#             repos/rails/rails/issues/1234 --jq empty -f 'labels[]=bug' \
#             -f 'labels[]=wontfix' -f state=closed
#
#     Move an issue to a milestone, and unassign everybody:
#
#         $ hub issue update 1234 -M 'next release' -a ''
#         > gh api --hostname github.com --paginate \
#             repos/rails/rails/milestones --jq '.[] | "\(.number) \(.title)"'
#         > gh api --hostname github.com --method PATCH \
#             repos/rails/rails/issues/1234 --jq empty -f 'assignees[]' \
#             -F milestone=7
#
# NOTES
#     `-h` or `--help` prints this manual before the subcommand, and after
#     `create` and `update`. After any other subcommand, it prints gh's help.
#     `gh issue create --help` lists gh's own options for `create`.
#
#     `create` opens the editor when it gets no message. It does not when the
#     line has an option of gh's own, such as `-t`, `--template` or `--web`.
#     Then gh decides, and asks for a missing title or body in the terminal.
#     Add `-e` for the editor.
#
#     The editor is the one git opens for a commit message, not the one in
#     `GH_EDITOR` or in gh's `editor` setting. In it, the first line is the
#     title and the rest is the body. gh can open it only in a terminal with
#     gh's prompts on. Otherwise hub stops and asks for `-m` or `-F`. The
#     prompts are off when `GH_PROMPT_DISABLED` is set, or when gh's `prompt`
#     setting is `disabled`.
#
#     In `create`, `-m` and `-F` are hub's. Write gh's `-m MILESTONE` as `-M
#     MILESTONE`, and gh's `-F FILE` as `--body-file FILE`. hub stops when the
#     title or the body is given twice: by the message, and by gh's `-t`,
#     `-b`, `--body-file`, `-T` or `--recover`. `hub issue new`, gh's other
#     name for `create`, takes gh's options only.
#
#     When `update` fails, GitHub's answer follows gh's message. It names the
#     field that GitHub does not take.
#
#     With `-o` or `-c`, hub reads the new issue's URL from what gh prints,
#     and prints it only when the browser or the clipboard tool fails. gh
#     cannot ask questions then, so give the title and the body on the
#     command line. The editor is the exception: gh keeps the terminal for it
#     and prints the URL itself. hub then opens or copies the URL of your
#     newest issue in that repository.
#
#     `update` replaces what it is given as a whole: the labels, the assigned
#     users, and with `-m` or `-F` both the title and the body. gh's `edit`
#     changes one thing and keeps the rest, as in `hub issue edit NUMBER
#     --add-label LABEL` or `hub issue edit NUMBER -t TITLE`.
#
#     `update -M NAME` looks for the name among the open milestones. Name a
#     closed milestone by its number.
#
#     What differs from the original hub:
#
#         issue                      listed every open issue as "#N  TITLE";
#                                    gh stops at 30 (-L N for more) and
#                                    prints a table, or NUMBER, STATE, TITLE,
#                                    LABELS and DATE between tabs in a pipe
#         issue -c CREATOR           gh issue list -A CREATOR
#         issue -@ USER              gh issue list --mention USER
#         issue -M MILESTONE         gh issue list -m MILESTONE
#         issue -M none              gh issue list -S 'no:milestone'
#         issue -d DATE              gh issue list -S 'updated:>=DATE'
#         issue -o KEY [-^]          gh issue list -S 'sort:KEY-desc' (or
#                                    -asc)
#         issue --labels LABELS      gh issue list --label LABELS (-l is the
#                                    same)
#         issue --include-pulls      not in gh issue list; gh search issues
#                                    -R OWNER/REPO --state open --include-prs
#         issue -f FORMAT            --json FIELDS with --jq or --template
#         issue --color              not supported; GH_FORCE_TTY=100% keeps
#                                    gh's terminal output, with its colors,
#                                    in a pipe
#         issue show N               gh issue view N; add -c for the comments
#         issue create               the editor started from the project's
#                                    issue template, and a blank line ended
#                                    the title; gh's editor has no template,
#                                    and its first line is the title (-e -T
#                                    NAME starts from a template)
#         issue create -M NUMBER     not supported; gh takes the milestone's
#                                    name
#         issue create -o, -c        the URL was not printed; after the
#                                    editor, gh prints it
#         issue update N -e          not supported; gh issue edit N asks what
#                                    to change, in a terminal
#         issue labels               gh label list; it stops at 30 (-L N for
#                                    more), oldest first (--sort name), and
#                                    prints each description and color too
#         issue transfer N REPO      gh issue transfer N OWNER/REPO (gh needs
#                                    the owner)
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`. When gh succeeds, `create`
#     with `-o` or `-c` exits with the status of the browser or of the
#     clipboard tool.
#
# SEE ALSO
#     hub-pull-request(1), hub-pr(1), hub(1), gh-issue(1),
#     gh-issue-create(1), gh-api(1)

hub_cmd_issue() {
  local i=0
  hub::gh_subcommand "$@" || hub::usage
  # The subcommand stands after the -R options, where hub::gh_subcommand left them.
  while ((i < ${#HUB_ARGS[@]})); do
    case ${HUB_ARGS[i]} in
      -R | --repo) ((i += 2)) ;;
      -R?* | --repo=*) ((i += 1)) ;;
      *) break ;;
    esac
  done
  case ${HUB_ARGS[i]-} in
    create)
      _hub_issue_create "$i" "${HUB_ARGS[@]}"
      return
      ;;
    update)
      _hub_issue_update "${HUB_ARGS[@]:0:i}" "${HUB_ARGS[@]:i+1}"
      return
      ;;
  esac
  hub::gh_project "${HUB_ARGS[@]}"
  hub::exec_gh issue "${HUB_ARGS[@]}"
}

# _hub_issue_create N ARGS... : hub issue create for ARGS, the words after issue: N words of -R
# options, create, and the rest. The original hub's options become gh's, and every other word
# goes to gh issue create in its place.
_hub_issue_create() {
  local n=$1 browse=0 copy=0 edit=0 editor=0 have_file=0 plain=1 rc=0
  local file='' text title='' body='' url out said hint unknown='' own_title='' own_body=''
  local refusal=''
  local long='--message --file --assign --milestone --labels'
  local -a line=("${@:2}") front messages=() words=() repo=() create=() list
  front=("${line[@]:0:n}")
  # gh's own options that take a value are listed too: such a value is no option of hub's.
  long+=' --title --body --body-file --project --template --recover --type --parent --blocked-by'
  long+=' --blocking --attach --label --assignee --repo'
  hub::normalize_opts mFaMltbpTR "$long" "${line[@]:n+1}"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    if [[ -n $unknown ]]; then
      # The word after an option that hub does not know may be that option's value.
      case $1 in
        -[ocemFaMl] | --browse | --copy | --edit | --editor | --message | --file | --assign | \
          --milestone | --labels)
          refusal=${refusal:-"cannot tell whether $1 is an option or the value of $unknown, which\
 hub does not know (write $unknown=VALUE, or put $1 before it)"}
          ;;
      esac
      unknown=''
    fi
    case $1 in
      -o | --browse) browse=1 ;;
      -c | --copy) copy=1 ;;
      # gh's own spelling too: one editor, whichever way it is asked for.
      -e | --edit | --editor) edit=1 ;;
      # hub's manual: gh's help gives -m, -F and -t another meaning than they have here.
      -h | --help) hub::usage ;;
      -m | --message | -F | --file | -a | --assign | -M | --milestone | -l | --labels)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -m | --message) messages+=("$2") ;;
          -F | --file) file=$2 have_file=1 ;;
          -a | --assign) words+=(--assignee "$2") ;;
          -M | --milestone) words+=(--milestone "$2") ;;
          -l | --labels) words+=(--label "$2") ;;
        esac
        shift
        ;;
      -R | --repo)
        # The repository says nothing about the message: the line is still the original hub's.
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        words+=("$1" "$2") repo+=("$1" "$2")
        shift
        ;;
      -t | --title | -b | --body | --body-file | -p | --project | -T | --template | --recover | \
        --type | --parent | --blocked-by | --blocking | --attach | --label | --assignee)
        # gh's own, with its value.
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -t | --title) own_title=$1 ;;
          -b | --body | --body-file | -T | --template) own_body=$1 ;;
          # gh takes the title and the body from the file of an earlier run.
          --recover) own_title=$1 own_body=$1 ;;
        esac
        plain=0
        words+=("$1" "$2")
        shift
        ;;
      --)
        plain=0
        words+=("$@")
        break
        ;;
      *)
        # Any other word is gh's to read. Its --web takes no value; an option that hub does not
        # know may take one.
        plain=0
        words+=("$1")
        [[ $1 != -?* || $1 == *=* || $1 == -w || $1 == --web ]] || unknown=$1
        ;;
    esac
    shift
  done

  # A refusal waits for the end of the line: --help after it prints the manual.
  [[ -z $refusal ]] || hub::die "$refusal"
  ((${#messages[@]} == 0 || have_file == 0)) || hub::usage_error '-m and -F cannot be combined'
  ((! have_file)) || [[ -n $file ]] || hub::usage_error '-F needs a file name'
  if ((have_file || ${#messages[@]})); then
    text=$(hub::message "$file" "${messages[@]}") || exit
    title=${text%%$'\n'*}
    [[ $text != *$'\n'* ]] || body=${text#*$'\n'}
    # -e takes a message that is empty, but not a body without a title: the editor would open
    # without it.
    [[ -n $title || ($edit == 1 && -z $body) ]] \
      || hub::die 'the title is empty (give it with -m or -F)'
    # -m and -F are the message here. Next to gh's own option for the same part, one of the
    # two would be lost: gh's -m is the milestone, and its -F the file with the body.
    said=-m hint="here -m is the message, and gh's -m MILESTONE is -M MILESTONE"
    ((! have_file)) || said=-F
    ((! have_file)) || hint="here -F reads the message, and gh's -F FILE is --body-file FILE"
    [[ -z $title || -z $own_title ]] \
      || hub::die "$said and $own_title both give the title ($hint)"
    [[ -z $body || -z $own_body ]] || hub::die "$said and $own_body both give the body ($hint)"
    if [[ -n $title ]]; then
      create+=(--title "$title")
      # An empty body keeps gh from asking for one, unless the line has gh's own.
      [[ -z $body && -n $own_body ]] || create+=(--body "$body")
    fi
  fi
  hub::require_gh
  # Without a message the editor opens, as in the original hub. A line with words of gh's own
  # is gh's to decide. gh opens the editor only when it can prompt.
  if ((edit || (plain && ! have_file && ${#messages[@]} == 0))); then
    if hub::no_prompt; then
      ((! edit || ${#create[@]} == 0)) \
        || hub::die "-e opens the editor, which $HUB_WHY (drop -e to send the message as it is)"
      hub::die "the editor for the message $HUB_WHY (give the message with -m or -F)"
    fi
    create+=(--editor)
    editor=1
  fi
  # Whenever gh opens an editor here, also for one of its own questions, it is git's.
  hub::use_git_editor
  create+=("${words[@]}")
  hub::gh_project "${front[@]}" "${repo[@]}"
  ((browse || copy)) || hub::exec_gh issue "${front[@]}" create "${create[@]}"

  # -o and -c need the URL that gh prints. hub captures it when gh needs no terminal. For its
  # editor gh needs the terminal: the URL is then that of your newest issue in the repository.
  list=(issue "${front[@]}" list "${repo[@]}" --author @me --state all --limit 1 --json url)
  list+=(--jq '.[0].url')
  # gh's own setting opens the editor on a terminal, also for a message that is complete. hub
  # then asks for the editor in so many words: gh refuses a --web next to it, which would
  # create nothing and leave an older issue as the newest.
  if ((! editor)) && [[ -t 0 && -t 1 ]] \
    && [[ $(hub::gh_query config get prefer_editor_prompt) == enabled ]]; then
    create+=(--editor)
    editor=1
  fi
  if [[ ${HUB_NOOP-} == 1 ]]; then
    hub::quote "${HUB_GH_ENV[@]}" gh issue "${front[@]}" create "${create[@]}"
    ((! editor)) || hub::quote "${HUB_GH_ENV[@]}" gh "${list[@]}"
    url=URL
  elif ((editor)); then
    gh issue "${front[@]}" create "${create[@]}" || exit
    url=$(gh "${list[@]}")
    [[ $url == http* ]] || hub::die 'no issue of yours was found after gh issue create' \
      '(gh issue list --author @me --state all)'
  else
    out=$(gh issue "${front[@]}" create "${create[@]}") || rc=$?
    url=${out##*$'\n'}
    if ((rc)) || [[ $url != http* ]]; then
      [[ -z $out ]] || printf '%s\n' "$out"
      ((rc == 0)) || exit "$rc"
      hub::die 'gh issue create printed no URL to open or copy' \
        '(gh issue list --author @me --state all)'
    fi
  fi
  # Subshells, so that a missing clipboard tool or browser does not cancel the other action.
  if ((copy)); then (hub::copy "$url") || rc=$?; fi
  if ((browse)); then (hub::open_url "$url") || rc=$?; fi
  # The URL of a new issue is not lost with them: hub prints it, unless gh did.
  ((rc == 0 || editor)) || printf '%s\n' "$url"
  return "$rc"
}

# _hub_issue_update ARGS... : hub issue update for ARGS, the words around the subcommand: one
# PATCH of the issue through gh api, as the original hub sent it. A list replaces what was there.
_hub_issue_update() {
  local have_file=0 edit='' file='' number text title body project host owner repo
  local milestone state named out rc=0
  local -a messages=() assignees=() labels=() operands=() fields=()
  hub::normalize_opts mFaMlsR \
    '--message --file --assign --milestone --labels --state --repo' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    case $1 in
      -e | --edit) edit=$1 ;;
      -h | --help) hub::usage ;;
      -m | --message | -F | --file | -a | --assign | -M | --milestone | -l | --labels | -s | \
        --state | -R | --repo)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -m | --message) messages+=("$2") ;;
          -F | --file) file=$2 have_file=1 ;;
          -a | --assign) assignees+=("$2") ;;
          -M | --milestone) milestone=$2 ;;
          -l | --labels) labels+=("$2") ;;
          -s | --state) state=$2 ;;
          -R | --repo) named=$2 ;;
        esac
        shift
        ;;
      --)
        operands+=("${@:2}")
        break
        ;;
      -?*) hub::usage_error "unknown option: $(hub::shown "$1")" ;;
      *) operands+=("$1") ;;
    esac
    shift
  done

  ((${#operands[@]})) || hub::usage_error 'the issue number is missing'
  ((${#operands[@]} == 1)) || hub::usage_error "unexpected argument: $(hub::shown "${operands[1]}")"
  number=${operands[0]}
  [[ $number =~ ^[1-9][0-9]*$ ]] || hub::usage_error "not an issue number: $(hub::shown "$number")"
  [[ -z $edit ]] \
    || hub::die "$edit is not supported with update (gh issue edit $number asks what to change)"
  ((${#messages[@]} == 0 || have_file == 0)) || hub::usage_error '-m and -F cannot be combined'
  ((! have_file)) || [[ -n $file ]] || hub::usage_error '-F needs a file name'
  ((have_file + ${#messages[@]} + ${#assignees[@]} + ${#labels[@]})) \
    || [[ -n ${milestone+set}${state+set} ]] \
    || hub::usage_error 'nothing to update (give -m, -F, -a, -M, -l or -s)'

  # -f, never -F, for text: gh would read a value such as @file or 12 as a file or a number.
  if ((have_file || ${#messages[@]})); then
    text=$(hub::message "$file" "${messages[@]}") || exit
    title=${text%%$'\n'*} body=''
    [[ $text != *$'\n'* ]] || body=${text#*$'\n'}
    [[ -n $title ]] || hub::die 'the title is empty (give it with -m or -F)'
    # The body goes along when it is empty too, as in the original hub.
    fields+=(-f "title=$title" -f "body=$body")
  fi
  if [[ -n ${named+set} ]]; then
    # The default host first: a bad GH_HOST is the only message.
    hub::host >/dev/null || exit 1
    project=$(hub::parse_project "$named") \
      || hub::die "not a repository: $(hub::shown "$named") (use -R [HOST/]OWNER/REPO)"
  else
    project=$(hub::project) || exit 1
  fi
  read -r host owner repo <<<"$project"
  if ((${#assignees[@]})); then
    _hub_issue_array assignees "${assignees[@]}"
    fields+=("${HUB_ARGS[@]}")
  fi
  if [[ -n ${milestone+set} ]]; then
    # No milestone for an empty value and for 0, a number as it is, and a name as its number:
    # all as in the original hub.
    if [[ $milestone =~ ^0*$ ]]; then
      milestone=null
    elif [[ ! $milestone =~ ^[0-9]+$ ]]; then
      milestone=$(_hub_issue_milestone "$host" "$owner" "$repo" "$milestone") || exit
    fi
    fields+=(-F "milestone=$milestone")
  fi
  if ((${#labels[@]})); then
    _hub_issue_array labels "${labels[@]}"
    fields+=("${HUB_ARGS[@]}")
  fi
  [[ -z ${state+set} ]] || fields+=(-f "state=$state")
  # GitHub answers with the whole issue, which the filter drops. gh applies no filter to an
  # answer that refuses the request, and that answer names the field GitHub does not take.
  set -- api --hostname "$host" --method PATCH "repos/$owner/$repo/issues/$number" --jq empty \
    "${fields[@]}"
  hub::require_gh
  [[ ${HUB_NOOP-} != 1 ]] || { hub::quote gh "$@" && return 0; }
  out=$(gh "$@") || rc=$?
  [[ -z $out ]] || printf '%s\n' "$out" >&2
  return "$rc"
}

# _hub_issue_array KEY LISTS... : sets HUB_ARGS to the gh api fields that make the array KEY of
# the names in the comma-separated LISTS: KEY[]=NAME for each, and KEY[] alone, the empty
# array, when there is no name.
_hub_issue_array() {
  local key=$1 list name
  local -a names
  shift
  HUB_ARGS=()
  for list; do
    mapfile -t -d , names < <(printf '%s' "$list")
    for name in "${names[@]}"; do
      [[ -z $name ]] || HUB_ARGS+=(-f "${key}[]=$name")
    done
  done
  ((${#HUB_ARGS[@]})) || HUB_ARGS=(-f "${key}[]")
}

# _hub_issue_milestone HOST OWNER REPO NAME : the number of the open milestone whose title is
# NAME, whatever the case of the letters; dies when there is none.
_hub_issue_milestone() {
  local list line title
  hub::require_gh
  # The open ones, every page of them: --paginate asks for 100 at a time.
  list=$(gh api --hostname "$1" --paginate "repos/$2/$3/milestones" \
    --jq '.[] | "\(.number) \(.title)"') || exit
  while IFS= read -r line; do
    title=${line#* }
    [[ ${title,,} != "${4,,}" ]] || {
      printf '%s\n' "${line%% *}"
      return 0
    }
  done <<<"$list"
  hub::die "no open milestone is named $(hub::shown "$4") in $1/$2/$3" \
    '(name one that is open, or give the number)'
}
