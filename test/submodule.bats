#!/usr/bin/env bats
# hub submodule: add takes an [OWNER/]REPO shorthand for the repository; the rest is git's.

load test_helper

# superproject : a repository to add submodules to, with the file transport git needs allowed.
superproject() {
  make_repo super origin=https://github.com/mislav/super.git
}

@test "submodule add OWNER/REPO PATH adds the GitHub repository over https" {
  serve_github jingweno/gh
  superproject
  run hub submodule add jingweno/gh vendor/gh
  assert_success
  assert_equals "$(git config -f .gitmodules submodule.vendor/gh.url)" \
    https://github.com/jingweno/gh.git
  assert_equals "$(git -C vendor/gh rev-parse HEAD)" "$(server_ref jingweno/gh main)"
  assert_equals "$(gh_calls)" 'gh config get git_protocol -h github.com'
}

@test "submodule add OWNER/REPO names the path after the repository" {
  serve_github jingweno/gh
  superproject
  run hub submodule add jingweno/gh.git
  assert_success
  assert_equals "$(git config -f .gitmodules submodule.gh.url)" https://github.com/jingweno/gh.git
  [[ -e gh/.git ]]
}

@test "submodule add REPO adds your own repository" {
  serve_github mislav/dotfiles
  superproject
  run hub submodule add dotfiles
  assert_success
  assert_equals "$(git config -f .gitmodules submodule.dotfiles.url)" \
    https://github.com/mislav/dotfiles.git
  assert_gh_called 'config get user -h github.com'
}

@test "submodule add -p uses ssh without asking gh, and never passes -p to git" {
  superproject
  run hub --noop submodule add -p jingweno/gh vendor/gh
  assert_success
  assert_output_equals 'git submodule add git@github.com:jingweno/gh.git vendor/gh'
  run hub --noop submodule add -fp jingweno/gh
  assert_output_equals 'git submodule add -f git@github.com:jingweno/gh.git'
  run hub --noop submodule add -p https://example.com/x.git
  assert_output_equals 'git submodule add https://example.com/x.git'
  assert_gh_not_called
}

@test "submodule add follows gh's git_protocol and GH_HOST" {
  superproject
  stub_gh 'config get git_protocol -h github.com' ssh
  run hub --noop submodule add jingweno/gh
  assert_output_equals 'git submodule add git@github.com:jingweno/gh.git'
  stub_gh 'config get git_protocol -h git.example.com' https
  GH_HOST=git.example.com run hub --noop submodule add jingweno/gh
  assert_output_equals 'git submodule add https://git.example.com/jingweno/gh.git'
}

@test "submodule add keeps options, their values and the path in place" {
  superproject
  run hub --noop submodule --quiet add -b main --name gh --depth 1 -f jingweno/gh vendor/gh
  assert_success
  assert_output_equals "git submodule --quiet add -b main --name gh --depth 1 -f \
https://github.com/jingweno/gh.git vendor/gh"
  run hub --noop submodule add --name jingweno/gh -- octo/app
  assert_output_equals \
    'git submodule add --name jingweno/gh -- https://github.com/octo/app.git'
}

@test "submodule add leaves URLs and paths to git" {
  local word
  superproject
  for word in https://example.com/x.git git@github.com:o/r.git ./local ../sibling /abs/path \
    a/b/c -x; do
    run hub --noop submodule add -- "$word"
    assert_output_equals "$(printf 'git submodule add -- %q' "$word")"
  done
  assert_gh_not_called
}

@test "submodule's other subcommands, and a line without a repository, are git's" {
  superproject
  run hub --noop submodule update --init jingweno/gh
  assert_output_equals 'git submodule update --init jingweno/gh'
  run hub --noop submodule status
  assert_output_equals 'git submodule status'
  run hub --noop submodule
  assert_output_equals 'git submodule'
  run hub --noop submodule add -b main
  assert_output_equals 'git submodule add -b main'
  run hub --noop submodule --recursive add jingweno/gh
  assert_output_equals 'git submodule --recursive add jingweno/gh'
  assert_gh_not_called
}

@test "submodule add -p stops on a line hub cannot read" {
  make_repo proj
  run hub submodule add -p -qb main mislav/dotfiles vendor/dotfiles
  assert_status 1
  assert_output_equals \
    'hub submodule: cannot read -qb next to -p (write each option apart and in full)'
  [[ ! -e vendor ]]
}

@test "submodule add REPO without a known login fails before git runs" {
  stub_gh 'config get user -h github.com' '' 1
  superproject
  run hub submodule add dotfiles
  assert_status 1
  local message='hub submodule: could not determine your GitHub login for github.com'
  assert_output_equals "$message (run: gh auth login -h github.com)"
  [[ ! -e .gitmodules ]]
}

@test "submodule add relays git's failure for a repository that does not exist" {
  superproject
  run hub submodule add nobody/nothing
  assert_failure
  assert_output_contains 'nothing is served at https://github.com/nobody/nothing.git'
  [[ ! -e nothing ]]
}

@test "submodule add -h prints git's usage, and help submodule hub's manual" {
  superproject
  run hub submodule add -h
  assert_output_contains 'usage: git submodule'
  run hub help hub-submodule
  assert_success
  assert_manual submodule
}
