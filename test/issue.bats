#!/usr/bin/env bats
# hub issue: gh issue with show as view and list for no subcommand, and create and update with
# the original hub's options.
# Not testable here: gh's editor itself (the stub stands in for gh; what hub hands to gh for the
# editor, and the refusals without a terminal, are tested).

load test_helper

# record_gh : from here on, keep in $HUB_TEST_TMP the words of the last gh issue create
# (create.args) and of the last gh api PATCH (patch.args), NUL-separated, and for the create
# where its standard output went (create.stdout) and the editor it was given (create.editor).
record_gh() {
  mkdir -p "$HUB_TEST_TMP/rec"
  cat >"$HUB_TEST_TMP/rec/gh" <<'EOF'
#!/usr/bin/env bash
case " $* " in
  ' issue create '* | ' issue -'*' create '*)
    printf '%s\0' "$@" >"$HUB_TEST_TMP/create.args"
    stdout=captured
    if [[ -t 1 ]]; then stdout=terminal; fi
    printf '%s\n' "$stdout" >"$HUB_TEST_TMP/create.stdout"
    printf '%s\n' "${GH_EDITOR-unset}" "${HUB_GIT_EDITOR-unset}" >"$HUB_TEST_TMP/create.editor"
    ;;
  *' --method PATCH '*) printf '%s\0' "$@" >"$HUB_TEST_TMP/patch.args" ;;
esac
exec "$HUB_TEST_ROOT/test/stubs/gh" "$@"
EOF
  chmod +x "$HUB_TEST_TMP/rec/gh"
  PATH=$HUB_TEST_TMP/rec:$PATH
}

# recorded KIND : the words of the last recorded call of KIND, create or patch, each in <>.
recorded() {
  local -a words
  mapfile -d '' words <"$HUB_TEST_TMP/$1.args"
  printf '<%s>' "${words[@]}"
}

ISSUE='https://github.com/mislav/hub/issues/7'
USAGE='usage: hub issue [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-ISSUE-ARGS...]'
PATCH='api --hostname github.com --method PATCH repos/mislav/hub/issues'
NEWEST='issue list --author @me --state all --limit 1 --json url --jq .[0].url'
MILESTONES='api --hostname github.com --paginate repos/mislav/hub/milestones'

# hub_repo : a clone of mislav/hub, the project.
hub_repo() { make_repo work origin=https://github.com/mislav/hub.git; }

# stub_create [URL [STATUS]] : gh issue create prints URL (default: $ISSUE).
stub_create() { stub_gh 'issue *create*' "${1-$ISSUE}" "${2-}"; }

# stub_update : gh api answers the PATCH of an issue with nothing, as with --jq empty.
stub_update() { stub_gh 'api --hostname * --method PATCH *' ''; }

# stub_milestones : the open milestones of mislav/hub, as hub asks gh for them.
stub_milestones() {
  stub_gh 'api --hostname github.com --paginate repos/mislav/hub/milestones*' \
    '237 prerelease\n42 Hello World!\n8 2.0'
}

@test "hub issue without arguments runs gh issue list for the project" {
  make_repo work origin=https://github.com/mislav/hub.git
  stub_gh 'issue list' '#7  Crash on start  bug'
  run hub issue
  assert_success
  assert_output_equals '#7  Crash on start  bug'
  assert_equals "$(gh_calls)" 'GH_REPO=github.com/mislav/hub gh issue list'
}

@test "hub issue with an option first inserts list before it" {
  stub_gh 'issue list *' ''
  run hub issue -s closed -L 5
  assert_success
  assert_equals "$(gh_calls)" 'gh issue list -s closed -L 5'
}

@test "hub issue reads a word after an option as that option's, not as the subcommand" {
  stub_gh 'issue *' ''
  hub issue -s show
  hub issue --label show list
  hub issue -sclosed show 12
  hub issue -s create -m Crash
  hub issue -l update 12
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue list -s show' \
    'gh issue list --label show list' 'gh issue list -sclosed show 12' \
    'gh issue list -s create -m Crash' 'gh issue list -l update 12')"
}

@test "hub issue -- inserts list before the --" {
  stub_gh 'issue *' ''
  run hub issue -- show 12
  assert_success
  run hub issue -R cli/cli -- show
  assert_success
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue list -- show 12' \
    'gh issue -R cli/cli list -- show')"
}

@test "hub issue show runs gh issue view with the rest in place" {
  stub_gh 'issue view *' 'Crash on start #7'
  run hub issue show 7 --comments
  assert_success
  assert_output_equals 'Crash on start #7'
  assert_equals "$(gh_calls)" 'gh issue view 7 --comments'
}

@test "hub issue keeps -R and --repo in front of the subcommand" {
  stub_gh 'issue *' ''
  hub issue -R cli/cli show 12
  hub issue -Rcli/cli show 13
  hub issue --repo cli/cli show 14
  hub issue --repo=cli/cli -s open
  hub issue -R cli/cli
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue -R cli/cli view 12' \
    'gh issue -Rcli/cli view 13' 'gh issue --repo cli/cli view 14' \
    'gh issue --repo=cli/cli list -s open' 'gh issue -R cli/cli list')"
}

@test "hub issue -R or --repo without a value leaves the arguments to gh" {
  stub_gh 'issue -R' 'flag needs an argument: -R' 1
  stub_gh 'issue --repo' 'flag needs an argument: --repo' 1
  run hub issue -R
  assert_status 1
  assert_output_equals 'flag needs an argument: -R'
  run hub issue --repo
  assert_status 1
  assert_output_equals 'flag needs an argument: --repo'
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue -R' 'gh issue --repo')"
}

@test "hub issue hands the subcommands other than create and update to gh unchanged" {
  stub_gh 'issue *' ''
  hub issue close 12 --duplicate-of 7
  hub issue edit 12 -m 'Version 1.0' -F body.md --add-label bug
  hub issue labels
  hub issue transfer 12 cli
  hub issue new -m 'Version 1.0'
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue close 12 --duplicate-of 7' \
    'gh issue edit 12 -m Version 1.0 -F body.md --add-label bug' 'gh issue labels' \
    'gh issue transfer 12 cli' 'gh issue new -m Version 1.0')"
}

@test "hub issue keeps every argument whole and an empty word as the subcommand" {
  stub_gh 'issue*' ''
  bin=$(recording_gh)
  PATH=$bin:$PATH run hub issue create --title 'two words' --body '' --label 'a,b c'
  assert_success
  assert_equals "$(<args)" "$(printf '%s\n' issue create --title 'two words' --body '' \
    --label 'a,b c')"
  PATH=$bin:$PATH run hub issue '' show 12
  assert_success
  assert_equals "$(<args)" "$(printf '%s\n' issue '' show 12)"
}

@test "hub issue gives gh its standard input" {
  stub_gh 'issue create *' ''
  PATH=$(recording_gh stdin):$PATH run hub issue create -t Crash --body-file - \
    <<<'It crashes on start.'
  assert_success
  assert_equals "$(<args)" "$(printf '%s\n' issue create -t Crash --body-file -)"
  assert_equals "$(<stdin)" 'It crashes on start.'
}

@test "hub issue gives gh the project in GH_REPO, no host, and keeps the user's variables" {
  make_repo work origin=https://github.com/mislav/hub.git \
    upstream=https://github.com/github/hub.git
  stub_gh 'issue*' ''
  bin=$(recording_gh)
  PATH=$bin:$PATH run hub issue show 12
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/args")" "$(printf '%s\n' issue view 12)"
  assert_equals "$(<"$HUB_TEST_TMP/env")" 'GH_HOST=unset GH_REPO=github.com/github/hub'
  PATH=$bin:$PATH run hub issue -R cli/cli
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/env")" 'GH_HOST=unset GH_REPO=unset'
  GH_REPO=cli/cli GH_HOST=ghe.example.com PATH=$bin:$PATH run hub issue
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/env")" 'GH_HOST=ghe.example.com GH_REPO=cli/cli'
}

@test "hub issue names a project on another host with its host" {
  two_hosts
  make_repo app origin=https://ghe.example.com/team/app.git
  run hub --noop issue -s closed
  assert_success
  assert_output_equals 'GH_REPO=ghe.example.com/team/app gh issue list -s closed'
}

@test "hub issue passes hub 2.x's GITHUB_HOST to gh as GH_HOST unless GH_HOST is set" {
  stub_gh 'issue*' ''
  bin=$(recording_gh)
  GITHUB_HOST=ghe.example.com PATH=$bin:$PATH run hub issue
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/env")" 'GH_HOST=ghe.example.com GH_REPO=unset'
  GITHUB_HOST=ghe.example.com GH_HOST=github.com PATH=$bin:$PATH run hub issue
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/env")" 'GH_HOST=github.com GH_REPO=unset'
}

# gh's parent is git (hub's re-entry through git's alias) only when hub's process became gh.
@test "hub issue hands its process over to gh, for create without -o or -c too" {
  stub_gh 'issue*' ''
  bin=$(recording_gh)
  PATH=$bin:$PATH run hub issue
  assert_success
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
  rm "$HUB_TEST_TMP/parent"
  PATH=$bin:$PATH run hub issue create -m Crash
  assert_success
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
}

@test "hub issue runs outside a repository" {
  stub_gh 'issue *' ''
  run hub issue -R cli/cli show 3
  assert_success
  assert_equals "$(gh_calls)" 'gh issue -R cli/cli view 3'
}

@test "hub issue exits with gh's status and relays its messages" {
  stub_gh 'issue view 99' 'GraphQL: Could not resolve to an issue with the number of 99.' 1
  run hub issue show 99
  assert_status 1
  assert_output_equals 'GraphQL: Could not resolve to an issue with the number of 99.'
  assert_equals "$(gh_calls)" 'gh issue view 99'
}

@test "hub --noop issue prints the gh command instead of running it" {
  run hub --noop issue show 12
  assert_success
  assert_output_equals 'gh issue view 12'
  run hub --noop issue create -t 'two words' -b ''
  assert_success
  assert_output_equals "gh issue create -t two\\ words -b ''"
  assert_gh_not_called
}

@test "hub issue --help and -h before the subcommand print hub's manual" {
  run hub issue --help
  assert_success
  assert_manual issue
  run hub issue -h
  assert_success
  assert_manual issue
  run hub issue -R cli/cli --help
  assert_success
  assert_manual issue
  run hub issue -R cli/cli -h
  assert_success
  assert_manual issue
  assert_gh_not_called
}

@test "hub issue -R or --repo with -h or --help as the value prints hub's manual" {
  run hub issue -R --help
  assert_success
  assert_manual issue
  run hub issue --repo -h
  assert_success
  assert_manual issue
  assert_gh_not_called
}

@test "hub issue -R --help before a subcommand goes to gh, which refuses the value" {
  stub_gh 'issue *' ''
  run hub issue -R --help list
  assert_success
  assert_equals "$(gh_calls)" 'gh issue -R --help list'
}

@test "hub issue --help and -h after the subcommand are gh's" {
  stub_gh 'issue view *' 'Display the title, body, and other information about an issue.'
  stub_gh 'issue list -h' 'List issues in a GitHub repository.'
  run hub issue show --help
  assert_success
  assert_output_equals 'Display the title, body, and other information about an issue.'
  run hub issue list -h
  assert_success
  assert_output_equals 'List issues in a GitHub repository.'
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh issue view --help' 'gh issue list -h')"
}

@test "hub help issue prints the same manual, naming gh's spellings" {
  run hub help issue
  assert_success
  assert_manual issue
  assert_output_contains 'gh issue edit N'
  assert_output_contains 'gh label list'
}

@test "hub issue without gh says gh is needed" {
  PATH=$(no_gh_path) run hub issue
  assert_status 1
  assert_output_equals 'hub issue: this command needs the GitHub CLI, gh (https://cli.github.com)'
  PATH=$(no_gh_path) run hub issue create -m Crash
  assert_status 1
  assert_output_equals 'hub issue: this command needs the GitHub CLI, gh (https://cli.github.com)'
  PATH=$(no_gh_path) run hub issue create -o -m Crash
  assert_status 1
  assert_output_equals 'hub issue: this command needs the GitHub CLI, gh (https://cli.github.com)'
  hub_repo
  PATH=$(no_gh_path) run hub issue update 12 -s closed
  assert_status 1
  assert_output_equals 'hub issue: this command needs the GitHub CLI, gh (https://cli.github.com)'
}

# create

@test "hub issue create -m makes the first paragraph the title and the rest the body" {
  hub_repo
  record_gh
  stub_create
  run hub issue create -m 'Crash on start'
  assert_success
  assert_output_equals "$ISSUE"
  assert_equals "$(recorded create)" '<issue><create><--title><Crash on start><--body><>'
  assert_equals "$(gh_calls)" \
    'GH_REPO=github.com/mislav/hub gh issue create --title Crash on start --body '
  run hub issue create -m $'Crash\non start' -m $'\n    code one\n    code two\n' -m 'Done.'
  assert_success
  assert_equals "$(recorded create)" \
    $'<issue><create><--title><Crash on start><--body><    code one\n    code two\n\n\nDone.>'
}

@test "hub issue create -F reads the message from a file, and from standard input for -" {
  record_gh
  stub_create
  printf '\n\nCrash on start\n\n\n  indented\nsecond\n\n\n' >message.md
  mkdir sub
  cd sub
  run hub issue create -F ../message.md
  assert_success
  assert_equals "$(recorded create)" \
    $'<issue><create><--title><Crash on start><--body><  indented\nsecond>'
  run hub issue create --file=../message.md
  assert_success
  assert_equals "$(recorded create)" \
    $'<issue><create><--title><Crash on start><--body><  indented\nsecond>'
  run hub issue create -F - <<<$'Crash on start\r\n\r\nIt prints nothing.\r'
  assert_success
  assert_equals "$(recorded create)" \
    '<issue><create><--title><Crash on start><--body><It prints nothing.>'
  run hub issue create --file - <<<'Only a title'
  assert_success
  assert_equals "$(recorded create)" '<issue><create><--title><Only a title><--body><>'
}

@test "hub issue create reads short, long, attached and clustered option spellings alike" {
  stub_create
  local expected='gh issue create --title Crash --body It crashes. --assignee alice,bob'
  expected+=' --milestone Version 1.0 --label bug,ui'
  hub issue create -m Crash -m 'It crashes.' -a alice,bob -M 'Version 1.0' -l bug,ui
  hub issue create --message Crash --message 'It crashes.' --assign alice,bob \
    --milestone 'Version 1.0' --labels bug,ui
  hub issue create --message=Crash --message='It crashes.' --assign=alice,bob \
    --milestone='Version 1.0' --labels=bug,ui
  hub issue create -mCrash -m'It crashes.' -aalice,bob -M'Version 1.0' -lbug,ui
  assert_equals "$(gh_calls)" "$(printf '%s\n' "$expected" "$expected" "$expected" "$expected")"
}

@test "hub issue create keeps the order of the options that go to gh, each value whole" {
  record_gh
  stub_create
  run hub issue create -l 'good first issue' -a alice -l bug,ui -M 'Version 1.0' -a bob \
    -m 'Crash on start'
  assert_success
  local expected='<issue><create><--title><Crash on start><--body><><--label><good first issue>'
  expected+='<--assignee><alice><--label><bug,ui><--milestone><Version 1.0><--assignee><bob>'
  assert_equals "$(recorded create)" "$expected"
  # A value that looks like an option is a value.
  run hub issue create --message -oc -l -e -a --copy
  assert_success
  assert_equals "$(recorded create)" \
    '<issue><create><--title><-oc><--body><><--label><-e><--assignee><--copy>'
  assert_equals "$(opened)$(copied)" ''
}

@test "hub issue create passes gh's own options to gh where they stood" {
  record_gh
  stub_create
  run hub issue create -l bug -t Crash -a alice -b -o -p Roadmap --template -c -w
  assert_success
  local expected='<issue><create><--label><bug><-t><Crash><--assignee><alice><-b><-o><-p>'
  assert_equals "$(recorded create)" "$expected<Roadmap><--template><-c><-w>"
  # Next to gh's own option for the body, a message without one gives the title alone.
  run hub issue create -m Crash -T 'Bug report' --type=Bug --parent 12 --body-file - -- extra -m
  assert_success
  expected='<issue><create><--title><Crash><-T><Bug report><--type><Bug><--parent><12>'
  assert_equals "$(recorded create)" "$expected<--body-file><-><--><extra><-m>"
  # A value of gh's own option is a value: attached, or looking like options of hub's.
  run hub issue create -t Crash -bBody -pRoadmap --attach -oc --parent=-m
  assert_success
  assert_equals "$(recorded create)" \
    '<issue><create><-t><Crash><-b><Body><-p><Roadmap><--attach><-oc><--parent><-m>'
  assert_equals "$(opened)$(copied)" ''
  # gh's long names for hub's -a and -l, a cluster with gh's -w, and a word gh will refuse.
  run hub issue create --assignee -c --label -o -wt Crash stray
  assert_success
  assert_equals "$(recorded create)" \
    '<issue><create><--assignee><-c><--label><-o><-w><-t><Crash><stray>'
  # Nothing was opened or copied: -o and -c were values every time.
  assert_equals "$(opened)$(copied)" ''
}

@test "hub issue create takes -R before and after the subcommand, and GH_REPO from the caller" {
  hub_repo
  stub_create
  hub issue -R cli/cli create -m Crash
  hub issue -Rcli/cli create -m Crash
  hub issue --repo=cli/cli create -m Crash
  hub issue create -R cli/cli -m Crash
  hub issue create -m Crash --repo=cli/cli
  hub issue create -Rcli/cli -m Crash
  GH_REPO=cli/cli hub issue create -m Crash
  hub issue create -m Crash
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    'gh issue -R cli/cli create --title Crash --body ' \
    'gh issue -Rcli/cli create --title Crash --body ' \
    'gh issue --repo=cli/cli create --title Crash --body ' \
    'gh issue create --title Crash --body  -R cli/cli' \
    'gh issue create --title Crash --body  --repo cli/cli' \
    'gh issue create --title Crash --body  -R cli/cli' \
    'GH_REPO=cli/cli gh issue create --title Crash --body ' \
    'GH_REPO=github.com/mislav/hub gh issue create --title Crash --body ')"
}

@test "hub issue create refuses message options that contradict each other" {
  run hub issue create -m Crash -F message.md
  assert_status 1
  assert_line_equals 0 'hub issue: -m and -F cannot be combined'
  assert_line_equals 1 "$USAGE"
  run hub issue create -F ''
  assert_status 1
  assert_line_equals 0 'hub issue: -F needs a file name'
  assert_line_equals 1 "$USAGE"
  run hub issue create -l bug -m
  assert_status 1
  assert_line_equals 0 'hub issue: -m needs a value'
  assert_line_equals 1 "$USAGE"
  run hub issue create -m Crash --labels
  assert_status 1
  assert_line_equals 0 'hub issue: --labels needs a value'
  # gh's own options too: hub says so before it looks for a terminal.
  local option
  for option in -R --repo -t --title --body-file -T; do
    run hub issue create "$option"
    assert_status 1
    assert_line_equals 0 "hub issue: $option needs a value"
    assert_line_equals 1 "$USAGE"
  done
  assert_gh_not_called
}

@test "hub issue create refuses a title or a body that is given twice, gh's way and hub's" {
  hub_repo
  stub_create
  local mine="here -m is the message, and gh's -m MILESTONE is -M MILESTONE"
  local file="here -F reads the message, and gh's -F FILE is --body-file FILE"
  # gh's -m is the milestone: as hub's message it would replace the title that -t gave.
  run hub issue create -t 'Crash on start' -b 'It crashes.' -m v1.0
  assert_status 1
  assert_output_equals "hub issue: -m and -t both give the title ($mine)"
  run hub issue create --title=Crash -m Crash
  assert_status 1
  assert_output_equals "hub issue: -m and --title both give the title ($mine)"
  # gh's -F is the file with the body: as hub's message its first paragraph is the title.
  printf 'It crashes.\n\nEvery time.\n' >body.md
  run hub issue create -t 'Crash on start' -F body.md
  assert_status 1
  assert_output_equals "hub issue: -F and -t both give the title ($file)"
  run hub issue create -m Crash -m 'It crashes.' --body-file body.md
  assert_status 1
  assert_output_equals "hub issue: -m and --body-file both give the body ($mine)"
  run hub issue create -F body.md -b 'Another body'
  assert_status 1
  assert_output_equals "hub issue: -F and -b both give the body ($file)"
  assert_gh_not_called
  # gh's -T is the body too, and its --recover both the title and the body.
  run hub issue create -m Crash -m 'It crashes.' --template 'Bug report'
  assert_status 1
  assert_output_equals "hub issue: -m and --template both give the body ($mine)"
  run hub issue create -m Crash --recover input.json
  assert_status 1
  assert_output_equals "hub issue: -m and --recover both give the title ($mine)"
  assert_gh_not_called
  # gh refuses its --template next to a --body: hub adds no empty body of its own.
  run hub --noop issue create -m Crash -T 'Bug report'
  assert_output_equals \
    "GH_REPO=github.com/mislav/hub gh issue create --title Crash -T Bug\\ report"
  # A title from -m and a body from gh's option lose nothing.
  run hub issue create -m Crash --body-file body.md -M v1.0
  assert_success
  assert_equals "$(gh_calls)" "GH_REPO=github.com/mislav/hub\
 gh issue create --title Crash --body-file body.md --milestone v1.0"
}

@test "hub issue create stops when its own option may be the value of one it does not know" {
  hub_repo
  stub_create
  local doubt='which hub does not know'
  run hub issue create -m Crash --future -o
  assert_status 1
  assert_output_equals "hub issue: cannot tell whether -o is an option or the value of --future,\
 $doubt (write --future=VALUE, or put -o before it)"
  run hub issue create -X -m Crash
  assert_status 1
  assert_output_contains 'cannot tell whether -m is an option or the value of -X'
  assert_gh_not_called
  # The ways past it: the value attached, a word in between, and gh's --web, which takes none.
  local created="GH_REPO=github.com/mislav/hub gh issue create --title Crash --body ''"
  run hub --noop issue create --future=1 -m Crash
  assert_output_equals "$created --future=1"
  run hub --noop issue create --other value -m Crash
  assert_output_equals "$created --other value"
  run hub --noop issue create -w -m Crash
  assert_output_equals "$created -w"
  run hub --noop issue create --web -l bug -m Crash
  assert_output_equals "$created --web --label bug"
  # Written apart from hub's options, or with its value attached, the line is gh's to read.
  run hub issue create -o -m Crash --future=1 --other value -w
  assert_success
  assert_equals "$(gh_calls)" "GH_REPO=github.com/mislav/hub\
 gh issue create --title Crash --body  --future=1 --other value -w"
}

@test "hub issue create refuses an empty title and a file it cannot read" {
  run hub issue create -m ''
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  run hub issue create -F - <<<$'\n  \n'
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  # An empty first -m is an empty title, as in the original hub: the next one is not the title.
  run hub issue create -m '' -m 'Steps to reproduce' -m 'It crashes.'
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  run hub issue create -e -m ' ' -m 'Steps to reproduce'
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  run hub issue create -F missing.md
  assert_status 1
  assert_line_equals 1 'hub issue: cannot read the message from missing.md'
  run hub issue create -F $'no\nsuch'
  assert_status 1
  assert_output_contains "hub issue: cannot read the message from \$'no\\nsuch'"
  assert_gh_not_called
}

@test "hub issue create without a message opens the editor git uses, in a terminal" {
  hub_repo
  unset GH_PROMPT_DISABLED
  git config core.editor 'my-editor --wait'
  stub_gh 'config get prompt' enabled
  record_gh
  stub_create
  run in_terminal "$HUB_BIN" issue create </dev/null
  assert_success
  assert_output_contains "$ISSUE"
  assert_equals "$(gh_calls)" $'gh config get prompt
GH_REPO=github.com/mislav/hub gh issue create --editor'
  # Plain words go to gh as they are: gh names the editor in its questions by the first word.
  assert_equals "$(<"$HUB_TEST_TMP/create.editor")" $'my-editor --wait\nunset'
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" terminal
  # An editor that git would start through the shell goes through one for gh too.
  git config core.editor '"$HOME/bin/my editor" --wait'
  run in_terminal "$HUB_BIN" issue create </dev/null
  assert_success
  [[ $(sed -n 1p "$HUB_TEST_TMP/create.editor") == 'sh -c '* ]]
  assert_equals "$(sed -n 2p "$HUB_TEST_TMP/create.editor")" '"$HOME/bin/my editor" --wait'
  git config core.editor 'my-editor --wait'
  # The options that are not the message leave the editor to open.
  run in_terminal "$HUB_BIN" issue create -l bug -a alice -M v1 -R cli/cli </dev/null
  assert_success
  assert_equals "$(recorded create)" \
    '<issue><create><--editor><--label><bug><--assignee><alice><--milestone><v1><-R><cli/cli>'
}

@test "hub issue create -e opens the editor in a terminal, starting from the message" {
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  record_gh
  stub_create
  local spelling
  for spelling in -e --edit --editor; do
    GIT_EDITOR='my-editor --wait' run in_terminal "$HUB_BIN" issue create "$spelling" \
      -m 'Crash on start' -m 'No output.' -l bug </dev/null
    assert_success
    assert_equals "$(recorded create)" \
      '<issue><create><--title><Crash on start><--body><No output.><--editor><--label><bug>'
    assert_equals "$(sed -n 1p "$HUB_TEST_TMP/create.editor")" 'my-editor --wait'
  done
  # An empty message is no message, and gh's own options do not keep -e from the editor.
  run in_terminal "$HUB_BIN" issue create -e -m '' </dev/null
  assert_success
  assert_equals "$(recorded create)" '<issue><create><--editor>'
  run in_terminal "$HUB_BIN" issue create -t Crash -e </dev/null
  assert_success
  assert_equals "$(recorded create)" '<issue><create><--editor><-t><Crash>'
}

@test "hub issue create leaves a line with gh's own words to gh: no editor, no questions" {
  hub_repo
  unset GH_PROMPT_DISABLED
  git config core.editor 'my-editor --wait'
  stub_gh 'config get prompt' disabled
  record_gh
  stub_create
  local line
  local -a words
  for line in '-t Crash' '--web' '--assignee alice --label bug' '--editor=false' '-- x' stray; do
    read -r -a words <<<"$line"
    run in_terminal "$HUB_BIN" issue create "${words[@]}" </dev/null
    assert_success
    assert_equals "$(recorded create)" "<issue><create>$(printf '<%s>' "${words[@]}")"
    # An editor that gh opens for one of its own questions is git's too, under its own name.
    assert_equals "$(sed -n 1p "$HUB_TEST_TMP/create.editor")" 'my-editor --wait'
  done
  # Without a terminal too: gh says what it misses.
  run hub issue create -t Crash
  assert_success
  assert_equals "$(gh_calls | grep -c 'config get')" 0
}

@test "hub issue create without a message and without a terminal refuses, as gh would" {
  stub_create
  local expected='hub issue: the editor for the message needs a terminal'
  expected+=' (give the message with -m or -F)'
  run hub issue create </dev/null
  assert_status 1
  assert_output_equals "$expected"
  run hub issue -R cli/cli create -l bug -a alice -M v1 -o -c
  assert_status 1
  assert_output_equals "$expected"
  run hub issue create -e
  assert_status 1
  assert_output_equals "$expected"
  run hub issue create -e -m ''
  assert_status 1
  assert_output_equals "$expected"
  # In a terminal the reason is the variable the tests set.
  run in_terminal "$HUB_BIN" issue create </dev/null
  assert_status 1
  assert_output_contains \
    'hub issue: the editor for the message is off while GH_PROMPT_DISABLED is set (give the'
  unset GH_PROMPT_DISABLED
  run in_terminal bash -o pipefail -c '"$HUB_BIN" issue create | cat' </dev/null
  assert_status 1
  assert_output_contains "$expected"
  assert_gh_not_called
  stub_gh 'config get prompt' disabled
  expected="hub issue: the editor for the message is off while gh's prompt setting is disabled"
  run in_terminal "$HUB_BIN" issue create </dev/null
  assert_status 1
  assert_output_contains "$expected (give the message with -m or -F)"
  assert_equals "$(gh_calls)" 'gh config get prompt'
}

@test "hub issue create -e with a message and without a terminal says to drop -e" {
  stub_create
  local expected='hub issue: -e opens the editor, which needs a terminal'
  expected+=' (drop -e to send the message as it is)'
  run hub issue create -e -m Crash
  assert_status 1
  assert_output_equals "$expected"
  run hub issue create -m Crash --edit </dev/null
  assert_status 1
  assert_output_equals "$expected"
  run in_terminal "$HUB_BIN" issue create -e -m Crash </dev/null
  assert_status 1
  assert_output_contains '-e opens the editor, which is off while GH_PROMPT_DISABLED is set'
  assert_gh_not_called
}

@test "hub issue create with a message asks gh nothing about prompts" {
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' disabled
  stub_create
  run in_terminal "$HUB_BIN" issue create -m Crash </dev/null
  assert_success
  assert_equals "$(gh_calls)" 'gh issue create --title Crash --body '
}

@test "hub issue create -o and -c open and copy the URL gh prints, and print nothing" {
  hub_repo
  record_gh
  stub_create
  run hub issue create -o -c -m Crash
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$ISSUE"
  assert_equals "$(copied)" "$ISSUE"
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" captured
  assert_equals "$(gh_calls)" \
    'GH_REPO=github.com/mislav/hub gh issue create --title Crash --body '
  rm "$HUB_TEST_TMP/browser.log" "$HUB_TEST_TMP/clipboard"
  run hub issue create --browse -m Crash
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$ISSUE"
  assert_equals "$(copied)" ''
  rm "$HUB_TEST_TMP/browser.log"
  run hub issue create --copy -F - <<<'Crash'
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" ''
  assert_equals "$(copied)" "$ISSUE"
  # The URL is the last line of what gh prints.
  stub_create "Creating issue in mislav/hub\n$ISSUE"
  run hub issue create -ocm Crash
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$ISSUE"
}

@test "hub issue create -o captures a line of gh's own that needs no terminal" {
  record_gh
  stub_create
  run hub issue create -t Crash -b 'It crashes.' -o
  assert_success
  assert_output_equals ''
  assert_equals "$(recorded create)" '<issue><create><-t><Crash><-b><It crashes.>'
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" captured
  assert_equals "$(opened)" "$ISSUE"
}

@test "hub issue create -o stops with gh's status when gh fails, and shows what gh printed" {
  stub_create "$ISSUE" 4
  run hub issue create -o -c -m Crash
  assert_status 4
  assert_output_equals "$ISSUE"
  assert_equals "$(opened)$(copied)" ''
  # gh's own message comes through too.
  stub_create '' 1
  PATH=$(failing_gh 'GraphQL: Could not resolve to a Repository'):$PATH \
    run hub issue create -o -m Crash
  assert_status 1
  assert_output_equals 'GraphQL: Could not resolve to a Repository'
  assert_equals "$(opened)" ''
}

@test "hub issue create -o claims nothing when gh prints no URL" {
  local expected='hub issue: gh issue create printed no URL to open or copy'
  expected+=' (gh issue list --author @me --state all)'
  stub_create ''
  run hub issue create -o -c -m Crash --web
  assert_status 1
  assert_output_equals "$expected"
  stub_create 'Opening github.com/mislav/hub/issues/new in your browser.'
  run hub issue create -o -c -m Crash --web
  assert_status 1
  assert_output_equals "Opening github.com/mislav/hub/issues/new in your browser.
$expected"
  assert_equals "$(opened)$(copied)" ''
}

@test "hub issue create -o and -c after the editor take your newest issue in the repository" {
  hub_repo
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  record_gh
  stub_create
  stub_gh 'issue *list *' 'https://github.com/mislav/hub/issues/8'
  run in_terminal "$HUB_BIN" issue create -o -c </dev/null
  assert_success
  # gh had the terminal, and printed its URL there.
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" terminal
  assert_output_contains "$ISSUE"
  assert_equals "$(opened)" 'https://github.com/mislav/hub/issues/8'
  assert_equals "$(copied)" 'https://github.com/mislav/hub/issues/8'
  assert_equals "$(gh_calls)" "gh config get prompt
GH_REPO=github.com/mislav/hub gh issue create --editor
GH_REPO=github.com/mislav/hub gh $NEWEST"
  # In the repository the line names, wherever it names it.
  run in_terminal "$HUB_BIN" issue -R cli/cli create -e -m Crash -o </dev/null
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" "gh issue -R cli/cli list ${NEWEST#issue list }"
  run in_terminal "$HUB_BIN" issue create -e -o --repo=cli/cli </dev/null
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" "gh issue list --repo cli/cli ${NEWEST#issue list }"
  GH_REPO=cli/cli run in_terminal "$HUB_BIN" issue create --edit -c </dev/null
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" "GH_REPO=cli/cli gh $NEWEST"
  # gh has printed the new issue's URL: hub prints none when the browser fails.
  HUB_TEST_BROWSER_STATUS=19 run in_terminal "$HUB_BIN" issue create -o </dev/null
  assert_status 19
  assert_output_lacks 'issues/8'
}

@test "hub issue create -o after the editor stops when gh fails or no issue of yours is found" {
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  stub_create '' 1
  run in_terminal "$HUB_BIN" issue create -o </dev/null
  assert_status 1
  assert_equals "$(gh_calls | grep -c 'issue list')" 0
  stub_create
  stub_gh 'issue list *' 'null'
  run in_terminal "$HUB_BIN" issue create -o -c </dev/null
  assert_status 1
  local expected='hub issue: no issue of yours was found after gh issue create'
  assert_output_contains "$expected (gh issue list --author @me --state all)"
  assert_equals "$(opened)$(copied)" ''
}

@test "hub issue create -o lets gh keep the terminal when its setting prefers the editor" {
  unset GH_PROMPT_DISABLED
  record_gh
  stub_create
  stub_gh 'issue list *' 'https://github.com/mislav/hub/issues/8'
  stub_gh 'config get prefer_editor_prompt' disabled
  run in_terminal "$HUB_BIN" issue create -o -m Crash </dev/null
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" captured
  assert_equals "$(opened)" "$ISSUE"
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh config get prefer_editor_prompt' \
    'gh issue create --title Crash --body ')"
  : >"$HUB_TEST_GH_LOG"
  stub_gh 'config get prefer_editor_prompt' enabled
  run in_terminal "$HUB_BIN" issue create -c -m Crash </dev/null
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/create.stdout")" terminal
  assert_equals "$(copied)" 'https://github.com/mislav/hub/issues/8'
  # hub names the editor to gh, so that gh refuses what would create nothing, such as --web.
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh config get prefer_editor_prompt' \
    'gh issue create --title Crash --body  --editor' "gh $NEWEST")"
  # Without a terminal gh cannot open an editor, whatever the setting: hub asks nothing.
  : >"$HUB_TEST_GH_LOG"
  run hub issue create -o -m Crash
  assert_success
  assert_equals "$(gh_calls)" 'gh issue create --title Crash --body '
}

@test "hub issue create returns the browser's or clipboard's failure, and prints the URL then" {
  stub_create
  HUB_TEST_BROWSER_STATUS=19 run hub issue create -o -m Crash
  assert_status 19
  assert_output_equals "$ISSUE"
  rm "$HUB_TEST_TMP/browser.log"
  # The other of the two is still done.
  HUB_TEST_CLIPBOARD_STATUS=17 run hub issue create -o -c -m Crash
  assert_status 17
  assert_output_equals "$ISSUE"
  assert_equals "$(opened)" "$ISSUE"
}

@test "hub issue create --help and -h print hub's manual, whatever else is on the line" {
  hub_repo
  stub_create
  # gh's help gives -m, -F and -t another meaning than they have through hub.
  run hub issue create --help
  assert_success
  assert_manual issue
  run hub issue create -m Crash -l bug -h
  assert_success
  assert_manual issue
  run hub issue -R cli/cli create -oh -M v1
  assert_success
  assert_manual issue
  # Without a value, -m is an error only when no help is asked for.
  run hub issue create -h -m
  assert_success
  assert_manual issue
  # A word that hub refuses does not keep the manual away either.
  run hub issue create --future -m Crash -h
  assert_success
  assert_manual issue
  assert_gh_not_called
  # As a value, -h is no call for help.
  run hub issue create -m -h
  assert_success
  assert_equals "$(gh_calls)" 'GH_REPO=github.com/mislav/hub gh issue create --title -h --body '
  # gh's other name for create is gh's, with gh's help.
  stub_gh 'issue new *' 'Create an issue on GitHub.'
  run hub issue new -h
  assert_success
  assert_output_equals 'Create an issue on GitHub.'
  assert_equals "$(gh_calls | tail -n 1)" 'GH_REPO=github.com/mislav/hub gh issue new -h'
}

@test "hub --noop issue create prints gh's line, and the open and the copy" {
  hub_repo
  run hub --noop issue create -m 'Crash on start' -m 'No output.' -l bug
  assert_success
  assert_output_equals "GH_REPO=github.com/mislav/hub gh issue create --title Crash\\ on\\ start\
 --body No\\ output. --label bug"
  run hub --noop issue -R cli/cli create -oc -m Crash
  assert_success
  assert_output_equals "gh issue -R cli/cli create --title Crash --body ''
copy URL
open URL"
  assert_gh_not_called
  assert_equals "$(opened)$(copied)" ''
}

@test "hub --noop issue create in a terminal prints the editor's line and the lookup" {
  hub_repo
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  run in_terminal "$HUB_BIN" --noop issue create -o </dev/null
  assert_success
  assert_output_contains 'GH_REPO=github.com/mislav/hub gh issue create --editor'
  assert_output_contains "GH_REPO=github.com/mislav/hub gh issue list --author @me --state all\
 --limit 1 --json url --jq .\\[0\\].url"
  assert_output_contains 'open URL'
  assert_equals "$(gh_calls)" 'gh config get prompt'
  assert_equals "$(opened)" ''
}

# update

@test "hub issue update sends one PATCH with the fields that were named, and prints nothing" {
  hub_repo
  stub_update
  run hub issue update 1337 -s closed
  assert_success
  assert_output_equals ''
  assert_equals "$(gh_calls)" "gh $PATCH/1337 --jq empty -f state=closed"
  : >"$HUB_TEST_GH_LOG"
  hub issue update 1337 -m 'Not workie, pls fix'
  hub issue update 1337 -l bug,important
  hub issue update 1337 -M 42
  hub issue update 1337 -a Cornwe19
  hub issue update 1337 -m 'Not workie, pls fix' -M 42 -l bug,important -a Cornwe19 -s open
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "gh $PATCH/1337 --jq empty -f title=Not workie, pls fix -f body=" \
    "gh $PATCH/1337 --jq empty -f labels[]=bug -f labels[]=important" \
    "gh $PATCH/1337 --jq empty -F milestone=42" \
    "gh $PATCH/1337 --jq empty -f assignees[]=Cornwe19" \
    "gh $PATCH/1337 --jq empty -f title=Not workie, pls fix -f body= -f assignees[]=Cornwe19\
 -F milestone=42 -f labels[]=bug -f labels[]=important -f state=open")"
}

@test "hub issue update reads short, long, attached and clustered option spellings alike" {
  hub_repo
  stub_update
  local expected="gh $PATCH/12 --jq empty -f title=Crash -f body=It crashes. -f assignees[]=alice"
  expected+=' -f assignees[]=bob -F milestone=3 -f labels[]=bug -f state=closed'
  hub issue update 12 -m Crash -m 'It crashes.' -a alice,bob -M 3 -l bug -s closed
  hub issue update --message Crash --message 'It crashes.' --assign alice,bob --milestone 3 \
    --labels bug --state closed 12
  hub issue update --message=Crash --message='It crashes.' --assign=alice,bob 12 \
    --milestone=3 --labels=bug --state=closed
  hub issue update -mCrash -m'It crashes.' -aalice,bob -M3 -lbug -sclosed -- 12
  assert_equals "$(gh_calls)" "$(printf '%s\n' "$expected" "$expected" "$expected" "$expected")"
}

@test "hub issue update sends the message as title and body, every word whole" {
  hub_repo
  record_gh
  stub_update
  run hub issue update 12 -m $'Fix [it] = now\n@me' -m $'12\n\n  null' -l 'good first issue,a=b' \
    -a '@me' -s '@closed'
  assert_success
  local expected='<api><--hostname><github.com><--method><PATCH><repos/mislav/hub/issues/12>'
  expected+=$'<--jq><empty><-f><title=Fix [it] = now @me><-f><body=12\n\n  null>'
  expected+='<-f><assignees[]=@me><-f><labels[]=good first issue><-f><labels[]=a=b>'
  assert_equals "$(recorded patch)" "$expected<-f><state=@closed>"
  printf 'My new title\n\nMy new body\n' >my-issue.md
  run hub issue update 12 -F my-issue.md
  assert_success
  local head=${expected%%<--jq><empty>*}'<--jq><empty>'
  assert_equals "$(recorded patch)" "$head<-f><title=My new title><-f><body=My new body>"
  run hub issue update 12 --file - <<<'Only a title'
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><title=Only a title><-f><body=>"
}

@test "hub issue update replaces the labels and the users, and clears them for an empty value" {
  hub_repo
  record_gh
  stub_update
  local head='<api><--hostname><github.com><--method><PATCH><repos/mislav/hub/issues/12>'
  head+='<--jq><empty>'
  run hub issue update 12 -l bug -l 'ui,docs' -a alice -a bob,carol
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><assignees[]=alice><-f><assignees[]=bob>\
<-f><assignees[]=carol><-f><labels[]=bug><-f><labels[]=ui><-f><labels[]=docs>"
  run hub issue update 12 --milestone= --assign= --labels=
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><assignees[]><-F><milestone=null><-f><labels[]>"
  run hub issue update 12 -a '' -l ''
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><assignees[]><-f><labels[]>"
  # Empty names in a list are dropped, and a list of nothing else is empty.
  run hub issue update 12 -l ',bug,,ui,' -a ,
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><assignees[]><-f><labels[]=bug><-f><labels[]=ui>"
  # A name next to an empty value still counts.
  run hub issue update 12 -l '' -l bug
  assert_success
  assert_equals "$(recorded patch)" "$head<-f><labels[]=bug>"
}

@test "hub issue update -M finds an open milestone by its name, whatever the case" {
  hub_repo
  stub_update
  stub_milestones
  run hub issue update 1337 -M 'hello world!'
  assert_success
  assert_output_equals ''
  assert_equals "$(gh_calls)" "gh $MILESTONES --jq .[] | \"\\(.number) \\(.title)\"
gh $PATCH/1337 --jq empty -F milestone=42"
  : >"$HUB_TEST_GH_LOG"
  run hub issue update 1337 --milestone=PreRelease -s closed
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" \
    "gh $PATCH/1337 --jq empty -F milestone=237 -f state=closed"
}

@test "hub issue update -M takes a number as it is, and no milestone for 0 or nothing" {
  hub_repo
  stub_update
  stub_milestones
  hub issue update 1337 -M 8
  hub issue update 1337 -M 007
  hub issue update 1337 -M 0
  hub issue update 1337 -M ''
  # A name that only starts with digits is looked up.
  hub issue update 1337 -M 2.0
  assert_equals "$(gh_calls | grep -v milestones)" "$(printf '%s\n' \
    "gh $PATCH/1337 --jq empty -F milestone=8" "gh $PATCH/1337 --jq empty -F milestone=007" \
    "gh $PATCH/1337 --jq empty -F milestone=null" "gh $PATCH/1337 --jq empty -F milestone=null" \
    "gh $PATCH/1337 --jq empty -F milestone=8")"
  assert_equals "$(gh_calls | grep -c milestones)" 1
}

@test "hub issue update -M stops when no open milestone has the name, and sends nothing" {
  hub_repo
  stub_update
  stub_milestones
  run hub issue update 1337 -M 'Hello' -s closed
  assert_status 1
  local expected='hub issue: no open milestone is named Hello in github.com/mislav/hub'
  assert_output_equals "$expected (name one that is open, or give the number)"
  run hub issue update 1337 -M 'hello world'
  assert_status 1
  assert_output_contains "no open milestone is named hello\\ world in github.com/mislav/hub"
  stub_gh 'api --hostname github.com --paginate repos/mislav/hub/milestones*' ''
  run hub issue update 1337 -M v1
  assert_status 1
  assert_output_contains 'hub issue: no open milestone is named v1 in github.com/mislav/hub'
  assert_equals "$(gh_calls | grep -c PATCH)" 0
}

@test "hub issue update -M stops with gh's status when the milestones cannot be listed" {
  hub_repo
  stub_update
  stub_gh 'api --hostname github.com --paginate repos/mislav/hub/milestones*' \
    '{"message":"Not Found","status":"404"}' 1
  PATH=$(failing_gh 'gh: Not Found (HTTP 404)'):$PATH run hub issue update 1337 -M v1
  assert_status 1
  assert_output_equals 'gh: Not Found (HTTP 404)'
  assert_equals "$(gh_calls | grep -c PATCH)" 0
}

@test "hub issue update works on the repository of -R, of GH_REPO, or on the project" {
  make_repo work origin=https://github.com/mislav/hub.git \
    upstream=https://github.com/github/hub.git
  stub_update
  local call='api --hostname github.com --method PATCH'
  hub issue update 12 -s closed
  hub issue -R cli/cli update 12 -s closed
  hub issue -Rcli/cli update 12 -s closed
  hub issue --repo=cli/cli update 12 -s closed
  hub issue update 12 -R cli/cli -s closed
  hub issue update -Rcli/cli 12 -s closed
  hub issue update 12 -s closed --repo https://github.com/cli/cli.git
  hub issue -R cli/cli update 12 -s closed -R rails/rails
  GH_REPO=cli/cli hub issue update 12 -s closed
  GH_REPO=cli/cli hub issue update 12 -s closed -R rails/rails
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "gh $call repos/github/hub/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "gh $call repos/rails/rails/issues/12 --jq empty -f state=closed" \
    "GH_REPO=cli/cli gh $call repos/cli/cli/issues/12 --jq empty -f state=closed" \
    "GH_REPO=cli/cli gh $call repos/rails/rails/issues/12 --jq empty -f state=closed")"
}

@test "hub issue update names the host of the repository to gh api" {
  two_hosts
  make_repo app origin=https://ghe.example.com/team/app.git
  stub_update
  stub_gh 'api --hostname ghe.example.com --paginate repos/team/app/milestones*' '5 Next'
  hub issue update 3 -M next
  cd "$HUB_TEST_TMP"
  hub issue -R ghe.example.com/team/app update 3 -s closed
  GH_HOST=ghe.example.com hub issue -R team/app update 3 -s closed
  local call='api --hostname ghe.example.com --method PATCH repos/team/app/issues/3 --jq empty'
  assert_equals "$(gh_calls | grep -v milestones)" "$(printf '%s\n' "gh $call -F milestone=5" \
    "gh $call -f state=closed" "gh $call -f state=closed")"
}

@test "hub issue update without a repository says how to name one" {
  run hub issue update 12 -s closed
  assert_status 1
  assert_output_equals 'hub issue: not in a git repository (set GH_REPO to name the project)'
  make_repo work origin=https://example.com/mislav/hub.git
  run hub issue update 12 -s closed
  assert_status 1
  assert_output_equals 'hub issue: no GitHub remote found (looked for upstream, github, origin)'
  local name
  for name in hub mislav/hub/issues/12 -x/y; do
    run hub issue update 12 -s closed -R "$name"
    assert_status 1
    assert_output_equals "hub issue: not a repository: $name (use -R [HOST/]OWNER/REPO)"
  done
  run hub issue -R '' update 12 -s closed
  assert_status 1
  assert_output_equals "hub issue: not a repository: '' (use -R [HOST/]OWNER/REPO)"
  run hub issue update 12 -s closed --repo='a b/c'
  assert_status 1
  assert_output_equals 'hub issue: not a repository: a\ b/c (use -R [HOST/]OWNER/REPO)'
  GH_REPO=nope run hub issue update 12 -s closed
  assert_status 1
  assert_output_equals \
    'hub issue: GH_REPO must be OWNER/REPO, HOST/OWNER/REPO or a repository URL'
  # A bad default host is the only message.
  GH_HOST='not a host' run hub issue update 12 -s closed -R cli/cli
  assert_status 1
  assert_output_equals 'hub issue: not a host name: not\ a\ host'
  assert_gh_not_called
}

@test "hub issue update refuses a line without an issue number or with nothing to change" {
  hub_repo
  run hub issue update
  assert_status 1
  assert_line_equals 0 'hub issue: the issue number is missing'
  assert_line_equals 1 "$USAGE"
  assert_equals "${#lines[@]}" 8
  run hub issue update -s closed
  assert_status 1
  assert_line_equals 0 'hub issue: the issue number is missing'
  local word
  for word in '#12' 0 012 12a -- https://github.com/mislav/hub/issues/12; do
    run hub issue update -s closed -- "$word"
    assert_status 1
    assert_line_equals 0 "hub issue: not an issue number: $word"
    assert_line_equals 1 "$USAGE"
  done
  run hub issue update '' -s closed
  assert_status 1
  assert_line_equals 0 "hub issue: not an issue number: ''"
  run hub issue update 12 13 -s closed
  assert_status 1
  assert_line_equals 0 'hub issue: unexpected argument: 13'
  assert_line_equals 1 "$USAGE"
  run hub issue update 12
  assert_status 1
  assert_line_equals 0 'hub issue: nothing to update (give -m, -F, -a, -M, -l or -s)'
  assert_line_equals 1 "$USAGE"
  run hub issue -R cli/cli update 12
  assert_status 1
  assert_line_equals 0 'hub issue: nothing to update (give -m, -F, -a, -M, -l or -s)'
  assert_gh_not_called
}

@test "hub issue update refuses unknown options, missing values and messages that contradict" {
  hub_repo
  local option
  for option in --frob -x -o -c --browse --title --add-label -t; do
    run hub issue update 12 -s closed "$option"
    assert_status 1
    assert_line_equals 0 "hub issue: unknown option: $option"
    assert_line_equals 1 "$USAGE"
  done
  # Attached, a value is a value.
  stub_update
  run hub issue update 12 -sx
  assert_success
  for option in -m --message -F --file -a --assign -M --milestone -l --labels -s --state -R; do
    run hub issue update 12 "$option"
    assert_status 1
    assert_line_equals 0 "hub issue: $option needs a value"
    assert_line_equals 1 "$USAGE"
  done
  run hub issue update 12 -m Crash -F message.md
  assert_status 1
  assert_line_equals 0 'hub issue: -m and -F cannot be combined'
  assert_line_equals 1 "$USAGE"
  run hub issue update 12 -F ''
  assert_status 1
  assert_line_equals 0 'hub issue: -F needs a file name'
  run hub issue update 12 -m '' -s closed
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  # An empty first -m is an empty title: the next one does not become the issue's title.
  run hub issue update 12 -m ' ' -m 'Steps to reproduce' -m 'It crashes.'
  assert_status 1
  assert_output_equals 'hub issue: the title is empty (give it with -m or -F)'
  run hub issue update 12 -F missing.md -s closed
  assert_status 1
  assert_line_equals 1 'hub issue: cannot read the message from missing.md'
  assert_equals "$(gh_calls)" "gh $PATCH/12 --jq empty -f state=x"
}

@test "hub issue update -e is not supported, and names gh's command for it" {
  hub_repo
  run hub issue update 12 -e
  assert_status 1
  assert_output_equals \
    'hub issue: -e is not supported with update (gh issue edit 12 asks what to change)'
  run hub issue update --edit -m 'New title' 1337
  assert_status 1
  assert_output_equals \
    'hub issue: --edit is not supported with update (gh issue edit 1337 asks what to change)'
  assert_gh_not_called
}

@test "hub issue update exits with gh's status and relays its message" {
  hub_repo
  stub_gh 'api --hostname * --method PATCH *' '' 1
  PATH=$(failing_gh 'gh: Validation Failed (HTTP 422)'):$PATH run hub issue update 12 -s later
  assert_status 1
  assert_output_equals 'gh: Validation Failed (HTTP 422)'
  assert_equals "$(gh_calls)" "gh $PATCH/12 --jq empty -f state=later"
  # Any status of gh's is hub's.
  stub_gh 'api --hostname * --method PATCH *' '' 4
  run hub issue update 12 -s later
  assert_status 4
  # GitHub's answer names the field it refuses: gh prints it unfiltered, and hub passes it on
  # as a line of its own, on standard error.
  local answer='{"message":"Validation Failed","errors":[{"field":"state","code":"invalid"}]}'
  stub_gh 'api --hostname * --method PATCH *' "$answer" 1
  PATH=$(failing_gh 'gh: Validation Failed (HTTP 422)'):$PATH run --separate-stderr \
    hub issue update 12 -s later
  assert_status 1
  assert_output_equals ''
  assert_equals "$stderr" "gh: Validation Failed (HTTP 422)
$answer"
}

@test "hub --noop issue update prints the gh api line, after the lookup it needs" {
  hub_repo
  stub_milestones
  run hub --noop issue update 12 -m 'two words' -l 'good first issue' -a ''
  assert_success
  assert_output_equals "gh $PATCH/12 --jq empty -f title=two\\ words -f body= -f assignees\\[\\]\
 -f labels\\[\\]=good\\ first\\ issue"
  assert_gh_not_called
  run hub --noop issue update 12 -M prerelease
  assert_success
  assert_output_equals "gh $PATCH/12 --jq empty -F milestone=237"
  assert_equals "$(gh_calls)" "gh $MILESTONES --jq .[] | \"\\(.number) \\(.title)\""
}

@test "hub issue update --help and -h print hub's manual" {
  run hub issue update --help
  assert_success
  assert_manual issue
  run hub issue -R cli/cli update 12 -s closed -h
  assert_success
  assert_manual issue
  # As a value, -h is no call for help.
  hub_repo
  stub_update
  run hub issue update 12 -s -h
  assert_success
  assert_equals "$(gh_calls)" "gh $PATCH/12 --jq empty -f state=-h"
}
