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
#     changes. With `-a`, hub attaches the files after the other changes.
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
#         > GH_REPO=github.com/rails/rails gh release edit \
#             --title 'Rails 8.1.0' v8.1.0
#         > GH_REPO=github.com/rails/rails gh release upload v8.1.0 rails.zip \
#             --clobber
#
#     A prerelease from a branch, with the title and the notes in a file:
#
#         $ hub release create -p -t 8-1-stable -F notes.md v8.1.1.rc1
#         > GH_REPO=github.com/rails/rails gh release create --title TITLE \
#             --notes BODY --prerelease --target 8-1-stable v8.1.1.rc1
#
# NOTES
#     `-h` or `--help` before the subcommand prints this manual. After the
#     subcommand, it prints gh's help.
#
#     gh can ask for the title and notes only in a terminal with its prompts
#     on. Otherwise `create` stops and asks for `-m` or `-F`, because gh
#     would publish the release with no title and no notes. The prompts are
#     off when `GH_PROMPT_DISABLED` is set, or when gh's `prompt` setting is
#     `disabled`. hub does not stop when the line has one of gh's own
#     `--title`, `--notes`, `--notes-file`, `--generate-notes` or
#     `--notes-from-tag`.
#
#     In `create` and `edit`, `-t` is the target and `-F` reads the message,
#     as in the original hub. In gh they are the title and the notes file:
#     write `--title` and `--notes-file` for those. gh's own options for the
#     title and the notes win over `-m` and `-F`. `hub release new`, gh's
#     other name for `create`, takes gh's options only.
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
#                                       gh attaches them before it publishes
#         release edit TAG              opened the editor without -m or -F;
#                                       give the title and notes with them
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
# the original hub's options. It returns only when the line asks for gh's help.
#
# gh gets the words in the order they were typed, so that it reads its own options itself: an
# option of the original hub becomes gh's where it stood, and the files to attach follow the
# last argument. The title and notes of -m or -F come first: gh's own --title and --notes,
# wherever they stand, are read after them.
_hub_release_write() {
  local sub=${*:$1+2:1} browse=0 copy=0 edit=0 have_file=0 message given=0 untitled=0
  local file='' renamed='' text title='' body='' i path tag url='' shown=0 rc=0 glob='\*?['
  local last=0 dashdash=0
  local -a repo=("${@:2:$1}") words=() files=() messages=() said=()
  shift "$(($1 + 2))"
  # gh's own -n and -R take a value too. Its -t and -F are the original hub's here.
  hub::normalize_opts amFtnR '--attach --message --file --commitish' "$@"
  set -- "${HUB_ARGS[@]}"
  while (($#)); do
    if ((dashdash)) || [[ $1 != -?* ]]; then
      # An argument: the first one is the tag.
      [[ -n ${tag+set} ]] || tag=$1
      words+=("$1") last=${#words[@]}
      shift
      continue
    fi
    case $1 in
      # gh's help for the subcommand: nothing is read, and the line goes to gh as typed.
      -h | --help) return 0 ;;
      --) words+=(--) dashdash=1 ;;
      -d | --draft) words+=(--draft) ;;
      -p | --prerelease) words+=(--prerelease) ;;
      -e | --edit) edit=1 ;;
      -o | --browse | -c | --copy)
        # The original hub's edit had neither: there they are gh's to refuse.
        if [[ $sub == edit ]]; then
          words+=("$1")
        elif [[ $1 == -o || $1 == --browse ]]; then
          browse=1
        else
          copy=1
        fi
        ;;
      # gh's own ways to give the title or the notes.
      --title | --notes | -n | --notes-file | --generate-notes | --notes-from-tag) given=1 ;;&
      --title=* | --notes=* | --notes-file=*) given=1 ;;&
      --generate-notes=* | --notes-from-tag=*) [[ ${1#*=} == [Ff0]* ]] || given=1 ;;&
      # The options that take a value, gh's own too: their value is not the tag.
      -a | --attach | -m | --message | -F | --file | -t | --commitish | -R | --repo | -n | \
        --notes | --notes-file | --notes-start-tag | --title | --target | --tag | \
        --discussion-category)
        (($# >= 2)) || hub::usage_error "$1 needs a value"
        case $1 in
          -a | --attach) files+=("$2") ;;
          -m | --message) messages+=("$2") ;;
          -F | --file) file=$2 have_file=1 ;;
          -t | --commitish) words+=(--target "$2") ;;
          # For every gh command of this line: in front of the subcommand.
          -R | --repo) repo+=("$1" "$2") ;;
          # gh release edit moves the release to this tag: the files go there after it.
          --tag) renamed=$2 ;;&
          *) words+=("$1" "$2") ;;
        esac
        shift
        ;;
      --repo=*) repo+=("$1") ;;
      --tag=*) renamed=${1#*=} ;;&
      *) words+=("$1") ;;
    esac
    shift
  done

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
    if ((have_file)); then
      text=$(cat -- "$file") || hub::die "cannot read the message from $(hub::shown "$file")"
    else
      text=$(printf '%s\n\n' "${messages[@]}")
      # As in the original hub, an empty first -m is an empty title: a stand-in keeps the
      # paragraphs after it in the notes.
      [[ ${messages[0]} == *[![:space:]]* ]] || untitled=1 text=$'-\n\n'$text
    fi
    text=$(hub::split_message "$text")
    ((untitled)) || title=${text%%$'\n'*}
    [[ $text != *$'\n'* ]] || body=${text#*$'\n'}
    # Only edit -m takes an empty title: there it keeps the release's.
    [[ -n $title || $sub$have_file == edit0 ]] \
      || hub::die 'the title is empty (give it with -m or -F)'
    # edit leaves a part that is empty as it is on GitHub, as the original hub did. gh would
    # erase the notes for --notes ''.
    [[ -z $title ]] || said+=(--title "$title")
    [[ -z $body && $sub == edit ]] || said+=(--notes "$body")
    words=("${said[@]}" "${words[@]}") last=$((last + ${#said[@]}))
  fi
  hub::require_gh

  if [[ $sub == edit ]]; then
    # The tag, and a -- that was typed, change nothing.
    ((${#words[@]} - dashdash + ${#files[@]} > 1)) \
      || hub::die 'nothing to change (give the title and notes with -m or -F, or use -d, -p,' \
        '-t or -a)'
    hub::gh_project "${repo[@]}"
    if ((${#words[@]} - dashdash > 1)); then
      ((${#files[@]})) || hub::exec_gh release "${repo[@]}" edit "${words[@]}"
      _hub_release_gh "${repo[@]}" edit "${words[@]}" || exit
    fi
    # The original hub replaced an attached file of the same name: gh's --clobber.
    _hub_release_line "$((1 + ${#files[@]}))" "${renamed:-$tag}" "${files[@]}" --clobber
    hub::exec_gh release "${repo[@]}" upload "${HUB_ARGS[@]}"
  fi

  # The original hub opened the editor here. gh asks in the terminal instead, and where it
  # cannot ask it would publish a release without a title and without notes.
  if ((! message && ! given)) && hub::no_prompt; then
    hub::die "the title and notes come from gh's prompt, which $HUB_WHY" \
      '(give the message with -m or -F)'
  fi
  hub::gh_project "${repo[@]}"
  words=("${repo[@]}" create "${words[@]:0:last}" "${files[@]}" "${words[@]:last}")
  ((browse || copy)) || hub::exec_gh release "${words[@]}"
  if ((! message)); then
    # gh may ask in the terminal: it prints the URL itself.
    _hub_release_gh "${words[@]}" || exit
    shown=1
  elif [[ ${HUB_NOOP-} == 1 ]]; then
    _hub_release_gh "${words[@]}" && url=URL
  else
    # With the title and notes on its line gh asks nothing, and its output is the URL.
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
