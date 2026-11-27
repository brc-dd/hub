#!/usr/bin/env bats
# hub init: -g adds origin for your GitHub repository of the directory's name; the rest is git's.

load test_helper

@test "init -g creates the repository and adds origin for your repository of its name" {
  mkdir dotfiles && cd dotfiles
  run hub init -g
  assert_success
  assert_output_contains 'Initialized empty Git repository'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/dotfiles.git
  assert_equals "$(git remote)" origin
  assert_equals "$(gh_calls)" 'gh config get user -h github.com
gh config get git_protocol -h github.com'
}

@test "init -g DIR creates DIR and names the repository after it" {
  run hub init -g -q work/dotfiles
  assert_success
  assert_output_lacks 'Initialized'
  assert_equals "$(git -C work/dotfiles remote get-url origin)" \
    https://github.com/mislav/dotfiles.git
  [[ ! -e .git ]]
}

@test "init -g keeps git init's options and their values in place" {
  run hub init -q -b trunk -g --template "$HUB_TEST_TMP/none" project
  assert_success
  assert_equals "$(git -C project symbolic-ref HEAD)" refs/heads/trunk
  assert_equals "$(git -C project remote get-url origin)" https://github.com/mislav/project.git
  run hub init -qg -b g other
  assert_success
  assert_equals "$(git -C other symbolic-ref HEAD)" refs/heads/g
  assert_equals "$(git -C other remote get-url origin)" https://github.com/mislav/other.git
}

@test "init -g names a bare repository without its .git suffix" {
  run hub init -g -q --bare dotfiles.git
  assert_success
  assert_equals "$(git -C dotfiles.git rev-parse --is-bare-repository)" true
  assert_equals "$(git -C dotfiles.git remote get-url origin)" \
    https://github.com/mislav/dotfiles.git
}

@test "init -g turns characters GitHub does not take in a name into hyphens" {
  run hub init -g -q 'my project!'
  assert_success
  assert_equals "$(git -C 'my project!' remote get-url origin)" \
    https://github.com/mislav/my-project-.git
}

@test "init -g resolves . and .. to the directory's own name" {
  mkdir -p dotfiles/sub && cd dotfiles/sub
  run hub init -g -q ..
  assert_success
  assert_equals "$(git -C .. remote get-url origin)" https://github.com/mislav/dotfiles.git
  [[ ! -e .git ]]
}

@test "init -g uses ssh when gh's git_protocol is ssh, and GH_HOST for the host" {
  stub_gh 'config get git_protocol -h github.com' ssh
  run hub init -g -q one
  assert_success
  assert_equals "$(git -C one remote get-url origin)" git@github.com:mislav/one.git
  stub_gh 'config get user -h git.example.com' jane
  stub_gh 'config get git_protocol -h git.example.com' https
  GH_HOST=git.example.com run hub init -g -q two
  assert_success
  assert_equals "$(git -C two remote get-url origin)" https://git.example.com/jane/two.git
}

@test "init -g without a known login creates nothing" {
  stub_gh 'config get user -h github.com' '' 1
  run hub init -g project
  assert_status 1
  local message='hub init: could not determine your GitHub login for github.com'
  assert_output_equals "$message (run: gh auth login -h github.com)"
  [[ ! -e project ]]
}

@test "init -g refuses a directory it cannot name a repository after" {
  run hub init -g /
  assert_status 1
  assert_output_equals \
    'hub init: cannot name a repository after / (run git init, then git remote add origin URL)'
  assert_gh_not_called
}

@test "init -g in a repository that has an origin relays git's refusal" {
  make_repo dotfiles origin=https://github.com/octo/other.git
  run hub init -g
  assert_failure
  assert_output_contains 'remote origin already exists'
  assert_equals "$(git remote get-url origin)" https://github.com/octo/other.git
}

@test "init -g inside a work tree makes a repository of its own there" {
  make_repo outer origin=https://github.com/octo/outer.git
  mkdir inner && cd inner
  run hub init -g -q
  assert_success
  assert_equals "$(git rev-parse --show-toplevel)" "$HUB_TEST_TMP/outer/inner"
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/inner.git
  assert_equals "$(git -C .. remote get-url origin)" https://github.com/octo/outer.git
}

@test "init without -g is plain git init, and gh is not asked" {
  run hub init -q project
  assert_success
  assert_equals "$(git -C project remote)" ''
  make_repo "$HUB_TEST_TMP/outer"
  mkdir inner && cd inner
  run hub init -q
  assert_success
  assert_equals "$(git rev-parse --show-toplevel)" "$HUB_TEST_TMP/outer/inner"
  assert_gh_not_called
}

@test "init leaves a -g that is an option's value, and lines it cannot read, to git" {
  run hub init -q -b -g project
  assert_success
  assert_equals "$(git -C project symbolic-ref HEAD)" refs/heads/-g
  assert_equals "$(git -C project remote)" ''
  run hub init -g one two
  assert_failure
  assert_output_contains 'usage: git init'
  [[ ! -e one && ! -e two ]]
  assert_gh_not_called
}

@test "init -g -h prints git init's usage, and help init hub's manual" {
  run hub init -g -h
  assert_git_help init
  assert_output_contains 'usage: git init'
  run hub help init
  assert_success
  assert_line_equals 0 'Summary: Create a repository with your GitHub repository as its origin.'
  assert_line_equals -1 "git's own manual: git init --help"
}

@test "hub --noop init -g prints both commands and creates nothing" {
  run hub --noop init -g -b main dotfiles
  assert_success
  assert_output_equals 'git init -b main dotfiles
git -C dotfiles remote add -- origin https://github.com/mislav/dotfiles.git'
  [[ ! -e dotfiles ]]
  mkdir here && cd here
  run hub --noop init -g
  assert_success
  assert_output_equals 'git init
git remote add -- origin https://github.com/mislav/here.git'
  [[ ! -e .git ]]
}
