# shellcheck shell=bash
# NAME
#     hub-release - List, view and create releases
#
# SYNOPSIS
#     hub release [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-RELEASE-ARGS...]
#     hub release [-R [HOST/]OWNER/REPO] create [-dpoc] [-a FILE]...
#                 [(-m MESSAGE)... | -F FILE] [-t TARGET] TAG [GH-OPTIONS...]
#     hub release [-R [HOST/]OWNER/REPO] edit [-dp] [-a FILE]...
#                 [(-m MESSAGE)... | -F FILE] [-t TARGET] TAG [GH-OPTIONS...]
#
# DESCRIPTION
#     Runs `gh release` with your arguments. hub changes three things. `show`
#     becomes gh's `view`. Without a subcommand hub runs `list`. And gh works
#     on the project: hub names it to gh in `GH_REPO`.
#
#     `create` and `edit` also take the options of the original hub, and hub
#     turns them into gh's. Everything else is gh's: the other subcommands,
#     their options and the output. See `gh release --help`.
#
#     `hub release create` makes a release for TAG. The first paragraph of the
#     message is the title, and the rest is the notes. Without `-m` or `-F`,
#     gh asks for both in the terminal. When the project has no tag TAG yet,
#     GitHub creates it.
#
#     `hub release edit` changes the release for TAG. Only what you name
#     changes. With `-a`, hub attaches the files before the other changes.
#
#     For another repository, name it with `-R`, or set `GH_REPO` yourself.
#     Outside a project hub adds nothing, and gh decides. hub-pr(1) says how
#     this differs from gh on its own.
#
# OPTIONS
#     The options of `create` and `edit`:
#
#     -d, --draft
#         Save the release as a draft. `edit --draft=false` publishes a
#         draft.
#
#     -p, --prerelease
#         Mark the release as a prerelease. `edit --prerelease=false` takes
#         the mark away.
#
#     -a, --attach FILE
#         Attach FILE to the release. Repeat it for more files. Write
#         `FILE#LABEL` to show LABEL on GitHub instead of the file's name.
#         `edit` replaces an attached file of the same name.
#
#     -m, --message MESSAGE
#         A paragraph of the message. Repeat it for more paragraphs. For
#         `edit`, a part that is empty stays as it is on GitHub: `-m ''`
#         keeps the title and the notes, a title alone keeps the notes, and
#         `-m '' -m NOTES` keeps the title.
#
#     -F, --file FILE
#         Read the message from FILE. `-` is standard input.
#
#     -t, --commitish TARGET
#         The branch or full commit SHA for the tag. GitHub uses it only when
#         TAG does not exist yet. Without `-t`, a new tag goes on the default
#         branch.
#
#     -o, --browse
#         Open the new release in the browser. Only `create` takes it.
#
#     -c, --copy
#         Copy the new release's URL to the clipboard. Only `create` takes
#         it.
#
#     GH-OPTIONS
#         Any other option goes to `gh release create` or `gh release edit`
#         as you typed it: `--generate-notes`, `--latest`, `--verify-tag` and
#         the rest.
#
# EXAMPLES
#     The project's latest releases:
#
#         $ hub release -L 5
#         > GH_REPO=github.com/rails/rails gh release list -L 5
#
#     Read the notes of one release:
#
#         $ hub release show v2.0.0
#         > GH_REPO=github.com/rails/rails gh release view v2.0.0
#
#     Save a draft with a file attached:
#
#         $ hub release create -d -m 'Rails 8.1' -a rails.tgz v8.1.0
#         > GH_REPO=github.com/rails/rails gh release create \
#             --title 'Rails 8.1' --notes '' --draft v8.1.0 rails.tgz
#
#     Publish the draft:
#
#         $ hub release edit --draft=false v8.1.0
#         > GH_REPO=github.com/rails/rails gh release edit --draft=false v8.1.0
#
#     Change its title, keep its notes, and attach one more file:
#
#         $ hub release edit -m 'Rails 8.1.0' -a rails.zip v8.1.0
#         > GH_REPO=github.com/rails/rails gh release upload v8.1.0 rails.zip \
#             --clobber
#         > GH_REPO=github.com/rails/rails gh release edit \
#             --title 'Rails 8.1.0' v8.1.0
#
#     A prerelease from a branch, with the title and the notes in a file:
#
#         $ hub release create -p -t 8-1-stable -F notes.md v8.1.1.rc1
#         > GH_REPO=github.com/rails/rails gh release create --title TITLE \
#             --notes BODY --prerelease --target 8-1-stable v8.1.1.rc1
#
# NOTES
#     `-h` or `--help` prints this manual before the subcommand, and after
#     `create` and `edit`. After any other subcommand, it prints gh's help.
#     `gh release create --help` and `gh release edit --help` list gh's own
#     options.
#
#     gh can ask for the title and notes only in a terminal with its prompts
#     on. Otherwise `create` stops and asks for `-m` or `-F`, because gh
#     would publish the release with no title and no notes. The prompts are
#     off when `GH_PROMPT_DISABLED` is set, or when gh's `prompt` setting is
#     `disabled`. hub does not stop when the line has one of gh's own
#     `--title`, `--notes`, `--notes-file`, `--generate-notes` or
#     `--notes-from-tag`. When one of gh's questions opens an editor for the
#     notes, it is the editor git uses.
#
#     In `create` and `edit`, `-t` is the target and `-F` reads the message,
#     as in the original hub. In gh they are the title and the notes file:
#     write `--title` and `--notes-file` for those. hub stops when the value
#     of `-t` can be no branch and no commit, and when the title or the notes
#     are given twice: by the message, and by gh's `--title`, `--notes` or
#     `--notes-file`. `hub release new`, gh's other name for `create`, takes
#     gh's options only.
#
#     `edit` attaches the files first. A draft that the same command
#     publishes may take no more files afterwards. Before the files go, gh
#     reads the options of the edit, so a line that it refuses attaches
#     nothing.
#
#     hub checks that it can read every `-a` FILE before gh creates or
#     changes anything. A FILE with `*`, `?`, `[` or `\` in its name is
#     attached as that file. hub gives it to gh as `FILE#`, with an empty
#     label, because newer gh would read the name as a pattern.
#
#     What differs from the original hub:
#
#         release                       printed the tag of every published
#                                       release; gh prints a table, stops at
#                                       30 (-L N for more) and lists drafts
#                                       too (--exclude-drafts hides them).
#                                       The tags alone: gh release list
#                                       --json tagName --jq '.[].tagName'
#         release -d                    gh release list
#         release -p                    gh release list --exclude-pre-releases
#         release -f FORMAT             --json FIELDS with --jq or --template
#         release --color               not supported; GH_FORCE_TTY=100% keeps
#                                       gh's terminal output in a pipe
#         release show TAG              printed the title and the notes; gh
#                                       prints more. The notes alone: gh
#                                       release view TAG --json body
#                                       --jq .body
#         release show                  was an error; gh shows the latest
#                                       release
#         release show --show-downloads gh release view TAG --json assets
#         release create TAG            opened the editor without -m or -F;
#                                       gh asks in a terminal, and without
#                                       one hub stops
#         release create UNPUSHED-TAG   GitHub made a tag of its own; gh
#                                       stops: push the tag first, or give -t
#         release create -e             opened the editor on the message;
#                                       refused with -m or -F, and without
#                                       them gh asks its questions
#         release create -a FILE        attached the files after publishing;
#                                       gh attaches them first, and when one
#                                       fails it removes the release again
#                                       (a draft made with -d stays)
#         release edit TAG              opened the editor without -m or -F;
#                                       give the title and notes with them
#         release edit -a FILE          attached the files after the other
#                                       changes; hub attaches them first
#         release edit -e               not supported
#         release edit -m '' TAG        changed nothing and succeeded; hub
#                                       stops when there is nothing to change
#         release edit                  printed nothing; gh prints the
#                                       release's URL
#         release download TAG -i GLOB  gh release download TAG -p GLOB
#         release delete TAG            gh asks first; -y skips the question
#
# EXIT STATUS
#     The status of gh. See `gh help exit-codes`. When gh succeeds, `create`
#     with `-o` or `-c` exits with the status of the browser or of the
#     clipboard tool.
#
# SEE ALSO
#     hub-pr(1), hub-pull-request(1), hub(1), gh-release(1),
#     gh-release-create(1), gh-release-edit(1), gh-release-upload(1)

hub_cmd_release() {
  local i=0
  hub::gh_subcommand "$@" || hub::usage
  set -- "${HUB_ARGS[@]}"
  # The repository options in front of the subcommand, as hub::gh_subcommand reads them.
  while ((i < $#)); do
    case ${HUB_ARGS[i]} in
      -R | --repo) ((i += 2)) ;;
      -R?* | --repo=*) ((i += 1)) ;;
      *) break ;;
    esac
  done
  case ${HUB_ARGS[i]-} in
    create | edit) _hub_release_write "$i" "$@" ;;
  esac
  hub::gh_project "$@"
  hub::exec_gh release "$@"
}

# _hub_release_write N ARGS... : hub release create or edit, the subcommand at ARGS[N], with
# the original hub's options. It does not return.
#
# gh gets the words in the order they were typed, so that it reads its own options itself: an
# option of the original hub becomes gh's where it stood, and the files to attach follow the
# last argument. The title and notes of -m or -F come first.
_hub_release_write() {
  local sub=${*:$1+2:1} browse=0 copy=0 edit=0 have_file=0 message provided=0
  local file='' text title='' body='' i path tag url='' shown=0 rc=0 glob='\*?['
  local last=0 dashdash=0 said hint unknown='' doubt='' own_title='' own_notes='' strange=''
  local refusal=''
  local long='--attach --message --file --commitish'
  local -a repo=("${@:2:$1}") words=() files=() messages=() mine=() extra=()
  shift "$(($1 + 2))"
  # gh's own options that take a value are listed too, -n and -R among the short ones: such a
  # value is no option of hub's, whatever it looks like. gh's -t and -F are the original hub's.
  long+=' --notes --notes-file --notes-start-tag --title --target --tag --discussion-category'
  hub::normalize_opts amFtnR "$long --repo" "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    if ((dashdash)) || [[ $1 != -?* ]]; then
      # An argument: the first one is the tag. After an option that hub does not know, it may
      # be that option's value instead.
      if [[ -z ${tag+set} ]]; then tag=$1 doubt=$unknown; else extra+=("$1"); fi
      unknown=''
      words+=("$1") last=${#words[@]}
      shift
      continue
    fi
    if [[ -n $unknown ]]; then
      case $1 in
        -[dpeocamFt] | --edit | --browse | --copy | --attach | --message | --file | --commitish)
          refusal=${refusal:-"cannot tell whether $1 is an option or the value of $unknown, which\
 hub does not know (write $unknown=VALUE, or put $1 before it)"}
          ;;
      esac
      unknown=''
    fi
    case $1 in
      # hub's manual: gh's help gives -t and -F another meaning than they have here.
      -h | --help) hub::usage ;;
      --) words+=(--) dashdash=1 ;;
      -d | --draft) words+=(--draft) ;;
      -p | --prerelease) words+=(--prerelease) ;;
      -e | --edit) edit=1 ;;
      -o | --browse | -c | --copy)
        # The original hub's edit had neither, and gh's has neither: hub says so before any
        # file is uploaded.
        [[ $sub == create ]] || refusal=${refusal:-"$1 is not supported with edit (gh release\
 edit prints the release's URL)"}
        if [[ $1 == -o || $1 == --browse ]]; then browse=1; else copy=1; fi
        ;;
      # With one of these gh has its notes, and asks no questions.
      --generate-notes | --notes-from-tag) provided=1 words+=("$1") ;;
      --generate-notes=* | --notes-from-tag=*)
        [[ ${1#*=} == [Ff0]* ]] || provided=1
        words+=("$1")
        ;;
      # gh's other options that take no value.
      --draft=* | --prerelease=* | --latest | --latest=* | --verify-tag | --verify-tag=* | \
        --fail-on-no-commits | --fail-on-no-commits=*) words+=("$1") ;;
      # The options that take a value, gh's own too: their value is not the tag.
      -a | --attach | -m | --message | -F | --file | -t | --commitish | -R | --repo | -n | \
        --notes | --notes-file | --notes-start-tag | --title | --target | --tag | \
        --discussion-category)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -a | --attach) files+=("$2") ;;
          -m | --message) messages+=("$2") ;;
          -F | --file) file=$2 have_file=1 ;;
          -t | --commitish)
            # gh's -t is the title: a value that can be no branch and no commit is one.
            [[ -z $2 ]] || git check-ref-format "refs/heads/$2" 2>/dev/null \
              || refusal=${refusal:-"not a branch or a commit: $(hub::shown "$2") (here $1 is the\
 target, and the title is -m or --title)"}
            words+=(--target "$2")
            ;;
          # For every gh command of this line: in front of the subcommand.
          -R | --repo) repo+=("$1" "$2") ;;
          --title) own_title=$1 ;;&
          -n | --notes | --notes-file) own_notes=$1 provided=1 ;;&
          *) words+=("$1" "$2") ;;
        esac
        shift
        ;;
      *)
        # An option that hub does not know may take the next word as its value.
        words+=("$1") strange=$1
        [[ $1 == *=* ]] || unknown=$1
        ;;
    esac
    shift
  done

  # A refusal waits for the end of the line: --help after it prints the manual.
  [[ -z $refusal ]] || hub::die "$refusal"
  message=$((have_file + ${#messages[@]}))
  [[ -n ${tag-} ]] || hub::usage_error 'the tag is missing'
  ((${#messages[@]} == 0 || have_file == 0)) || hub::usage_error '-m and -F cannot be combined'
  ((! have_file)) || [[ -n $file ]] || hub::usage_error '-F needs a file name'
  # gh opens no editor on a message. Without one, gh release create asks in the terminal.
  if ((edit)); then
    ((! message)) \
      || hub::die '-e is not supported with -m or -F (drop -e to send the message as it is)'
    [[ $sub == create ]] || hub::die '-e is not supported: gh release edit has no editor' \
      '(give the message with -m or -F)'
  fi
  # hub runs a gh command of its own for the tag: the upload of edit, the URL of -o and -c.
  if [[ -n $doubt ]] && { ((browse || copy)) || [[ $sub == edit && ${#files[@]} -gt 0 ]]; }; then
    hub::die "cannot tell whether $(hub::shown "$tag") is the tag or the value of $doubt," \
      'which hub does not know (put the tag first)'
  fi
  # Before gh creates or changes anything, as the original hub opened every file first.
  for i in "${!files[@]}"; do
    # FILE#LABEL, as gh reads it: a name that starts with # has no label.
    path=${files[i]%%#*} && path=${path:-${files[i]}}
    [[ -f $path && -r $path ]] || hub::die "cannot read the file to attach: $(hub::shown "$path")"
    # Newer gh reads a word without a # as a pattern. An empty label keeps it a file name.
    [[ ${files[i]} == *'#'* || $path != *["$glob"]* ]] || files[i]+='#'
    # Among gh's words a name that starts with a dash would be an option.
    [[ ${files[i]} != -* ]] || files[i]=./${files[i]}
  done
  if ((message)); then
    text=$(hub::message "$file" "${messages[@]}") || exit
    title=${text%%$'\n'*}
    [[ $text != *$'\n'* ]] || body=${text#*$'\n'}
    # Only edit -m takes an empty title: there it keeps the release's.
    [[ -n $title || $sub$have_file == edit0 ]] \
      || hub::die 'the title is empty (give it with -m or -F)'
    # Next to gh's own option for the same part, one of the two would be lost. gh's -F is the
    # file with the notes.
    said=-m hint='leave one of them out'
    ((! have_file)) || said=-F hint="here -F reads the title and the notes, and gh's -F FILE is"
    ((! have_file)) || hint+=' --notes-file FILE'
    [[ -z $title || -z $own_title ]] \
      || hub::die "$said and $own_title both give the title ($hint)"
    [[ -z $body || -z $own_notes ]] || hub::die "$said and $own_notes both give the notes ($hint)"
    [[ -z $title ]] || mine+=(--title "$title")
    # edit leaves a part that is empty as it is on GitHub, as the original hub did: gh would
    # erase the notes for --notes ''. Empty notes say nothing next to gh's own either.
    [[ -z $body && ($sub == edit || $provided == 1) ]] || mine+=(--notes "$body")
    words=("${mine[@]}" "${words[@]}") last=$((last + ${#mine[@]}))
  fi
  hub::require_gh

  if [[ $sub == edit ]]; then
    # The tag, and a -- that was typed, change nothing.
    ((${#words[@]} - dashdash + ${#files[@]} > 1)) \
      || hub::die 'nothing to change (give the title and notes with -m or -F, or use -d, -p,' \
        '-t or -a)'
    hub::gh_project "${repo[@]}"
    if ((${#files[@]})); then
      # gh reads the edit only after the files are attached. What it would refuse then is
      # refused now: a second argument, which gh release edit never takes, and an option that
      # gh does not know or whose value it cannot read. With --help gh reads the options, says
      # what is wrong with one, and does nothing else.
      ((${#extra[@]} == 0)) || [[ -n $strange ]] \
        || hub::usage_error "unexpected argument: $(hub::shown "${extra[0]}")"
      if ((${#words[@]} - dashdash > 1)) && [[ ${HUB_NOOP-} != 1 ]]; then
        gh release "${repo[@]}" edit --help "${words[@]}" >/dev/null || exit
      fi
      # The files first: a release that the edit publishes may take no more of them. The
      # original hub replaced an attached file of the same name: gh's --clobber.
      _hub_release_line "$((1 + ${#files[@]}))" "$tag" "${files[@]}" --clobber
      ((${#words[@]} - dashdash > 1)) \
        || hub::exec_gh release "${repo[@]}" upload "${HUB_ARGS[@]}"
      _hub_release_gh "${repo[@]}" upload "${HUB_ARGS[@]}" || exit
    fi
    hub::exec_gh release "${repo[@]}" edit "${words[@]}"
  fi

  # The original hub opened the editor here. gh asks in the terminal instead, and where it
  # cannot ask it would publish a release without a title and without notes.
  if ((! message && ! provided)) && [[ -z $own_title ]] && hub::no_prompt; then
    hub::die "the title and notes come from gh's prompt, which $HUB_WHY" \
      '(give the message with -m or -F)'
  fi
  hub::gh_project "${repo[@]}"
  # When one of gh's questions opens an editor for the notes, it is git's.
  hub::use_git_editor
  words=("${repo[@]}" create "${words[@]:0:last}" "${files[@]}" "${words[@]:last}")
  ((browse || copy)) || hub::exec_gh release "${words[@]}"
  if ((! message && ! provided)); then
    # gh may ask in the terminal: it prints the URL itself.
    _hub_release_gh "${words[@]}" || exit
    shown=1
  elif [[ ${HUB_NOOP-} == 1 ]]; then
    _hub_release_gh "${words[@]}" && url=URL
  else
    # With its notes on the line gh asks nothing, and its output is the URL.
    url=$(gh release "${words[@]}") || rc=$?
    # Anything else is shown as gh printed it, and after a success gh is asked for the URL.
    if ((rc)) || [[ $url != http* || $url == *$'\n'* ]]; then
      [[ -z $url ]] || { printf '%s\n' "$url" && shown=1; }
      ((rc == 0)) || exit "$rc"
      url=''
    fi
  fi
  if [[ -z $url ]]; then
    _hub_release_line 1 "$tag" --json url --jq .url
    if [[ ${HUB_NOOP-} == 1 ]]; then
      _hub_release_gh "${repo[@]}" view "${HUB_ARGS[@]}" && url=URL
    else
      url=$(gh release "${repo[@]}" view "${HUB_ARGS[@]}")
      [[ $url == http* ]] \
        || hub::die "no release for $(hub::shown "$tag") was found after gh release create" \
          "(gh release view $(hub::shown "$tag"))"
    fi
  fi
  # Subshells, so that a missing clipboard tool or browser does not cancel the other action.
  if ((copy)); then (hub::copy "$url") || rc=$?; fi
  if ((browse)); then (hub::open_url "$url") || rc=$?; fi
  # The URL that hub kept gh from printing is not lost when the clipboard or the browser fails.
  ((rc == 0 || shown)) || printf '%s\n' "$url"
  exit "$rc"
}

# _hub_release_line N WORDS... : sets HUB_ARGS to the words of a gh line that hub writes: the
# first N WORDS, gh's arguments, then the others, its options. When an argument starts with a
# dash, as a tag after -- may, the options come first and a -- after them.
_hub_release_line() {
  local n=$1 word
  shift
  HUB_ARGS=("$@")
  for word in "${@:1:n}"; do
    [[ $word != -?* ]] || HUB_ARGS=("${@:n+1}" -- "${@:1:n}")
  done
}

# _hub_release_gh ARGS... : gh release ARGS; under --noop print the line as hub::exec_gh does.
_hub_release_gh() {
  if [[ ${HUB_NOOP-} == 1 ]]; then
    hub::quote "${HUB_GH_ENV[@]}" gh release "$@"
  else
    gh release "$@"
  fi
}
