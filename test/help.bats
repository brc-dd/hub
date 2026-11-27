#!/usr/bin/env bats
# hub help: git's help with hub's commands, hub's manuals, and git help for the rest.

load test_helper

@test "hub help lists every command with its summary after git's help" {
  local file name summary
  run hub help
  assert_success
  assert_output_contains 'usage: git'
  local heading='GitHub commands provided or extended by hub (hub help hub-COMMAND for details):'
  assert_output_contains $'\n'"$heading"$'\n'
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && name=${name%.sh}
    summary=$(manual "$name" | sed -n "2s/^    hub-$name - //p")
    [[ -n $summary ]]
    assert_output_contains "$(printf '   %-14s %s' "$name" "$summary")"
  done
}

@test "hub help COMMAND prints the manual of a command git does not have" {
  local name
  for name in sync pull-request pr browse ci-status; do
    run hub help "$name"
    assert_success
    assert_manual "$name"
  done
  assert_output_lacks '#'
  assert_output_lacks 'shellcheck'
}

@test "hub help hub-COMMAND prints hub's manual for every command, a git command too" {
  local file name
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && name=${name%.sh}
    run hub help "hub-$name"
    assert_success
    assert_manual "$name"
    assert_line_equals 0 NAME
    assert_output_contains $'\nSYNOPSIS\n'
    assert_output_contains $'\nSEE ALSO\n'
  done
}

@test "hub help hub prints hub's own manual, without the shebang" {
  run hub help hub
  assert_success
  assert_manual hub
  assert_line_equals 0 NAME
  assert_line_equals 1 "    hub - Use git with GitHub's commands, on top of the GitHub CLI"
  assert_output_lacks '/usr/bin/env'
}

@test "hub's manual lists every command once, in one of its three groups" {
  local file name listed
  listed=$(manual hub | awk '/^COMMANDS$/ { on = 1; next } /^[A-Z]/ { on = 0 }
    on && /^        / { gsub(/[ ,]+/, "\n"); print }' | grep . | sort)
  assert_equals "$listed" "$(for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && echo "${name%.sh}"
  done | sort)"
}

@test "hub help for a git command is git's help, also when hub extends the command" {
  local name
  for name in clone fetch checkout push init submodule version help log; do
    run hub --noop help "$name"
    assert_success
    assert_output_equals "git help $name"
  done
}

@test "hub help --help and -h print help's own manual" {
  run hub help --help
  assert_success
  assert_manual help
  run hub help -h
  assert_success
  assert_manual help
}

@test "hub help with any other command line runs git help" {
  run hub --noop help sync extra
  assert_success
  assert_output_equals 'git help sync extra'
  run hub --noop help -a
  assert_success
  assert_output_equals 'git help -a'
  run hub --noop help ../core
  assert_output_equals 'git help ../core'
  run hub --noop help Sync
  assert_output_equals 'git help Sync'
  run hub --noop help hub-nope
  assert_output_equals 'git help hub-nope'
  run hub --noop help hub-
  assert_output_equals 'git help hub-'
  run hub -c man.viewer=hubtest -c man.hubtest.cmd=echo help log
  assert_success
  assert_output_equals 'git-log'
}
