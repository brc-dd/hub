#!/usr/bin/env bats
# hub create: gh repo create, the remote git adds, --push, -o and -c.

load test_helper

setup() {
  hub_test_setup
  stub_gh 'repo create *' ''
}

# What create asks gh about a repository of that name, and a stub for the answer.
VIEW='.nameWithOwner + " " + .visibility'
stub_view() { stub_gh "repo view github.com/$1 --json nameWithOwner,visibility --jq *" "$2"; }

@test "hub create makes a private repository of yours named after the top directory" {
  make_repo dotfiles
  mkdir sub
  cd sub
  run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/dotfiles --private'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/dotfiles.git
}

@test "hub create replaces characters a repository name cannot have" {
  make_repo 'my dot+files'
  run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/my-dot-files *'
}

@test "hub create takes the name of the project when there is one" {
  make_repo work upstream=https://github.com/other/tools.git
  run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/tools *'
}

@test "hub create uses the default host and your login there when no NAME is given" {
  make_repo work
  stub_gh 'config get user -h example.com' octo
  stub_gh 'config get git_protocol -h example.com' https
  GH_HOST=example.com run hub create
  assert_success
  assert_gh_called 'repo create example.com/octo/work *'
}

@test "hub create takes NAME, OWNER/NAME, HOST/OWNER/NAME and URLs, without .git" {
  make_repo work
  stub_gh 'config get user -h example.com' octo
  run hub create tools.git
  assert_success
  assert_gh_called 'repo create github.com/mislav/tools --private'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/tools.git
  git remote remove origin
  run hub create myorg/tools
  assert_success
  assert_gh_called 'repo create github.com/myorg/tools *'
  git remote remove origin
  run hub create Example.COM/myorg/kit.git
  assert_success
  assert_gh_called 'repo create example.com/myorg/kit *'
  assert_equals "$(git remote get-url origin)" https://example.com/myorg/kit.git
  git remote remove origin
  run hub create https://github.com/myorg/site.git
  assert_success
  assert_gh_called 'repo create github.com/myorg/site *'
  git remote remove origin
  run hub create git@github.com:myorg/scp.git
  assert_success
  assert_gh_called 'repo create github.com/myorg/scp *'
  git remote remove origin
  run hub create ssh://git@github.com/myorg/ssh.git
  assert_success
  assert_gh_called 'repo create github.com/myorg/ssh *'
  git remote remove origin
  run hub create -- dash
  assert_success
  assert_gh_called 'repo create github.com/mislav/dash *'
  git remote remove origin
  GH_HOST=example.com run hub create gadget
  assert_success
  assert_gh_called 'repo create example.com/octo/gadget *'
}

@test "hub create takes an owner's name that starts with a hyphen, in every form" {
  make_repo work
  local arg
  for arg in octo/-app github.com/octo/-app https://github.com/octo/-app.git; do
    run hub create "$arg"
    assert_success
    assert_gh_called 'repo create github.com/octo/-app --private'
    assert_equals "$(git remote get-url origin)" https://github.com/octo/-app.git
    git remote remove origin
  done
  local forms='NAME, OWNER/NAME, HOST/OWNER/NAME or a repository URL'
  run hub create -- -app
  assert_status 1
  assert_output_equals "hub create: not a repository: -app (use $forms)"
}

@test "hub create --push pushes to a repository whose name starts with a hyphen" {
  git init -q --bare "$(server_dir octo/-app)"
  make_repo work
  run hub create --push octo/-app
  assert_success
  assert_gh_called 'repo create github.com/octo/-app --private'
  assert_equals "$(git remote get-url origin)" https://github.com/octo/-app.git
  assert_equals "$(server_ref octo/-app refs/heads/main)" "$(tip main)"
  assert_equals "$(git config branch.main.remote)" origin
}

@test "hub create passes the visibility, the last one given, and never gh's -p" {
  make_repo work
  run hub create --public
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --public'
  git remote remove origin
  run hub create --private --internal
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --internal'
  git remote remove origin
  : >"$HUB_TEST_GH_LOG"
  run hub create --public -p
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --private'
  git remote remove origin
  : >"$HUB_TEST_GH_LOG"
  run hub create --public -pc
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --private'
  assert_equals "$(copied)" https://github.com/mislav/work
}

@test "hub create passes the description and the home page, and names the remote" {
  make_repo work
  run hub create -d 'My tools' -h https://example.com --remote-name gh
  assert_success
  local rest='--description My tools --homepage https://example.com'
  assert_gh_called "repo create github.com/mislav/work --private $rest"
  assert_equals "$(git remote)" gh
  assert_equals "$(git remote get-url gh)" https://github.com/mislav/work.git
  run hub create --description=--public --homepage=x --remote-name=up
  assert_success
  rest='--description --public --homepage x'
  assert_gh_called "repo create github.com/mislav/work --private $rest"
  assert_equals "$(git remote get-url up)" https://github.com/mislav/work.git
  run hub create -dabc
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --private --description abc'
}

@test "hub create adds the remote with git, with the URL gh's git_protocol gives" {
  make_repo work
  stub_gh 'config get git_protocol -h github.com' ssh
  GIT_TRACE=$HUB_TEST_TMP/trace.log run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --private'
  assert_equals "$(git remote get-url origin)" git@github.com:mislav/work.git
  run grep -c 'remote add -- origin git@github.com:mislav/work.git' "$HUB_TEST_TMP/trace.log"
  assert_output_equals 1
  run grep 'remote set-url' "$HUB_TEST_TMP/trace.log"
  assert_failure
}

@test "hub create works from a linked work tree" {
  make_repo work
  git worktree add -q -b topic ../topic
  cd ../topic
  run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/topic --private'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/topic.git
}

@test "hub create works from a work tree with a separate git directory" {
  git init -q --separate-git-dir "$HUB_TEST_TMP/meta.git" tree
  cd tree
  git commit -q --allow-empty -m 'initial commit'
  run hub create
  assert_success
  assert_gh_called 'repo create github.com/mislav/tree --private'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/tree.git
}

@test "hub create reads gh's git_protocol before it creates the repository" {
  make_repo work
  run hub create
  assert_success
  assert_equals "$(gh_calls)" "gh config get user -h github.com
gh config get git_protocol -h github.com
gh repo view github.com/mislav/work --json nameWithOwner,visibility --jq $VIEW
gh repo create github.com/mislav/work --private"
}

@test "hub create --push pushes the current branch with git and tracks it" {
  git init -q --bare "$(server_dir mislav/work)"
  make_repo work
  commit_on main 'second commit'
  run hub create --push
  assert_success
  assert_gh_called 'repo create github.com/mislav/work --private'
  assert_equals "$(server_ref mislav/work refs/heads/main)" "$(tip main)"
  assert_equals "$(server_branches mislav/work)" main
  assert_equals "$(git config branch.main.remote)" origin
  assert_equals "$(git config branch.main.merge)" refs/heads/main
}

@test "hub create --push exits with git's status when the push fails, before the browser" {
  make_repo work
  run hub create --push -o
  assert_status 128
  assert_output_contains 'fatal:'
  assert_equals "$(git config branch.main.remote)" ''
  run test -e "$HUB_TEST_TMP/browser.log"
  assert_failure
}

@test "hub create --push refuses a detached HEAD and a branch without commits" {
  make_repo work
  git checkout -q --detach
  run hub create --push
  assert_status 1
  assert_output_equals 'hub create: not on a branch (--push pushes the current branch)'
  git init -q -b trunk fresh
  cd fresh
  run hub create --push
  assert_status 1
  assert_output_equals \
    'hub create: trunk has no commits to push (commit first, or leave out --push)'
  assert_gh_not_called
}

@test "hub create -c copies and -o opens the repository's URL" {
  make_repo work
  run hub create -c -o myorg/tools
  assert_success
  assert_equals "$(copied)" https://github.com/myorg/tools
  assert_equals "$(opened)" https://github.com/myorg/tools
  git remote remove origin
  run hub create --copy --browse
  assert_success
  assert_equals "$(copied)" https://github.com/mislav/work
  assert_equals "$(opened | tail -n 1)" https://github.com/mislav/work
}

@test "hub create exits with the browser's status when it fails" {
  make_repo work
  HUB_TEST_BROWSER_STATUS=3 run hub create -o
  assert_status 3
  assert_equals "$(opened)" https://github.com/mislav/work
}

@test "hub create exits with the clipboard's status when it fails" {
  make_repo work
  HUB_TEST_CLIPBOARD_STATUS=4 run hub create -c
  assert_status 4
  assert_gh_called 'repo create github.com/mislav/work *'
}

@test "hub create -o still opens the browser when -c finds no clipboard tool" {
  make_repo work
  local bin=$HUB_TEST_TMP/noclip dir
  local -a dirs
  mkdir "$bin"
  IFS=: read -ra dirs <<<"$PATH"
  for dir in "${dirs[@]}"; do
    if [[ -d $dir ]]; then ln -s "$dir"/* "$bin"/ 2>/dev/null || true; fi
  done
  rm -f "$bin/pbcopy" "$bin/wl-copy" "$bin/xclip"
  PATH=$bin run hub create -c -o
  assert_status 1
  assert_output_contains 'hub create: no clipboard tool found'
  assert_equals "$(opened)" https://github.com/mislav/work
}

@test "hub create stops when gh fails, before the remote, the push and the browser" {
  git init -q --bare "$(server_dir mislav/work)"
  make_repo work
  stub_gh 'repo create *' 'GraphQL: Name already exists on this account' 1
  run hub create --push -o
  assert_status 1
  assert_output_contains 'Name already exists'
  assert_equals "$(server_branches mislav/work)" ''
  assert_equals "$(git remote)" ''
  run test -e "$HUB_TEST_TMP/browser.log"
  assert_failure
}

@test "hub create refuses bad names and remotes before asking gh anything" {
  make_repo work
  local forms='NAME, OWNER/NAME, HOST/OWNER/NAME or a repository URL'
  run hub create 'my repo'
  assert_status 1
  assert_output_equals "hub create: not a repository: my\\ repo (use $forms)"
  run hub create .git
  assert_status 1
  assert_output_equals "hub create: not a repository: .git (use $forms)"
  run hub create ''
  assert_status 1
  assert_output_equals "hub create: not a repository: '' (use $forms)"
  run hub create a/b/c/d
  assert_status 1
  assert_output_equals "hub create: not a repository: a/b/c/d (use $forms)"
  local owner
  for owner in .. . - -x .x 'a$b'; do
    run hub create -- "$owner/tools"
    assert_status 1
    assert_output_equals "hub create: not a repository: $owner/tools (use $forms)"
  done
  run hub create myorg/..
  assert_status 1
  assert_output_equals "hub create: not a repository: myorg/.. (use $forms)"
  run hub create --remote-name ''
  assert_status 1
  assert_output_equals "hub create: not a remote name: ''"
  run hub create --remote-name -x
  assert_status 1
  assert_output_equals 'hub create: not a remote name: -x'
  run hub create --remote-name 'a b'
  assert_status 1
  assert_output_equals 'hub create: not a remote name: a\ b'
  git remote add origin https://example.com/x.git
  run hub create
  assert_status 1
  assert_output_equals \
    'hub create: remote already exists: origin (name another with --remote-name NAME)'
  assert_gh_not_called
}

@test "hub create keeps a remote that points at the new repository, as hub init -g adds it" {
  git init -q --bare "$(server_dir mislav/dotfiles)"
  make_repo work origin=https://github.com/mislav/dotfiles.git
  run hub create --push
  assert_success
  assert_gh_called 'repo create github.com/mislav/dotfiles --private'
  assert_equals "$(git remote -v | wc -l | tr -d ' ')" 2
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/dotfiles.git
  assert_equals "$(server_ref mislav/dotfiles main)" "$(tip main)"
  assert_equals "$(git config branch.main.remote)" origin
}

@test "hub create matches the kept remote by host, owner and name, whatever their case" {
  make_repo dotfiles origin=git@github.com:Mislav/DotFiles.git
  run hub --noop create --public
  assert_success
  assert_output_equals 'gh repo create github.com/mislav/DotFiles --public'
  run hub --noop create Mislav/dotfiles
  assert_success
  assert_output_equals 'gh repo create github.com/Mislav/dotfiles --private'
  git remote add mine https://github.com/myorg/tools.git
  run hub --noop create --remote-name mine myorg/tools
  assert_success
  assert_output_equals 'gh repo create github.com/myorg/tools --private'
}

@test "hub create refuses a remote of that name that points at another repository" {
  local taken='hub create: remote already exists: origin (name another with --remote-name NAME)'
  make_repo dotfiles origin=https://github.com/mislav/other.git
  run hub create dotfiles
  assert_status 1
  assert_output_equals "$taken"
  assert_gh_not_called
  git remote set-url origin https://github.com/octo/dotfiles.git
  run hub create
  assert_status 1
  assert_output_equals "$taken"
  run hub create myorg/dotfiles
  assert_status 1
  assert_output_equals "$taken"
  git remote set-url origin https://ghe.example.com/mislav/dotfiles.git
  run hub create mislav/dotfiles
  assert_status 1
  assert_output_equals "$taken"
  run gh_calls
  assert_output_lacks 'repo create'
}

@test "hub create keeps a remote only when it is on the host the repository goes to" {
  local taken='hub create: remote already exists: origin (name another with --remote-name NAME)'
  two_hosts
  make_repo dotfiles origin=https://github.com/mislav/dotfiles.git
  GH_HOST=ghe.example.com run hub create
  assert_status 1
  assert_output_equals "$taken"
  run hub create ghe.example.com/mislav/dotfiles
  assert_status 1
  assert_output_equals "$taken"
  git remote set-url origin https://ghe.example.com/mislav/dotfiles.git
  run hub create
  assert_status 1
  assert_output_equals "$taken"
  run gh_calls
  assert_output_lacks 'repo create'
}

@test "hub create --push does not push through a kept remote that pushes elsewhere" {
  git init -q --bare "$(server_dir mislav/dotfiles)"
  git init -q --bare "$(server_dir other/place)"
  make_repo dotfiles origin=https://github.com/mislav/dotfiles.git
  git config remote.origin.pushurl https://github.com/other/place.git
  run hub create --push
  assert_status 1
  assert_output_equals \
    'hub create: remote already exists: origin (name another with --remote-name NAME)'
  assert_equals "$(server_ref other/place main)" ''
  run gh_calls
  assert_output_lacks 'repo create'
}

@test "hub create checks a remote name before gh creates, also one it would keep or nest" {
  make_repo dotfiles upstream=https://example.com/up.git
  # git remote add refuses such a name; git config does not.
  git config remote.-x.url https://github.com/mislav/dotfiles.git
  run hub create --remote-name=-x --push
  assert_status 1
  assert_output_equals 'hub create: not a remote name: -x'
  run hub create --remote-name upstream/mine
  assert_status 1
  assert_output_contains 'remote upstream is in the way of the name upstream/mine'
  run gh_calls
  assert_output_lacks 'repo create'
}

@test "hub create adds the remote for a repository that exists already, and creates nothing" {
  git init -q --bare "$(server_dir mislav/dotfiles)"
  make_repo dotfiles
  stub_view mislav/dotfiles 'mislav/dotfiles PUBLIC'
  run hub create --public --push
  assert_success
  assert_line_equals 0 'existing repository: mislav/dotfiles'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/dotfiles.git
  assert_equals "$(server_ref mislav/dotfiles main)" "$(tip main)"
  run gh_calls
  assert_output_lacks 'repo create'
  git remote remove origin
  # GitHub ignores case, and answers with the repository's own spelling.
  stub_view Mislav/DotFiles 'mislav/dotfiles PUBLIC'
  run hub --noop create --public Mislav/DotFiles -d 'My dotfiles'
  assert_success
  assert_output_equals 'existing repository: mislav/dotfiles
git remote add -f -- origin https://github.com/Mislav/DotFiles.git'
}

@test "hub create fetches the branches of a repository that exists already" {
  serve_github mislav/notes
  git -C "$(server_dir mislav/notes)" branch -q stable main
  make_repo notes
  stub_view mislav/notes 'mislav/notes PRIVATE'
  run hub create
  assert_success
  assert_line_equals 0 'existing repository: mislav/notes'
  assert_equals "$(git rev-parse refs/remotes/origin/stable)" "$(server_ref mislav/notes stable)"
  # A remote that is there already is kept as it is: nothing is added, and nothing fetched.
  git update-ref -d refs/remotes/origin/stable
  run hub create
  assert_success
  assert_output_equals 'existing repository: mislav/notes'
  run git rev-parse --verify --quiet refs/remotes/origin/stable
  assert_failure
  # A new repository has nothing to fetch.
  cd "$HUB_TEST_TMP"
  make_repo fresh
  run hub --noop create
  assert_success
  assert_output_equals 'gh repo create github.com/mislav/fresh --private
git remote add -- origin https://github.com/mislav/fresh.git'
}

@test "hub create refuses a visibility that the existing repository does not have" {
  make_repo dotfiles
  stub_view mislav/dotfiles 'mislav/dotfiles PUBLIC'
  local refusal='hub create: mislav/dotfiles exists already and is public'
  refusal+=' (use --public to take it as it is)'
  local opt
  # Without an option the repository would have been private, as with -p.
  for opt in --private -p --internal ''; do
    run hub create --push ${opt:+"$opt"}
    assert_status 1
    assert_output_equals "$refusal"
  done
  assert_equals "$(git remote)" ''
  git init -q --bare "$(server_dir mislav/dotfiles)"
  run hub create --public
  assert_success
  assert_equals "$(git remote)" origin
  stub_view mislav/dotfiles 'mislav/dotfiles INTERNAL'
  git remote remove origin
  run hub create --internal
  assert_success
  run gh_calls
  assert_output_lacks 'repo create'
}

@test "hub create creates the repository when GitHub answers for another one, as after a rename" {
  make_repo dotfiles
  stub_view mislav/dotfiles 'mislav/dots PRIVATE'
  run hub create
  assert_success
  assert_output_lacks 'existing repository'
  assert_gh_called 'repo create github.com/mislav/dotfiles --private'
  assert_equals "$(git remote get-url origin)" https://github.com/mislav/dotfiles.git
}

@test "hub create names an invalid GH_HOST once, whatever the operand" {
  make_repo work
  local arg
  for arg in '' tools myorg/tools; do
    # shellcheck disable=SC2086  # an empty arg is no argument
    GH_HOST='a b' run hub create $arg
    assert_status 1
    assert_output_equals 'hub create: not a host name: a\ b'
  done
  assert_gh_not_called
}

@test "hub create without gh on PATH says so before any other check" {
  make_repo work
  local needs='hub create: this command needs the GitHub CLI, gh (https://cli.github.com)'
  git remote add origin https://example.com/x.git
  PATH=$(no_gh_path) run hub create
  assert_status 1
  assert_output_equals "$needs"
  PATH=$(no_gh_path) run hub create --remote-name x myorg/tools
  assert_status 1
  assert_output_equals "$needs"
  assert_equals "$(git remote)" origin
}

@test "hub create refuses unknown options, gh's own options and extra arguments" {
  make_repo work
  local word usage='usage: hub create [-p | --public | --internal] [-d DESCRIPTION]'
  usage+=' [-h HOMEPAGE]'
  for word in --clone -r --source=. --template=x -y --push=1; do
    run hub create "$word"
    assert_status 1
    assert_line_equals 0 "hub create: unknown option: $word"
    assert_line_equals 1 "$usage"
  done
  run hub create one two
  assert_status 1
  assert_line_equals 0 'hub create: unexpected argument: two'
  run hub create -d
  assert_status 1
  assert_line_equals 0 'hub create: -d needs a value'
  run hub create --remote-name
  assert_status 1
  assert_line_equals 0 'hub create: --remote-name needs a value'
  run hub create -h
  assert_status 1
  assert_line_equals 0 'hub create: -h needs a value'
  assert_gh_not_called
}

@test "hub create stops when your login is unknown" {
  make_repo work
  stub_gh 'config get user -h github.com' '' 1
  stub_gh 'api --hostname github.com user --jq .login' '' 1
  run hub create
  assert_status 1
  local login='could not determine your GitHub login for github.com'
  assert_output_equals "hub create: $login (run: gh auth login -h github.com)"
  run hub create myorg/tools
  assert_success
  assert_gh_called 'repo create github.com/myorg/tools *'
  assert_equals "$(git remote get-url origin)" https://github.com/myorg/tools.git
}

@test "hub create refuses a bare repository and a directory outside a repository" {
  git init -q --bare bare.git
  cd bare.git
  run hub create
  assert_status 1
  assert_output_equals 'hub create: not inside a work tree'
  cd objects
  run hub create
  assert_status 1
  assert_output_equals 'hub create: not inside a work tree'
  cd "$HUB_TEST_TMP"
  make_repo work
  cd .git
  run hub create
  assert_status 1
  assert_output_equals 'hub create: not inside a work tree'
  mkdir "$HUB_TEST_TMP/none"
  cd "$HUB_TEST_TMP/none"
  run hub create
  assert_status 1
  assert_output_contains 'fatal: not a git repository'
  assert_gh_not_called
}

@test "hub create --help prints its manual" {
  make_repo work
  run hub create --help
  assert_success
  assert_manual create
  assert_output_contains 'Make it readable by every member of the enterprise.'
  assert_output_lacks 'organization only'
  assert_gh_not_called
}
