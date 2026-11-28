#!/usr/bin/env bats
# The manuals' EXAMPLES: after a "$ hub ..." line, the "> " lines are the commands hub runs for
# it, and any other line is its output. Each test builds the world of a manual's examples and
# checks them against what hub really runs and prints.

load test_helper

# example_lines COMMAND : the "$ hub ..." lines of the manual's EXAMPLES, without "$ hub ".
example_lines() {
  manual "$1" | awk '/^EXAMPLES$/ { on = 1; next } /^[A-Z]/ { on = 0 }
    on && /^        \$ hub / { print substr($0, 15) }'
}

# example_commands COMMAND LINE [N] : the "> " lines after the Nth (default first) "$ hub LINE",
# each joined with the lines that continue it after a backslash.
example_commands() {
  manual "$1" | WANT="        \$ hub $2" awk -v nth="${3:-1}" '
    $0 == ENVIRON["WANT"] { on = (++seen == nth); next }
    on && more { sub(/^ +/, ""); cmd = cmd " " $0 }
    on && !more && /^        > / { if (cmd != "") print cmd; cmd = substr($0, 11) }
    on && !more && !/^        > / { exit }
    on { more = sub(/ *\\$/, "", cmd) }
    END { if (cmd != "") print cmd }'
}

# example_output COMMAND LINE : the lines after "$ hub LINE" up to the next "$" or blank line.
example_output() {
  manual "$1" | WANT="        \$ hub $2" awk '
    $0 == ENVIRON["WANT"] { on = 1; next }
    on && (/^        \$ / || /^$/) { exit }
    on { print substr($0, 9) }'
}

# example_prints COMMAND LINE : what the manual shows hub printing after "$ hub LINE": the lines
# of example_output without the "> " lines and the lines that continue them.
example_prints() {
  example_output "$1" "$2" | awk '
    more { more = /\\$/; next }
    /^> / { more = /\\$/; next }
    { print }'
}

# words LINE : the shell words of LINE joined by single spaces, quotes and escapes undone.
words() {
  local -a w
  local -
  set -f
  eval "w=($1)"
  printf '%s\n' "${w[*]}"
}

# pattern TEXT : TEXT as a glob in which the manuals' placeholders stand for anything and the
# names of the tests' world are filled in.
pattern() {
  local text=$1 placeholder
  text=${text//\\/\\\\} text=${text//\*/\\*} text=${text//\?/\\?} text=${text//\[/\\[}
  for placeholder in FULL-SHA TITLE BODY TMPDIR/hub-am.XXXXXX TMPDIR/hub-apply.XXXXXX; do
    text=${text//"$placeholder"/*}
  done
  text=${text//LOGIN/mislav}
  printf '%s\n' "${text//REPO/${REPO-REPO}}"
}

# assert_example COMMAND LINE : hub --noop LINE runs, in the current world, every command the
# manual shows for "$ hub LINE": among the commands it prints or among its gh calls.
assert_example() {
  local name=$1 line=$2 want got found
  local -a wanted actual=() argv
  mapfile -t wanted < <(example_commands "$name" "$line")
  ((${#wanted[@]})) || {
    echo "$name: no commands in the manual after: \$ hub $line"
    return 1
  }
  : >"$HUB_TEST_GH_LOG"
  local -
  set -f
  eval "argv=($line)"
  set +f
  run hub --noop "${argv[@]}"
  assert_success
  for got in "${lines[@]}"; do actual+=("$(words "$got")"); done
  while IFS= read -r got; do actual+=("${got#GH_REPO=* }"); done <"$HUB_TEST_GH_LOG"
  for want in "${wanted[@]}"; do
    want=$(pattern "$(words "$want")")
    found=0
    for got in "${actual[@]}"; do
      # shellcheck disable=SC2053  # the manual's line is a glob
      [[ $got != $want ]] || found=1
    done
    ((found)) || {
      printf '%s: hub %s does not run:\n  %s\nit runs:\n' "$name" "$line" "$want"
      printf '  %s\n' "${actual[@]}"
      return 1
    }
  done
}

# assert_examples COMMAND : assert_example for every example of the manual that shows commands.
assert_examples() {
  local line checked=0
  while IFS= read -r line; do
    [[ -n $(example_commands "$1" "$line") ]] || continue
    assert_example "$1" "$line"
    ((checked += 1))
  done < <(example_lines "$1")
  ((checked)) || {
    echo "$1: no example shows a command"
    return 1
  }
}

# assert_example_output COMMAND LINE : hub LINE prints exactly what the manual shows after it.
assert_example_output() {
  local -a argv
  local -
  set -f
  eval "argv=($2)"
  set +f
  run hub "${argv[@]}"
  assert_success
  assert_output_equals "$(example_output "$1" "$2")"
}

# dotfiles : a clone of mislav/dotfiles on main, with the tags v1.0 and v1.1.
dotfiles() {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git tag v1.0 && git tag v1.1
  REPO=dotfiles
}

# feature [REMOTE] : a branch feature with one commit, pushed to REMOTE (default origin).
feature() {
  git switch -q -c feature
  git commit -q --allow-empty -m 'Fix the bug'
  git push -q -u "${1:-origin}" refs/heads/feature
}

@test "every manual has examples, except those of the commands that only show a manual" {
  local file name
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && name=${name%.sh}
    [[ -n $(example_lines "$name") ]] || {
      echo "$name: no example"
      return 1
    }
  done
}

@test "alias and version print what their manuals show" {
  SHELL=/bin/zsh assert_example_output alias alias
  assert_example_output alias 'alias -s zsh'
  stub_gh --version 'gh version 2.103.3 (2026-10-26)'
  run hub version
  assert_line_equals 0 "hub $(<"$HUB_TEST_ROOT/VERSION") (brc-dd/hub)"
  [[ ${lines[1]} == 'git version '* && ${lines[2]} == 'gh version '* ]]
  assert_equals "$(example_output version version | sed 's/ [0-9].*//')" \
    "$(printf '%s\n' "${lines[@]}" | sed 's/ [0-9].*//')"
}

@test "clone, init and submodule run the commands their manuals show" {
  assert_examples clone
  mkdir NAME && cd NAME
  assert_examples init
  make_repo "$HUB_TEST_TMP/super" origin=https://github.com/mislav/super.git
  assert_examples submodule
}

@test "remote, fetch and push run the commands their manuals show" {
  dotfiles
  assert_examples remote
  stub_gh 'repo view github.com/alice/dotfiles --json name' '{"name":"dotfiles"}'
  stub_gh 'repo view github.com/bob/dotfiles --json name' '{"name":"dotfiles"}'
  assert_examples fetch
  git remote add staging https://github.com/mislav/staging.git
  assert_examples push
}

@test "browse and compare open and print the URLs their manuals show" {
  dotfiles
  assert_examples browse
  assert_example_output browse 'browse -u cli/cli releases'
  feature
  assert_examples compare
  assert_example_output compare 'compare -u -b develop'
  assert_example_output compare 'compare -u jingweno feature'
}

@test "checkout, merge, am, apply and cherry-pick run the commands their manuals show" {
  make_repo gh origin=https://github.com/jingweno/gh.git
  assert_examples checkout
  stub_gh 'pr view https://github.com/jingweno/gh/pull/73 *' \
    'Merge pull request #73 from jingweno/feature\nA title'
  assert_examples merge
  # A gh that has the option: hub adds it to the download.
  stub_gh 'api --help' '      --allow-escape-sequences   Keep escape sequences'
  stub_gh 'api --hostname github.com repos/cli/cli/pulls/55 -H Accept: *' 'a patch'
  assert_examples am
  assert_examples apply
  git remote remove origin
  git remote add origin https://github.com/owenthereal/gh.git
  stub_gh 'api --hostname github.com repos/jingweno/gh/commits/a319d88 --jq .sha' \
    a319d88000000000000000000000000000000000
  assert_examples cherry-pick
}

@test "pull-request runs the commands its manual shows, in your repository and from a fork" {
  dotfiles
  git switch -q -c feature
  git commit -q --allow-empty -m 'Fix the bug'
  assert_example pull-request "pull-request -p -m 'Fix the bug'"
  cd "$HUB_TEST_TMP"
  serve_github rails/rails mislav/rails
  clone_served rails/rails
  git remote add mislav https://github.com/mislav/rails.git
  feature mislav
  printf 'Fix the bug\n\nIt was a typo.\n' >message.md
  assert_example pull-request 'pull-request -b develop -F message.md -r bob'
  assert_example pull-request "pull-request -b stable -h rails:main -m 'Release 2.0'"
}

@test "create, delete and fork run the commands their manuals show" {
  make_repo dotfiles
  assert_examples create
  assert_examples delete
  cd "$HUB_TEST_TMP"
  serve_github rails/rails mislav/rails
  clone_served rails/rails forked
  stub_gh 'api --hostname github.com --method POST repos/*/forks*' mislav/rails
  assert_examples fork
  run hub fork
  assert_success
  assert_output_equals "$(example_prints fork fork | sed 's/LOGIN/mislav/g')"
  git remote remove mislav
  run hub fork --remote-name origin
  assert_success
  assert_output_equals "$(example_prints fork 'fork --remote-name origin')"
}

@test "sync runs the commands its manual shows, after a merge and in a fork's clone" {
  local ids='s/(was [0-9a-f]*)/(was ID)/'
  dotfiles
  git switch -q -c fix-typo
  git commit -q --allow-empty -m 'Fix a typo'
  git push -q -u origin fix-typo
  git -C "$(server_dir mislav/dotfiles)" update-ref refs/heads/main "$(tip fix-typo)"
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/fix-typo
  git switch -q main
  # --noop prints the fetch instead of running it, so the branches are judged as fetched.
  git fetch -q --prune origin
  assert_example sync sync
  run hub sync
  assert_success
  assert_equals "$(sed "$ids" <<<"$output")" "$(example_prints sync sync | sed "$ids")"
  cd "$HUB_TEST_TMP"
  serve_github dotcom/dotfiles
  clone_served mislav/dotfiles fork
  git remote add upstream https://github.com/dotcom/dotfiles.git
  run hub --noop sync
  assert_success
  assert_output_equals "$(example_commands sync sync 2)"
}

@test "the gh commands and help run the commands their manuals show" {
  serve_github rails/rails
  clone_served rails/rails
  assert_examples gist
  stub_gh 'api --hostname github.com --paginate repos/rails/rails/milestones*' \
    '3 Backlog\n7 Next release'
  assert_examples issue
  assert_examples pr
  # The files that release's examples attach, and the one with a message.
  : >rails.tgz && : >rails.zip
  printf 'Rails 8.1.1 RC1\n\nThe notes.\n' >notes.md
  assert_examples release
  assert_examples help
}

@test "ci-status prints the verdict and the checks its manual shows" {
  dotfiles
  stub_gh 'api graphql *' SUCCESS
  assert_example_output ci-status ci-status
  stub_gh 'api graphql *' "FAILURE
success\tbuild\thttps://github.com/OWNER/REPO/runs/3
failure\tlint\thttps://github.com/OWNER/REPO/runs/2"
  run hub ci-status -v main
  assert_status 1
  assert_output_equals "$(example_output ci-status 'ci-status -v main')"
}
