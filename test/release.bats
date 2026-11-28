#!/usr/bin/env bats
# hub release: gh release with show as view and list for no subcommand; create and edit with
# the original hub's options.
# Not testable here: gh's prompts themselves, and what GitHub does with a release (the stub
# stands in for gh; the refusals without a terminal are tested).

load test_helper

URL=https://github.com/mislav/hub/releases/tag/v1.0.0
DRAFT=https://github.com/mislav/hub/releases/tag/untagged-1
MINE='GH_REPO=github.com/mislav/hub gh release'
USAGE='usage: hub release [-R [HOST/]OWNER/REPO] [SUBCOMMAND] [GH-RELEASE-ARGS...]'
NO_PROMPT="hub release: the title and notes come from gh's prompt, which needs a terminal"
NO_PROMPT+=' (give the message with -m or -F)'

# project : a clone of mislav/hub with the files app.tgz and "my app.tgz"; cd into it.
project() {
  make_repo work origin=https://github.com/mislav/hub.git && : >app.tgz && : >'my app.tgz'
}

stub_create() { stub_gh 'release create *' "$URL"; }

# record_gh : keep the arguments of the last gh release create or edit call, NUL-separated.
record_gh() {
  mkdir -p "$HUB_TEST_TMP/rec"
  cat >"$HUB_TEST_TMP/rec/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  'release create' | 'release edit') printf '%s\0' "$@" >"$HUB_TEST_TMP/gh-release.args" ;;
esac
exec "$HUB_TEST_ROOT/test/stubs/gh" "$@"
EOF
  chmod +x "$HUB_TEST_TMP/rec/gh"
  PATH=$HUB_TEST_TMP/rec:$PATH
}

# gh_arg FLAG : the value after FLAG in the recorded call; fails when the call has no FLAG.
gh_arg() {
  local -a args
  local i
  mapfile -d '' args <"$HUB_TEST_TMP/gh-release.args"
  for ((i = 0; i < ${#args[@]} - 1; i++)); do
    if [[ ${args[i]} == "$1" ]]; then
      printf '%s' "${args[i + 1]}"
      return 0
    fi
  done
  return 1
}

# forget_shown : nothing was opened or copied yet.
forget_shown() { rm -f "$HUB_TEST_TMP/browser.log" "$HUB_TEST_TMP/clipboard"; }

@test "hub release without arguments runs gh release list for the project" {
  make_repo work origin=https://github.com/mislav/hub.git
  stub_gh 'release list' 'v2.14.2  Latest  v2.14.2  2021-03-05'
  run hub release
  assert_success
  assert_output_equals 'v2.14.2  Latest  v2.14.2  2021-03-05'
  assert_equals "$(gh_calls)" 'GH_REPO=github.com/mislav/hub gh release list'
}

@test "hub release with an option first inserts list before it" {
  stub_gh 'release list *' ''
  run hub release -L 5 --exclude-drafts
  assert_success
  assert_equals "$(gh_calls)" 'gh release list -L 5 --exclude-drafts'
}

@test "hub release reads a word after an option as that option's, not as the subcommand" {
  stub_gh 'release list *' ''
  run hub release -O show
  assert_success
  assert_equals "$(gh_calls)" 'gh release list -O show'
}

@test "hub release -- inserts list before the --" {
  stub_gh 'release list *' ''
  run hub release -- v1.0.0
  assert_success
  assert_equals "$(gh_calls)" 'gh release list -- v1.0.0'
}

@test "hub release show runs gh release view with the rest in place" {
  stub_gh 'release view *' 'v2.0.0'
  run hub release show v2.0.0 --json assets
  assert_success
  assert_output_equals 'v2.0.0'
  assert_equals "$(gh_calls)" 'gh release view v2.0.0 --json assets'
}

@test "hub release keeps -R and --repo in front of the subcommand" {
  stub_gh 'release *' ''
  hub release -R cli/cli show v1
  hub release -Rcli/cli show v2
  hub release --repo cli/cli show v3
  hub release --repo=cli/cli -L 5
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh release -R cli/cli view v1' \
    'gh release -Rcli/cli view v2' 'gh release --repo cli/cli view v3' \
    'gh release --repo=cli/cli list -L 5')"
}

@test "hub release -R or --repo without a value leaves the arguments to gh" {
  stub_gh 'release -R' 'flag needs an argument: -R' 1
  run hub release -R
  assert_status 1
  assert_equals "$(gh_calls)" 'gh release -R'
  stub_gh 'release --repo' 'flag needs an argument: --repo' 1
  run hub release --repo
  assert_status 1
  assert_output_equals 'flag needs an argument: --repo'
  assert_gh_called 'release --repo'
}

@test "hub release with only an attached repository value inserts list after it" {
  stub_gh 'release *' ''
  hub release --repo=cli/cli
  hub release -Rcli/cli
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh release --repo=cli/cli list' \
    'gh release -Rcli/cli list')"
}

@test "hub release show alone runs gh release view" {
  stub_gh 'release view' 'v2.0.0'
  run hub release show
  assert_success
  assert_output_equals 'v2.0.0'
  assert_equals "$(gh_calls)" 'gh release view'
}

@test "hub release hands the other subcommands to gh unchanged, gh's new with its -t too" {
  stub_gh 'release *' ''
  hub release upload v1.0.0 dist/app.tgz --clobber
  hub release download v1.0.0 -i '*.tgz'
  hub release delete v1.0.0 -y
  hub release new v1.0.0 -t 'Version 1' -F notes.md -a -m
  hub release delete-asset v1.0.0 app.tgz -y
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    'gh release upload v1.0.0 dist/app.tgz --clobber' \
    'gh release download v1.0.0 -i *.tgz' \
    'gh release delete v1.0.0 -y' \
    'gh release new v1.0.0 -t Version 1 -F notes.md -a -m' \
    'gh release delete-asset v1.0.0 app.tgz -y')"
}

@test "hub release names the project to gh, and leaves -R and the user's GH_REPO alone" {
  make_repo work origin=https://github.com/mislav/hub.git \
    upstream=https://github.com/github/hub.git
  stub_gh 'release *' ''
  run hub release show v2.0.0
  assert_success
  run hub release -R cli/cli show v2.0.0
  assert_success
  GH_REPO=cli/cli run hub release show v2.0.0
  assert_success
  assert_equals "$(gh_calls)" 'GH_REPO=github.com/github/hub gh release view v2.0.0
gh release -R cli/cli view v2.0.0
GH_REPO=cli/cli gh release view v2.0.0'
}

@test "hub release runs outside a repository" {
  stub_gh 'release *' ''
  run hub release -R cli/cli
  assert_success
  assert_equals "$(gh_calls)" 'gh release -R cli/cli list'
}

@test "hub release exits with gh's status and relays its messages" {
  stub_gh 'release view v9.9.9' '' 4
  PATH=$(failing_gh 'release not found'):$PATH run --separate-stderr hub release show v9.9.9
  assert_status 4
  assert_equals "$stderr" 'release not found'
  assert_equals "$(gh_calls)" 'gh release view v9.9.9'
}

@test "hub --noop release prints the gh command instead of running it" {
  run hub --noop release show 'v1 beta'
  assert_success
  assert_output_equals 'gh release view v1\ beta'
  assert_gh_not_called
}

@test "hub release --help and -h before the subcommand print hub's manual" {
  run hub release --help
  assert_success
  assert_manual release
  run hub release -h
  assert_success
  assert_manual release
  run hub release -R cli/cli --help
  assert_success
  assert_manual release
  assert_gh_not_called
}

@test "hub release -R or --repo with -h or --help as the value prints hub's manual" {
  run hub release -R --help
  assert_success
  assert_manual release
  run hub release --repo -h
  assert_success
  assert_manual release
  assert_gh_not_called
}

@test "hub release --help and -h after create and edit print hub's manual" {
  # gh's help gives -t and -F another meaning than they have through hub.
  run hub release create --help
  assert_success
  assert_manual release
  run hub release create -h
  assert_success
  assert_manual release
  # Nothing on the line is read or checked first: no tag, a file that is missing.
  run hub release create -dt main -a missing.tgz --help
  assert_success
  assert_manual release
  run hub release -R cli/cli edit -m 'Version 1' v1.0.0 -ph
  assert_success
  assert_manual release
  # A word that hub refuses does not keep the manual away either.
  run hub release edit -o --help v1.0.0
  assert_success
  assert_manual release
  run hub release create -t 'Version 1' --help
  assert_success
  assert_manual release
  run hub release create --future -m 'Version 1' v1.0.0 -h
  assert_success
  assert_manual release
  assert_gh_not_called
  # The other subcommands are gh's, the line as typed, and so is gh's other name for create.
  stub_gh 'release *' 'the help of gh'
  run hub release show v1.0.0 --json url -h
  assert_success
  assert_output_equals 'the help of gh'
  run hub release new -t Title -h
  assert_success
  assert_equals "$(gh_calls)" "$(printf '%s\n' 'gh release view v1.0.0 --json url -h' \
    'gh release new -t Title -h')"
}

@test "hub help release prints the same manual, with the options of create and edit" {
  run hub help release
  assert_success
  assert_manual release
  assert_equals "$output" "$(hub release --help)"
  assert_output_contains '    -a, --attach FILE'
  assert_output_contains '    -t, --commitish TARGET'
  assert_output_contains 'gh release download TAG -p GLOB'
  # The rows of what no longer differs from the original hub are gone.
  assert_output_lacks 'release create|edit'
  assert_output_lacks 'release create -o'
  assert_output_lacks 'release create -c'
}

@test "hub release without gh says gh is needed" {
  PATH=$(no_gh_path) run hub release
  assert_status 1
  assert_output_equals 'hub release: this command needs the GitHub CLI, gh (https://cli.github.com)'
  project
  PATH=$(no_gh_path) run hub release create -m 'Version 1' v1.0.0
  assert_status 1
  assert_output_equals 'hub release: this command needs the GitHub CLI, gh (https://cli.github.com)'
  PATH=$(no_gh_path) run hub release edit -a app.tgz v1.0.0
  assert_status 1
  assert_output_equals 'hub release: this command needs the GitHub CLI, gh (https://cli.github.com)'
}

@test "hub release create turns the original hub's options into gh's" {
  project
  stub_create
  local want="$MINE create --title Version 1 --notes  --draft --prerelease --target main v1.0.0"
  run hub release create -d -p -t main -m 'Version 1' v1.0.0
  assert_success
  assert_output_equals "$URL"
  assert_equals "$(gh_calls)" "$want"
  hub release create --draft --prerelease --commitish main --message 'Version 1' v1.0.0
  hub release create --draft --prerelease --commitish=main --message='Version 1' v1.0.0
  hub release create -dptmain -m'Version 1' v1.0.0
  assert_equals "$(gh_calls)" "$(printf '%s\n' "$want" "$want" "$want" "$want")"
}

@test "hub release create gives gh the words in the order they were typed, the message first" {
  project
  stub_create
  # An option becomes gh's where it stood. The title and notes of -m come first.
  hub release create v1.0.0 -pd --commitish main -m 'Version 1' --latest
  hub release create -m 'Version 1' -m 'The notes.' -d v1.0.0 -t main
  hub release create --draft=false --prerelease=true -m 'Version 1' v1.0.0
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "$MINE create --title Version 1 --notes  v1.0.0 --prerelease --draft --target main --latest" \
    "$MINE create --title Version 1 --notes The notes. --draft v1.0.0 --target main" \
    "$MINE create --title Version 1 --notes  --draft=false --prerelease=true v1.0.0")"
}

@test "hub release create and edit refuse a title or notes that are given twice" {
  project
  stub_gh 'release *' "$URL"
  printf 'Version 1\n\nThe notes.\n' >message.md
  local file="here -F reads the title and the notes, and gh's -F FILE is --notes-file FILE"
  run hub release create -n 'Notes for gh' v1.0.0 -m 'Version 1' --title 'Title for gh'
  assert_status 1
  assert_output_equals 'hub release: -m and --title both give the title (leave one of them out)'
  run hub release create v1.0.0 -m 'Version 1' -m 'The notes.' --notes-file=message.md
  assert_status 1
  assert_output_equals \
    'hub release: -m and --notes-file both give the notes (leave one of them out)'
  # gh's -F is the file with the notes: as hub's message its first paragraph is the title.
  run hub release create v1.0.0 --title 'Version 1' -F message.md
  assert_status 1
  assert_output_equals "hub release: -F and --title both give the title ($file)"
  run hub release edit v1.0.0 -F message.md -n 'Other notes'
  assert_status 1
  assert_output_equals "hub release: -F and -n both give the notes ($file)"
  assert_gh_not_called
  # A title from -m next to gh's own notes loses nothing: hub adds no empty notes to them.
  hub release create -m 'Version 1' v1.0.0 --notes-file message.md
  hub release create -m 'Version 1' v1.0.0 --generate-notes
  hub release create -m 'Version 1' -m 'First of all.' v1.0.0 --generate-notes
  hub release edit -m '' -m 'The notes.' --title 'Version 1' v1.0.0
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "$MINE create --title Version 1 v1.0.0 --notes-file message.md" \
    "$MINE create --title Version 1 v1.0.0 --generate-notes" \
    "$MINE create --title Version 1 --notes First of all. v1.0.0 --generate-notes" \
    "$MINE edit --notes The notes. --title Version 1 v1.0.0")"
}

@test "hub release create and edit refuse a -t that can be no branch and no commit" {
  project
  stub_gh 'release *' "$URL"
  # gh's -t is the title. Through hub it is the target, as in the original hub.
  run hub release create v1.0.0 -t 'Version 1' -n 'The notes.'
  assert_status 1
  assert_output_equals "hub release: not a branch or a commit: Version\\ 1 (here -t is the\
 target, and the title is -m or --title)"
  run hub release edit --commitish 'a..b' v1.0.0
  assert_status 1
  assert_output_contains 'not a branch or a commit: a..b (here --commitish is the target'
  assert_gh_not_called
  local sha=1a2b3c4d5e6f7a8b9c0d1a2b3c4d5e6f7a8b9c0d
  hub release create v1.0.0 -t "$sha" -m 'Version 1'
  hub release create v1.0.0 -t release/1.x -m 'Version 1'
  # An empty target is no target, as in the original hub: gh leaves it out.
  hub release create v1.0.0 -t '' -m 'Version 1'
  hub release edit --commitish= -d v1.0.0
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "$MINE create --title Version 1 --notes  v1.0.0 --target $sha" \
    "$MINE create --title Version 1 --notes  v1.0.0 --target release/1.x" \
    "$MINE create --title Version 1 --notes  v1.0.0 --target " \
    "$MINE edit --target  --draft v1.0.0")"
}

@test "hub release stops when the tag or its own option may be the value of an unknown option" {
  project
  stub_gh 'release *' "$URL"
  local doubt='which hub does not know'
  run hub release edit --future-option stable v1.0.0 -a app.tgz
  assert_status 1
  assert_output_equals "hub release: cannot tell whether stable is the tag or the value of\
 --future-option, $doubt (put the tag first)"
  run hub release create --future-option stable --generate-notes -o v1.0.0
  assert_status 1
  assert_output_contains 'cannot tell whether stable is the tag or the value of --future-option'
  run hub release create v1.0.0 --future-option -m 'Version 1'
  assert_status 1
  assert_output_equals "hub release: cannot tell whether -m is an option or the value of\
 --future-option, $doubt (write --future-option=VALUE, or put -m before it)"
  assert_gh_not_called
  # Where hub runs no command of its own for the tag, the line is gh's to read.
  run hub release create --future-option stable --generate-notes v1.0.0
  assert_success
  run hub release create --future-option stable -m 'Version 1' v1.0.0 -a app.tgz
  assert_success
  run hub release edit v1.0.0 --future-option=stable -a app.tgz
  assert_success
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "$MINE create --future-option stable --generate-notes v1.0.0" \
    "$MINE create --title Version 1 --notes  --future-option stable v1.0.0 app.tgz" \
    "$MINE edit --help v1.0.0 --future-option=stable" \
    "$MINE upload v1.0.0 app.tgz --clobber" "$MINE edit v1.0.0 --future-option=stable")"
}

@test "hub release create -t is the target again, and gh's --title still passes" {
  project
  stub_create
  hub release create -t release-1 -m 'Version 1' v1.0.0
  hub release create -t release-1 --title 'Version 1' --notes '' v1.0.0
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    "$MINE create --title Version 1 --notes  --target release-1 v1.0.0" \
    "$MINE create --target release-1 --title Version 1 --notes  v1.0.0")"
}

@test "hub release create takes the title from the first paragraph and the notes from the rest" {
  project
  record_gh
  stub_create
  run hub release create -m $'Version\n1.0' -m $'\n    code one\n    code two\n' -m 'Done.' v1.0.0
  assert_success
  assert_equals "$(gh_arg --title)" 'Version 1.0'
  assert_equals "$(gh_arg --notes)" $'    code one\n    code two\n\n\nDone.'
  printf '\n\nVersion\r\n1.0\r\n\r\n\r\n  indented\r\nsecond\r\n\n\n' >message.txt
  mkdir sub
  cd sub
  run hub release create -F ../message.txt v1.0.0
  assert_success
  assert_equals "$(gh_arg --title)" 'Version 1.0'
  assert_equals "$(gh_arg --notes)" $'  indented\nsecond'
  run hub release create --file=../message.txt v1.0.0
  assert_success
  assert_equals "$(gh_arg --notes)" $'  indented\nsecond'
  # A title alone: gh gets empty notes, so that it does not ask for them.
  run hub release create -m 'Version 1.0' v1.0.0
  assert_success
  local -a args
  mapfile -d '' args <"$HUB_TEST_TMP/gh-release.args"
  assert_equals "${#args[@]}" 7
  assert_equals "${args[4]}|${args[5]}|${args[6]}" '--notes||v1.0.0'
}

@test "hub release create -F - reads the message from standard input" {
  project
  record_gh
  stub_create
  run hub release create -F - v1.0.0 <<<$'Version 1\n\nThe notes.\n\nMore.'
  assert_success
  assert_equals "$(gh_arg --title)" 'Version 1'
  assert_equals "$(gh_arg --notes)" $'The notes.\n\nMore.'
  run hub release create -dF- v1.0.0 <<<'Version 2'
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" "$MINE create --title Version 2 --notes  --draft v1.0.0"
}

@test "hub release create refuses a message without a title, and a file it cannot read" {
  project
  : >empty.txt
  mkdir dir
  run hub release create -m '' v1.0.0
  assert_status 1
  assert_output_equals 'hub release: the title is empty (give it with -m or -F)'
  # An empty first -m is an empty title, as in the original hub: the next one is not the title.
  run hub release create -m ' ' -m 'The notes.' v1.0.0
  assert_status 1
  assert_output_equals 'hub release: the title is empty (give it with -m or -F)'
  run hub release create -F empty.txt v1.0.0
  assert_status 1
  assert_output_equals 'hub release: the title is empty (give it with -m or -F)'
  run hub release create -F missing.txt v1.0.0
  assert_status 1
  assert_line_equals 1 'hub release: cannot read the message from missing.txt'
  run hub release create -F dir v1.0.0
  assert_status 1
  assert_output_contains 'hub release: cannot read the message from dir'
  assert_gh_not_called
}

@test "hub release create and edit refuse -m with -F, and an option without its value" {
  project
  printf 'Version 1\n' >message.txt
  local option sub
  for sub in create edit; do
    run hub release "$sub" -m 'Version 1' -F message.txt v1.0.0
    assert_status 1
    assert_line_equals 0 'hub release: -m and -F cannot be combined'
    assert_line_equals 1 "$USAGE"
    run hub release "$sub" --file message.txt v1.0.0 --message='Version 1'
    assert_status 1
    assert_line_equals 0 'hub release: -m and -F cannot be combined'
    run hub release "$sub" -F '' v1.0.0
    assert_status 1
    assert_line_equals 0 'hub release: -F needs a file name'
    assert_line_equals 1 "$USAGE"
    for option in -a --attach -m --message -F --file -t --commitish -R --repo -n --notes \
      --notes-file --notes-start-tag --title --target --tag --discussion-category; do
      run hub release "$sub" v1.0.0 -d "$option"
      assert_status 1
      assert_line_equals 0 "hub release: $option needs a value"
      assert_line_equals 1 "$USAGE"
    done
  done
  assert_gh_not_called
}

@test "hub release create and edit without a tag print the usage" {
  project
  run hub release create -m 'Version 1' -a app.tgz
  assert_status 1
  assert_line_equals 0 'hub release: the tag is missing'
  assert_line_equals 1 "$USAGE"
  local rest='                   [(-m MESSAGE)... | -F FILE] [-t TARGET] TAG [GH-OPTIONS...]'
  assert_line_equals 2 '       hub release [-R [HOST/]OWNER/REPO] create [-dpoc] [-a FILE]...'
  assert_line_equals 3 "$rest"
  assert_line_equals 4 '       hub release [-R [HOST/]OWNER/REPO] edit [-dp] [-a FILE]...'
  assert_line_equals 5 "$rest"
  assert_equals "${#lines[@]}" 6
  run hub release edit --draft=false
  assert_status 1
  assert_line_equals 0 'hub release: the tag is missing'
  assert_line_equals 1 "$USAGE"
  # An empty word is no tag, and the value of gh's own option is not one either.
  run hub release create -m 'Version 1' ''
  assert_status 1
  assert_line_equals 0 'hub release: the tag is missing'
  run hub release create -m 'Version 1' --discussion-category General --notes-start-tag v0.9
  assert_status 1
  assert_line_equals 0 'hub release: the tag is missing'
  run hub release -R cli/cli edit -m 'Version 1' --tag v1.0.1 -n Notes
  assert_status 1
  assert_line_equals 0 'hub release: the tag is missing'
  assert_gh_not_called
}

@test "hub release create -a puts the files after the tag, a label and a space kept whole" {
  project
  mkdir dist sub
  : >dist/app.zip
  : >'#1.txt'
  stub_create
  PATH=$(recording_gh):$PATH run hub release create -a app.tgz -m 'Version 1' \
    --attach 'my app.tgz#Linux build' v1.0.0 --attach=dist/app.zip -a'#1.txt' -d
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/args")" "$(printf '%s\n' release create --title 'Version 1' \
    --notes '' v1.0.0 app.tgz 'my app.tgz#Linux build' dist/app.zip '#1.txt' --draft)"
  # gh runs where hub was called: a relative path stays as it is.
  cd sub
  run hub release create -a '../app.tgz#The app' -m 'Version 1' v1.0.0
  assert_success
  assert_equals "$(gh_calls | tail -n 1)" \
    "$MINE create --title Version 1 --notes  v1.0.0 ../app.tgz#The app"
}

@test "hub release create and edit keep gh from reading a file's name as a pattern" {
  project
  : >'app[1].tgz'
  : >'what?.txt'
  : >'a*.zip'
  : >'back\slash'
  stub_gh 'release *' ''
  # Newer gh expands a word without a #. With an empty label the word is the file's name.
  run hub release create -m 'Version 1' -a 'app[1].tgz' -a 'what?.txt' -a 'a*.zip' v1.0.0 \
    -a 'back\slash' -a 'app[1].tgz#The app' -a app.tgz
  assert_success
  local files='app[1].tgz# what?.txt# a*.zip# back\slash# app[1].tgz#The app app.tgz'
  assert_equals "$(gh_calls)" "$MINE create --title Version 1 --notes  v1.0.0 $files"
  : >"$HUB_TEST_GH_LOG"
  run hub release edit -a 'app[1].tgz' v1.0.0
  assert_success
  assert_equals "$(gh_calls)" "$MINE upload v1.0.0 app[1].tgz# --clobber"
  # gh's own words after the tag stay gh's: a pattern there is one.
  run hub --noop release create -m 'Version 1' v1.0.0 'app[1].tgz'
  assert_output_equals "$MINE create --title Version\\ 1 --notes '' v1.0.0 app\\[1\\].tgz"
}

@test "hub release create stops at a file it cannot read, before gh creates anything" {
  project
  mkdir dist
  stub_create
  run hub release create -m 'Version 1' -a app.tgz -a missing.tgz v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: missing.tgz'
  run hub release create -m 'Version 1' --attach 'missing.tgz#Linux build' -a app.tgz v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: missing.tgz'
  run hub release create -m 'Version 1' -a dist v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: dist'
  run hub release create -m 'Version 1' -a 'my app' -o v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: my\ app'
  run hub release create -m 'Version 1' -a '' v1.0.0
  assert_status 1
  assert_output_equals "hub release: cannot read the file to attach: ''"
  # Under --noop too, and before the message is read.
  run hub --noop release create -F - -a missing.tgz v1.0.0 <<<'Version 1'
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: missing.tgz'
  assert_gh_not_called
  assert_equals "$(opened)" ''
}

@test "hub release create puts its files after gh's own files, the last argument" {
  project
  stub_create
  run hub release create -a app.tgz v1.0.0 'dist/*.zip' -m 'Version 1' 'notes.txt#Notes' -d
  assert_success
  local expected="$MINE create --title Version 1 --notes  v1.0.0 dist/*.zip notes.txt#Notes"
  assert_equals "$(gh_calls)" "$expected app.tgz --draft"
}

@test "hub release create and edit keep a word that starts with a dash from being an option" {
  project
  : >./-app.tgz
  # A file gets ./ in front, and after a -- every word is an argument, the tag too.
  run hub --noop release create -m 'Version 1' -a -app.tgz v1.0.0 -d
  assert_success
  assert_output_equals "$MINE create --title Version\\ 1 --notes '' v1.0.0 ./-app.tgz --draft"
  run hub --noop release create -m 'Version 1' --latest -a app.tgz -- -v1 -more.tgz
  assert_output_equals \
    "$MINE create --title Version\\ 1 --notes '' --latest -- -v1 -more.tgz app.tgz"
  run hub --noop release edit -- v1.0.0 -d
  assert_output_equals "$MINE edit -- v1.0.0 -d"
  # In the lines that hub writes itself, such a tag stands after a --.
  run hub --noop release edit -d -a -app.tgz -- -v1
  assert_output_equals "$MINE upload --clobber -- -v1 ./-app.tgz
$MINE edit --draft -- -v1"
  # A lone dash is a word like any other, and the tag when it comes first.
  run hub --noop release edit -d -a app.tgz -
  assert_output_equals "$MINE upload - app.tgz --clobber
$MINE edit --draft -"
  # Where gh asks its questions, hub asks it for the URL afterwards, by the tag.
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  run in_terminal "$HUB_BIN" --noop release create -o -- -v1 </dev/null
  assert_success
  assert_output_contains "$MINE create -- -v1"
  assert_output_contains "$MINE view --json url --jq .url -- -v1"
}

@test "hub release create -e is refused with a message, and changes nothing without one" {
  project
  stub_create
  local expected='hub release: -e is not supported with -m or -F'
  expected+=' (drop -e to send the message as it is)'
  run hub release create -e -m 'Version 1' v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub release create --edit -F - v1.0.0 <<<'Version 1'
  assert_status 1
  assert_output_equals "$expected"
  # Without a message gh asks, and where it cannot, hub stops as without -e.
  run hub release create -e v1.0.0
  assert_status 1
  assert_output_equals "$NO_PROMPT"
  assert_gh_not_called
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  run in_terminal "$HUB_BIN" release create -de v1.0.0 </dev/null
  assert_success
  assert_equals "$(gh_calls)" $'gh config get prompt\n'"$MINE create --draft v1.0.0"
}

@test "hub release create without a message stops where gh cannot ask for one" {
  project
  stub_create
  run hub release create v1.0.0 </dev/null
  assert_status 1
  assert_output_equals "$NO_PROMPT"
  # None of these gives a title or notes.
  run hub release create -dp -t main -a app.tgz -o v1.0.0 --latest --verify-tag --target main
  assert_status 1
  assert_output_equals "$NO_PROMPT"
  run hub release create v1.0.0 --generate-notes=false --notes-from-tag=0
  assert_status 1
  assert_output_equals "$NO_PROMPT"
  run hub --noop release create v1.0.0
  assert_status 1
  assert_output_equals "$NO_PROMPT"
  # In a terminal the reason is the variable the tests set.
  run in_terminal "$HUB_BIN" release create v1.0.0 </dev/null
  assert_status 1
  assert_output_contains "gh's prompt, which is off while GH_PROMPT_DISABLED is set (give the"
  unset GH_PROMPT_DISABLED
  run in_terminal bash -o pipefail -c '"$HUB_BIN" release create v1.0.0 | cat' </dev/null
  assert_status 1
  assert_output_contains "$NO_PROMPT"
  run in_terminal bash -c '"$HUB_BIN" release create v1.0.0 </dev/null' </dev/null
  assert_status 1
  assert_output_contains "$NO_PROMPT"
  assert_gh_not_called
  assert_equals "$(opened)" ''
}

@test "hub release create stops when gh's configuration disables prompts" {
  project
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' disabled
  stub_create
  local expected="hub release: the title and notes come from gh's prompt, which is off while"
  expected+=" gh's prompt setting is disabled (give the message with -m or -F)"
  run in_terminal "$HUB_BIN" release create v1.0.0 </dev/null
  assert_status 1
  assert_output_contains "$expected"
  assert_equals "$(gh_calls)" 'gh config get prompt'
}

@test "hub release create without a message in a terminal leaves the questions to gh" {
  project
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  stub_create
  run in_terminal "$HUB_BIN" release create -p -a app.tgz v1.0.0 </dev/null
  assert_success
  assert_output_contains "$URL"
  assert_equals "$(gh_calls)" $'gh config get prompt\n'"$MINE create --prerelease v1.0.0 app.tgz"
}

@test "hub release create asks gh's prompt setting only when gh would prompt" {
  project
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' disabled
  stub_create
  run in_terminal "$HUB_BIN" release create -m 'Version 1' v1.0.0 </dev/null
  assert_success
  run in_terminal "$HUB_BIN" release create --generate-notes v1.0.0 </dev/null
  assert_success
  assert_equals "$(gh_calls | grep -c 'config get prompt')" 0
}

@test "hub release create leaves the title and notes to gh's own options for them" {
  project
  : >notes.md
  stub_create
  local words
  local -a line
  for words in '--title T' '--title=T' '--notes N' '--notes=N' '-n N' '--notes-file notes.md' \
    '--notes-file=notes.md' '--generate-notes' '--generate-notes=true' '--notes-from-tag'; do
    read -r -a line <<<"$words"
    : >"$HUB_TEST_GH_LOG"
    run hub release create v1.0.0 "${line[@]}" </dev/null
    assert_success
    # A value that was attached with = goes to gh as a word of its own.
    [[ $words == --generate-notes=* ]] || words=${words/=/ }
    assert_equals "$(gh_calls)" "$MINE create v1.0.0 $words"
  done
}

@test "hub release create and edit read the value of gh's own option as a value, whatever it is" {
  project
  stub_gh 'release *' "$URL"
  # A value that looks like a cluster of hub's options is not taken apart.
  run hub release edit v1.0.0 --title -dp
  assert_success
  run hub release create v1.0.0 --title 'Version 1' --notes -oc
  assert_success
  assert_output_equals "$URL"
  run hub release create v1.0.0 --title T --notes '-part of the 1.x line'
  assert_success
  run hub release edit v1.0.0 --tag -a --discussion-category -m
  assert_success
  run hub release create v1.0.0 -n-dp --notes-start-tag -t
  assert_success
  assert_equals "$(gh_calls)" "$(printf '%s\n' "$MINE edit v1.0.0 --title -dp" \
    "$MINE create v1.0.0 --title Version 1 --notes -oc" \
    "$MINE create v1.0.0 --title T --notes -part of the 1.x line" \
    "$MINE edit v1.0.0 --tag -a --discussion-category -m" \
    "$MINE create v1.0.0 -n -dp --notes-start-tag -t")"
  assert_equals "$(opened)$(copied)" ''
}

@test "hub release create passes gh's own options on, and reads none of their values as the tag" {
  project
  stub_create
  run hub release create --discussion-category General --notes-start-tag v0.9 -n Notes v1.0.0 \
    --generate-notes --latest=false --verify-tag --fail-on-no-commits \
    --target main --title 'Other title'
  assert_success
  local expected="$MINE create --discussion-category General"
  expected+=' --notes-start-tag v0.9 -n Notes v1.0.0 --generate-notes --latest=false --verify-tag'
  expected+=' --fail-on-no-commits --target main --title Other title'
  assert_equals "$(gh_calls)" "$expected"
  # An option that hub does not know keeps the word after it next to it.
  run hub --noop release create -m 'Version 1' -a app.tgz v1.0.0 --new-option value -x
  assert_output_equals \
    "$MINE create --title Version\\ 1 --notes '' v1.0.0 --new-option value app.tgz -x"
}

@test "hub release keeps every argument whole and gives gh the standard input" {
  stub_gh 'release create *' ''
  PATH=$(recording_gh stdin):$PATH run hub release create v1.0.0 'my app.tgz#Linux build' \
    --title 'Version 1' --notes-file - <<<'The notes'
  assert_success
  assert_equals "$(<args)" "$(printf '%s\n' release create v1.0.0 'my app.tgz#Linux build' \
    --title 'Version 1' --notes-file -)"
  assert_equals "$(<stdin)" 'The notes'
}

# gh's parent is git (hub's re-entry through git's alias) only when hub's process became gh.
@test "hub release create and edit hand the process over to gh for the last command" {
  project
  stub_gh 'release *' "$URL"
  local bin
  bin=$(recording_gh)
  PATH=$bin:$PATH run hub release create -m 'Version 1' -a app.tgz v1.0.0
  assert_success
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
  PATH=$bin:$PATH run hub release edit -d v1.0.0
  assert_success
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
  PATH=$bin:$PATH run hub release edit -d -a app.tgz v1.0.0
  assert_success
  assert_equals "$(sed -n 2p "$HUB_TEST_TMP/args")" edit
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
  PATH=$bin:$PATH run hub release edit -a app.tgz v1.0.0
  assert_success
  assert_equals "$(sed -n 2p "$HUB_TEST_TMP/args")" upload
  assert_equals "$(basename "$(<"$HUB_TEST_TMP/parent")")" git
}

@test "hub release create -o and -c open and copy the URL that gh prints, and print nothing" {
  project
  stub_create
  run hub release create -o -c -m 'Version 1' v1.0.0
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$URL"
  assert_equals "$(copied)" "$URL"
  assert_equals "$(gh_calls)" "$MINE create --title Version 1 --notes  v1.0.0"
  forget_shown
  run hub release create --browse -m 'Version 1' v1.0.0
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$URL"
  assert_equals "$(copied)" ''
  forget_shown
  run hub release create v1.0.0 --copy -a app.tgz -m 'Version 1'
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" ''
  assert_equals "$(copied)" "$URL"
  forget_shown
  run hub release create -ocdm 'Version 1' v1.0.0
  assert_success
  assert_equals "$(opened)" "$URL"
  assert_equals "$(copied)" "$URL"
  assert_equals "$(gh_calls | grep -c 'release view')" 0
}

@test "hub release create -o and -c ask gh for the URL when gh did the asking" {
  project
  unset GH_PROMPT_DISABLED
  stub_gh 'config get prompt' enabled
  stub_create
  stub_gh 'release view v1.0.0 --json url --jq .url' "$DRAFT"
  run in_terminal "$HUB_BIN" release create -o -c v1.0.0 </dev/null
  assert_success
  # gh prints its URL to the terminal itself.
  assert_output_contains "$URL"
  assert_equals "$(gh_calls)" "gh config get prompt
$MINE create v1.0.0
$MINE view v1.0.0 --json url --jq .url"
  assert_equals "$(opened)" "$DRAFT"
  assert_equals "$(copied)" "$DRAFT"
}

@test "hub release create -c takes the URL that gh prints when gh's own options gave the notes" {
  project
  stub_create
  local words
  # With its notes on the line gh asks nothing: hub reads the URL, and asks for no release by
  # its tag, which another draft may share.
  for words in --generate-notes --notes-from-tag '-n Notes' '--notes-file=notes.md'; do
    : >"$HUB_TEST_GH_LOG"
    # shellcheck disable=SC2086  # words are options
    run hub release create $words -c v1.0.0
    assert_success
    assert_output_equals ''
    assert_equals "$(gh_calls)" "$MINE create ${words/=/ } v1.0.0"
    assert_equals "$(copied)" "$URL"
  done
  assert_equals "$(opened)" ''
}

@test "hub release create -o shows what gh printed and asks for the URL when that is not one" {
  project
  stub_gh 'release create *' "$URL\nUploaded 1 asset"
  stub_gh 'release view v1.0.0 --json url --jq .url' "$DRAFT"
  run hub release create -o -m 'Version 1' v1.0.0
  assert_success
  assert_output_equals "$URL
Uploaded 1 asset"
  assert_equals "$(opened)" "$DRAFT"
  # What gh printed is not printed again when the browser fails.
  HUB_TEST_BROWSER_STATUS=19 run hub release create -o -m 'Version 1' v1.0.0
  assert_status 19
  assert_output_equals "$URL
Uploaded 1 asset"
  forget_shown
  stub_gh 'release create *' ''
  run hub release create -o -m 'Version 1' v1.0.0
  assert_success
  assert_output_equals ''
  assert_equals "$(opened)" "$DRAFT"
  HUB_TEST_BROWSER_STATUS=19 run hub release create -o -m 'Version 1' v1.0.0
  assert_status 19
  assert_output_equals "$DRAFT"
}

@test "hub release create stops with gh's status when gh fails, and opens nothing" {
  project
  stub_gh 'release create *' 'a line of gh' 4
  run hub release create -o -c -m 'Version 1' v1.0.0
  assert_status 4
  assert_output_equals 'a line of gh'
  run hub release create --generate-notes -o v1.0.0
  assert_status 4
  PATH=$(failing_gh 'HTTP 422: Validation Failed'):$PATH run --separate-stderr \
    hub release create -m 'Version 1' v1.0.0
  assert_status 4
  assert_equals "$stderr" 'HTTP 422: Validation Failed'
  assert_equals "$(gh_calls | grep -c 'release view')" 0
  assert_equals "$(opened)" ''
  assert_equals "$(copied)" ''
}

@test "hub release create claims nothing when gh finds no release after gh release create" {
  project
  stub_gh 'release create *' ''
  stub_gh 'release view *' '' 1
  run hub release create --generate-notes -o v1.0.0
  assert_status 1
  assert_output_equals \
    'hub release: no release for v1.0.0 was found after gh release create (gh release view v1.0.0)'
  assert_equals "$(opened)" ''
}

@test "hub release create returns the browser's or clipboard's failure, and prints the URL then" {
  project
  stub_create
  stub_gh 'release view v1.0.0 --json url --jq .url' "$DRAFT"
  HUB_TEST_BROWSER_STATUS=19 run hub release create -o -m 'Version 1' v1.0.0
  assert_status 19
  assert_output_equals "$URL"
  assert_equals "$(opened)" "$URL"
  forget_shown
  # A clipboard that fails does not keep the browser from opening.
  HUB_TEST_CLIPBOARD_STATUS=17 run hub release create -o -c -m 'Version 1' v1.0.0
  assert_status 17
  assert_output_equals "$URL"
  assert_equals "$(opened)" "$URL"
  # The URL that gh printed itself is not printed again.
  HUB_TEST_CLIPBOARD_STATUS=17 run hub release create --generate-notes -c v1.0.0
  assert_status 17
  assert_output_equals "$URL"
}

@test "hub release create -o still opens the browser when -c finds no clipboard tool" {
  project
  stub_create
  local bin=$HUB_TEST_TMP/noclip dir
  local -a dirs
  mkdir "$bin"
  IFS=: read -ra dirs <<<"$PATH"
  for dir in "${dirs[@]}"; do
    if [[ -d $dir ]]; then ln -s "$dir"/* "$bin"/ 2>/dev/null || true; fi
  done
  rm -f "$bin/pbcopy" "$bin/wl-copy" "$bin/xclip"
  PATH=$bin run hub release create -o -c -m 'Version 1' v1.0.0
  assert_status 1
  assert_output_equals "hub release: no clipboard tool found (install pbcopy, wl-copy or xclip)
$URL"
  assert_equals "$(opened)" "$URL"
}

@test "hub release create and edit take -R before and after the subcommand, for every gh call" {
  project
  stub_gh 'release *' "$URL"
  hub release -R cli/cli create -m 'Version 1' v1.0.0
  hub release create -m 'Version 1' v1.0.0 -R cli/cli
  hub release create -dRcli/cli -m 'Version 1' v1.0.0
  hub release create --repo cli/cli -m 'Version 1' v1.0.0
  hub release create v1.0.0 --repo=cli/cli -m 'Version 1'
  hub release --repo=cli/cli edit -d -a app.tgz v1.0.0
  hub release edit -d -a app.tgz v1.0.0 --repo cli/cli
  hub release create --generate-notes -c v1.0.0 -R cli/cli
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    'gh release -R cli/cli create --title Version 1 --notes  v1.0.0' \
    'gh release -R cli/cli create --title Version 1 --notes  v1.0.0' \
    'gh release -R cli/cli create --title Version 1 --notes  --draft v1.0.0' \
    'gh release --repo cli/cli create --title Version 1 --notes  v1.0.0' \
    'gh release --repo cli/cli create --title Version 1 --notes  v1.0.0' \
    'gh release --repo=cli/cli edit --help --draft v1.0.0' \
    'gh release --repo=cli/cli upload v1.0.0 app.tgz --clobber' \
    'gh release --repo=cli/cli edit --draft v1.0.0' \
    'gh release --repo cli/cli edit --help --draft v1.0.0' \
    'gh release --repo cli/cli upload v1.0.0 app.tgz --clobber' \
    'gh release --repo cli/cli edit --draft v1.0.0' \
    'gh release -R cli/cli create --generate-notes v1.0.0')"
  assert_equals "$(copied)" "$URL"
}

@test "hub release create and edit name the project to gh, and leave the user's GH_REPO alone" {
  make_repo work origin=https://github.com/mislav/hub.git \
    upstream=https://github.com/github/hub.git
  : >app.tgz
  stub_gh 'release *' "$URL"
  run hub release create -m 'Version 1' v1.0.0
  assert_success
  GH_REPO=cli/cli run hub release edit -p -a app.tgz v1.0.0
  assert_success
  GH_REPO=cli/cli run hub release create --generate-notes -o v1.0.0
  assert_success
  # Outside a project hub adds nothing, and gh decides.
  cd "$HUB_TEST_TMP"
  run hub release create -m 'Version 1' v1.0.0
  assert_success
  assert_equals "$(gh_calls)" "$(printf '%s\n' \
    'GH_REPO=github.com/github/hub gh release create --title Version 1 --notes  v1.0.0' \
    'GH_REPO=cli/cli gh release edit --help --prerelease v1.0.0' \
    'GH_REPO=cli/cli gh release upload v1.0.0 app.tgz --clobber' \
    'GH_REPO=cli/cli gh release edit --prerelease v1.0.0' \
    'GH_REPO=cli/cli gh release create --generate-notes v1.0.0' \
    'gh release create --title Version 1 --notes  v1.0.0')"
}

@test "hub --noop release create and edit print the gh commands, the copy and the open" {
  project
  run hub --noop release create -o -c -m 'Version 1' -a app.tgz v1.0.0
  assert_success
  assert_output_equals "$MINE create --title Version\\ 1 --notes '' v1.0.0 app.tgz
copy URL
open URL"
  # The tag is the first argument: gh's own files come after it.
  run hub --noop release create --notes-from-tag -o v1.0.0 dist/app.zip
  assert_success
  assert_output_equals "$MINE create --notes-from-tag v1.0.0 dist/app.zip
open URL"
  run hub --noop release -R cli/cli create -m 'Version 1' v1.0.0
  assert_output_equals "gh release -R cli/cli create --title Version\\ 1 --notes '' v1.0.0"
  run hub --noop release edit -m 'Version 1' -m 'The notes.' -a app.tgz v1.0.0
  assert_success
  assert_output_equals "$MINE upload v1.0.0 app.tgz --clobber
$MINE edit --title Version\\ 1 --notes The\\ notes. v1.0.0"
  assert_gh_not_called
  assert_equals "$(opened)" ''
  assert_equals "$(copied)" ''
}

@test "hub release edit turns the flags into gh's, with and without =false" {
  project
  stub_gh 'release edit *' "$URL"
  run hub release edit -d v1.0.0
  assert_success
  assert_output_equals "$URL"
  hub release edit --draft v1.0.0
  hub release edit --draft=false v1.0.0
  hub release edit -p v1.0.0
  hub release edit --prerelease v1.0.0
  hub release edit --prerelease=false v1.0.0
  hub release edit -t main v1.0.0
  hub release edit --commitish=main v1.0.0
  hub release edit v1.0.0 -pd --draft=false --prerelease=true -tmain
  local option
  local -a calls=()
  for option in --draft --draft --draft=false --prerelease --prerelease --prerelease=false \
    '--target main' '--target main'; do
    calls+=("$MINE edit $option v1.0.0")
  done
  calls+=("$MINE edit v1.0.0 --prerelease --draft --draft=false --prerelease=true --target main")
  assert_equals "$(gh_calls)" "$(printf '%s\n' "${calls[@]}")"
}

@test "hub release edit changes the title and the notes that the message has" {
  project
  record_gh
  stub_gh 'release edit *' ''
  run hub release edit -m $'Version\n1.0' -m $'First.\n\n  code' --message 'Last.' v1.0.0
  assert_success
  assert_equals "$(gh_arg --title)" 'Version 1.0'
  assert_equals "$(gh_arg --notes)" $'First.\n\n  code\n\nLast.'
  printf 'Version 2\n\nThe notes.\n' >message.txt
  run hub release edit -F message.txt v1.0.0
  assert_success
  run hub release edit --file - v1.0.0 <message.txt
  assert_success
  # A title alone keeps the notes: gh would erase them for --notes ''.
  run hub release edit -m 'Version 3' v1.0.0
  assert_success
  printf 'Version 4\n\n\n' >message.txt
  run hub release edit -F message.txt v1.0.0
  assert_success
  # An empty first -m keeps the title, as in the original hub.
  run hub release edit -m '' -m 'Only the notes.' -m 'More.' v1.0.0
  assert_success
  assert_equals "$(gh_arg --notes)" $'Only the notes.\n\nMore.'
  assert_equals "$(gh_calls)" "$MINE edit --title Version 1.0 --notes First.

  code

Last. v1.0.0
$MINE edit --title Version 2 --notes The notes. v1.0.0
$MINE edit --title Version 2 --notes The notes. v1.0.0
$MINE edit --title Version 3 v1.0.0
$MINE edit --title Version 4 v1.0.0
$MINE edit --notes Only the notes.

More. v1.0.0"
}

@test "hub release edit -m '' keeps the title and notes: flags and files are all that happens" {
  project
  stub_gh 'release *' ''
  run hub release edit -m '' v1.0.0 -a app.tgz
  assert_success
  run hub release edit --draft=false -m '' v1.0.0
  assert_success
  run hub release edit -m ' ' -m '' -p v1.0.0 -a app.tgz
  assert_success
  assert_equals "$(gh_calls)" "$MINE upload v1.0.0 app.tgz --clobber
$MINE edit --draft=false v1.0.0
$MINE edit --help --prerelease v1.0.0
$MINE upload v1.0.0 app.tgz --clobber
$MINE edit --prerelease v1.0.0"
}

@test "hub release edit -a alone uploads the files, replacing those of the same name" {
  project
  stub_gh 'release upload *' ''
  PATH=$(recording_gh):$PATH run hub release edit -a app.tgz v1.0.0 \
    --attach='my app.tgz#Linux build'
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/args")" "$(printf '%s\n' release upload v1.0.0 app.tgz \
    'my app.tgz#Linux build' --clobber)"
  assert_equals "$(gh_calls)" "$MINE upload v1.0.0 app.tgz my app.tgz#Linux build --clobber"
}

@test "hub release edit uploads the files first, then edits, and stops when gh fails" {
  project
  stub_gh 'release edit *' "$URL"
  stub_gh 'release upload *' ''
  # A release that the edit publishes may take no more files: they go first. Before that, gh
  # reads the options of the edit, so that a line it refuses attaches nothing.
  run hub release edit -m 'Version 1' -a app.tgz --draft=false v1.0.0
  assert_success
  assert_output_equals "$URL"
  assert_equals "$(gh_calls)" "$MINE edit --help --title Version 1 --draft=false v1.0.0
$MINE upload v1.0.0 app.tgz --clobber
$MINE edit --title Version 1 --draft=false v1.0.0"
  : >"$HUB_TEST_GH_LOG"
  stub_gh 'release upload *' 'release not found' 3
  run hub release edit -m 'Version 1' -a app.tgz v1.0.0
  assert_status 3
  assert_output_equals 'release not found'
  assert_equals "$(gh_calls)" "$MINE edit --help --title Version 1 v1.0.0
$MINE upload v1.0.0 app.tgz --clobber"
  stub_gh 'release upload *' '' 5
  run hub release edit -a app.tgz v1.0.0
  assert_status 5
  stub_gh 'release upload *' ''
  stub_gh 'release edit *' '' 4
  run hub release edit -d -a app.tgz v1.0.0
  assert_status 4
}

@test "hub release edit -a attaches nothing when gh would refuse the line of the edit" {
  project
  stub_gh 'release upload *' ''
  stub_gh 'release edit *' '' 1
  # gh release edit takes one argument.
  run hub release edit v1.0.0 stray -a app.tgz
  assert_status 1
  assert_line_equals 0 'hub release: unexpected argument: stray'
  assert_line_equals 1 "$USAGE"
  assert_gh_not_called
  # gh reads the options before the upload, and says what it does not take.
  PATH=$(failing_gh 'unknown flag: --prerelase'):$PATH run hub release edit v1.0.0 -a app.tgz \
    --prerelase
  assert_status 1
  assert_output_equals 'unknown flag: --prerelase'
  assert_equals "$(gh_calls)" "$MINE edit --help v1.0.0 --prerelase"
  # --noop asks nothing, and a line with files alone needs no such look.
  : >"$HUB_TEST_GH_LOG"
  run hub --noop release edit v1.0.0 -a app.tgz --prerelase
  assert_success
  assert_gh_not_called
  run hub release edit v1.0.0 -a app.tgz
  assert_success
  assert_equals "$(gh_calls)" "$MINE upload v1.0.0 app.tgz --clobber"
}

@test "hub release create gives gh git's editor for the notes of its own questions" {
  project
  unset GH_PROMPT_DISABLED
  git config core.editor 'my-editor --wait "$@"'
  stub_gh 'config get prompt' enabled
  stub_create
  local bin
  bin=$(recording_gh)
  GH_EDITOR=nano PATH=$bin:$PATH run in_terminal "$HUB_BIN" release create v1.0.0 </dev/null
  assert_success
  # git starts this editor through the shell, and so does gh.
  [[ $(<"$HUB_TEST_TMP/editor") == 'sh -c '* ]]
  git config core.editor 'my-editor --wait'
  GH_EDITOR=nano PATH=$bin:$PATH run in_terminal "$HUB_BIN" release create v1.0.0 </dev/null
  assert_success
  assert_equals "$(<"$HUB_TEST_TMP/editor")" 'my-editor --wait'
}

@test "hub release edit stops at a file it cannot read, before gh changes anything" {
  project
  stub_gh 'release *' ''
  run hub release edit --draft=false -m 'Version 1' -a app.tgz -a 'missing.tgz#Label' v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: missing.tgz'
  run hub release edit -a missing.tgz v1.0.0
  assert_status 1
  assert_output_equals 'hub release: cannot read the file to attach: missing.tgz'
  assert_gh_not_called
}

@test "hub release edit with nothing to change says what to give" {
  project
  local expected='hub release: nothing to change (give the title and notes with -m or -F,'
  expected+=' or use -d, -p, -t or -a)'
  run hub release edit v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub release edit -m '' v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub release -R cli/cli edit v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub --noop release edit v1.0.0 -R cli/cli
  assert_status 1
  assert_output_equals "$expected"
  run hub release edit -m ' ' -- v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  assert_gh_not_called
}

@test "hub release edit refuses -e, and a message file without a title" {
  project
  : >empty.txt
  local expected='hub release: -e is not supported: gh release edit has no editor'
  expected+=' (give the message with -m or -F)'
  run hub release edit -e v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub release edit --edit --draft=false -a app.tgz v1.0.0
  assert_status 1
  assert_output_equals "$expected"
  run hub release edit -e -m 'Version 1' v1.0.0
  assert_status 1
  assert_output_equals \
    'hub release: -e is not supported with -m or -F (drop -e to send the message as it is)'
  # A file is not the -m '' that keeps the title: the original hub stopped here too.
  run hub release edit -F empty.txt -d v1.0.0
  assert_status 1
  assert_output_equals 'hub release: the title is empty (give it with -m or -F)'
  run hub release edit -F missing.txt v1.0.0
  assert_status 1
  assert_line_equals 1 'hub release: cannot read the message from missing.txt'
  assert_gh_not_called
}

@test "hub release edit refuses -o and -c, which neither the original hub nor gh has there" {
  project
  local option
  for option in -o --browse -c --copy; do
    run hub release edit "$option" -d v1.0.0 -a app.tgz
    assert_status 1
    assert_output_equals "hub release: $option is not supported with edit\
 (gh release edit prints the release's URL)"
  done
  assert_gh_not_called
  assert_equals "$(opened)" ''
  assert_equals "$(copied)" ''
}

@test "hub release edit passes gh's own options to gh release edit, not to the upload" {
  project
  stub_gh 'release *' ''
  run hub release edit --discussion-category General v1.0.0 -a app.tgz --latest --verify-tag \
    -m 'Version 1' -n 'Other notes'
  assert_success
  local expected="$MINE edit --title Version 1 --discussion-category General v1.0.0 --latest"
  expected+=' --verify-tag -n Other notes'
  assert_equals "$(gh_calls)" "${expected/ edit / edit --help }
$MINE upload v1.0.0 app.tgz --clobber
$expected"
  : >"$HUB_TEST_GH_LOG"
  run hub release edit v1.0.0 --latest=false
  assert_success
  assert_equals "$(gh_calls)" "$MINE edit v1.0.0 --latest=false"
}

@test "hub release edit uploads to the tag as it is, before gh's --tag moves the release" {
  project
  stub_gh 'release *' ''
  run hub release edit --tag v1.0.1 -a app.tgz v1.0.0
  assert_success
  run hub release edit v1.0.0 --tag=v1.0.2 -a app.tgz
  assert_success
  assert_equals "$(gh_calls | grep -v ' edit --help ')" "$MINE upload v1.0.0 app.tgz --clobber
$MINE edit --tag v1.0.1 v1.0.0
$MINE upload v1.0.0 app.tgz --clobber
$MINE edit v1.0.0 --tag v1.0.2"
}
