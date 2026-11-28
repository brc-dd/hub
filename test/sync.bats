#!/usr/bin/env bats
# hub sync: fetch the remotes, then fast-forward or delete local branches to match them.

load test_helper

warning='hub sync: warning:'

# server_commit [HOST/]OWNER/REPO BRANCH MSG [FILE TEXT] : a commit on the served BRANCH (started
# from main when missing), whose tree holds only FILE with TEXT when given; prints its id.
server_commit() {
  local dir parent tree blob commit
  dir=$(server_dir "$1")
  parent=$(git -C "$dir" rev-parse --verify --quiet "refs/heads/$2") \
    || parent=$(git -C "$dir" rev-parse refs/heads/main) || return 1
  tree=$(git -C "$dir" rev-parse "$parent^{tree}") || return 1
  if [[ -n ${4-} ]]; then
    blob=$(printf '%s\n' "$5" | git -C "$dir" hash-object -w --stdin) || return 1
    tree=$(printf '100644 blob %s\t%s\n' "$blob" "$4" | git -C "$dir" mktree) || return 1
  fi
  commit=$(git -C "$dir" commit-tree -p "$parent" -m "$3" "$tree") || return 1
  git -C "$dir" update-ref "refs/heads/$2" "$commit" && printf '%s\n' "$commit"
}

# server_merge_and_delete [HOST/]OWNER/REPO BRANCH : main fast-forwarded to BRANCH, BRANCH deleted.
server_merge_and_delete() {
  local dir
  dir=$(server_dir "$1")
  git -C "$dir" update-ref refs/heads/main "refs/heads/$2" || return 1
  git -C "$dir" update-ref -d "refs/heads/$2"
}

# pushed_branch NAME : a local branch NAME with one commit on main, pushed with -u; HEAD stays.
pushed_branch() {
  git branch -q "$1" refs/heads/main || return 1
  commit_on "$1" "work on $1" || return 1
  git push -q -u origin "refs/heads/$1:refs/heads/$1" 2>/dev/null
}

# short COMMIT : the abbreviation git prints for COMMIT.
short() { git rev-parse --short "$1"; }

@test "hub sync fast-forwards branches behind their upstream, the current branch last" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  was_main=$(tip main) was_feature=$(tip feature)
  main=$(server_commit mislav/dotfiles main 'new on main' README 'hello')
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  run hub sync
  assert_success
  assert_line_equals 0 "Updated branch feature (was $(short "$was_feature"))."
  assert_line_equals 1 "Updated branch main (was $(short "$was_main"))."
  assert_equals "${#lines[@]}" 2
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/main
  assert_equals "$(git status --porcelain)" ''
  assert_equals "$(<README)" hello
  assert_gh_not_called
}

@test "hub sync prunes and updates the remote-tracking branches of the remote" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch old
  git branch -q --unset-upstream old
  was=$(tip old)
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/old
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "$(git rev-parse --verify --quiet refs/remotes/origin/old)" ''
  assert_equals "$(git rev-parse refs/remotes/origin/main)" "$main"
  assert_equals "$(tip old)" "$was"
}

@test "hub sync warns about branches ahead of or diverged from their upstream and keeps them" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch ahead
  pushed_branch diverged
  commit_on ahead 'local work'
  commit_on diverged 'local work'
  server_commit mislav/dotfiles diverged 'remote work' >/dev/null
  was_ahead=$(tip ahead) was_diverged=$(tip diverged)
  run hub sync
  assert_success
  assert_output_equals "$warning ahead seems to contain unpushed commits
$warning diverged seems to contain unpushed commits"
  assert_equals "$(tip ahead)" "$was_ahead"
  assert_equals "$(tip diverged)" "$was_diverged"
}

@test "hub sync names the local upstream a branch is ahead of, not unpushed commits" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch ahead
  commit_on ahead 'local work'
  git branch -q -t topic refs/heads/main
  commit_on topic 'work on topic'
  git push -q origin refs/heads/topic:refs/heads/topic 2>/dev/null
  was_ahead=$(tip ahead) was_topic=$(tip topic)
  run hub sync
  assert_success
  assert_output_equals "$warning ahead seems to contain unpushed commits
$warning topic is ahead of main"
  assert_equals "$(tip ahead)" "$was_ahead"
  assert_equals "$(tip topic)" "$was_topic"
}

@test "hub sync deletes a branch that was merged and deleted on the remote, with its config" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  pushed_branch topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch topic (was $(short "$was"))."
  assert_line_equals 1 "Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip topic)" ''
  assert_equals "$(git config --get-regexp '^branch\.topic\.')" ''
  assert_equals "$(tip main)" "$was"
}

# merged_prs REPO BRANCH [OID...] : gh answers that REPO merged pull requests from BRANCH at OIDs.
merged_prs() {
  local repo=$1 branch=$2
  shift 2
  stub_gh "pr list --repo github.com/$repo --head $branch --state merged --limit 100 \
--json headRefOid --jq .[].headRefOid" "$(printf '%s\n' "$@")"
}

# squashed_topic : a clone of mislav/dotfiles whose pushed branch topic was squashed into main
# and deleted on the server; was is topic's tip.
squashed_topic() {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch topic
  was=$(tip topic)
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/topic
  server_commit mislav/dotfiles main 'Squashed topic' >/dev/null
}

@test "hub sync keeps a branch deleted on the remote that no pull request merged" {
  squashed_topic
  merged_prs mislav/dotfiles topic
  run hub sync
  assert_success
  assert_line_equals 0 \
    "$warning topic was deleted on origin, but is not merged into origin/main"
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(git config branch.topic.remote)" origin
}

@test "hub sync deletes a squash-merged branch whose pull request was merged at its tip" {
  squashed_topic
  was_main=$(tip main)
  merged_prs mislav/dotfiles topic "$was"
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch topic (was $(short "$was"))."
  assert_line_equals 1 "Updated branch main (was $(short "$was_main"))."
  assert_equals "${#lines[@]}" 2
  assert_equals "$(tip topic)" ''
  assert_equals "$(git config --get-regexp '^branch\.topic\.')" ''
}

@test "hub sync asks gh about the branch's name on the remote, whatever the fetch refspec" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/heads/*'
  git fetch -q origin
  git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/heads/main
  git branch -q topic refs/heads/main && commit_on topic work
  git push -q -u origin refs/heads/topic:refs/heads/topic
  was=$(tip topic)
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/topic
  merged_prs mislav/dotfiles topic "$was"
  run hub sync
  assert_success
  assert_output_contains "Deleted branch topic (was $(short "$was"))."
  assert_equals "$(tip topic)" ''
}

@test "hub sync finds the merged pull request among others from a branch of that name" {
  squashed_topic
  merged_prs mislav/dotfiles topic 1111111111111111111111111111111111111111 "$was" \
    2222222222222222222222222222222222222222
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch topic (was $(short "$was"))."
  assert_equals "$(tip topic)" ''
}

@test "hub sync keeps a squash-merged branch that has commits past the pull request's head" {
  squashed_topic
  merged_prs mislav/dotfiles topic "$was"
  commit_on topic 'one more thing'
  now=$(tip topic)
  run hub sync
  assert_success
  assert_line_equals 0 \
    "$warning topic was deleted on origin, but is not merged into origin/main"
  assert_equals "$(tip topic)" "$now"
}

@test "hub sync switches away from a squash-merged current branch before deleting it" {
  squashed_topic
  git switch -q topic
  merged_prs mislav/dotfiles topic "$was"
  run hub sync
  assert_success
  assert_output_contains "Deleted branch topic (was $(short "$was"))."
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/main
  assert_equals "$(tip topic)" ''
}

@test "hub sync keeps a squash-merged branch when gh fails or is missing" {
  squashed_topic
  stub_gh 'pr list *' '' 1
  run hub sync
  assert_success
  assert_line_equals 0 \
    "$warning topic was deleted on origin, but is not merged into origin/main"
  assert_equals "$(tip topic)" "$was"
  PATH=$(no_gh_path) run hub sync
  assert_success
  assert_output_equals "$warning topic was deleted on origin, but is not merged into origin/main"
  assert_equals "$(tip topic)" "$was"
}

@test "hub sync asks the project for the merged pull request of a branch pushed to a fork" {
  serve_github dotcom/dotfiles mislav/dotfiles
  clone_served mislav/dotfiles
  git remote add upstream https://github.com/dotcom/dotfiles.git
  git fetch -q upstream
  pushed_branch topic
  was=$(tip topic)
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/topic
  server_commit dotcom/dotfiles main 'Squashed topic' >/dev/null
  merged_prs dotcom/dotfiles topic "$was"
  run hub sync
  assert_success
  assert_output_contains "Deleted branch topic (was $(short "$was"))."
  assert_equals "$(tip topic)" ''
  assert_gh_called 'pr list --repo github.com/dotcom/dotfiles --head topic *'
}

@test "hub sync asks about the upstream branch's name when the local branch has another" {
  squashed_topic
  git branch -q -m topic mine
  merged_prs mislav/dotfiles topic "$was"
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch mine (was $(short "$was"))."
  assert_equals "$(tip mine)" ''
}

@test "hub sync does not ask gh about a branch deleted on a remote that is not on GitHub" {
  serve_github git.example.com/team/app
  git clone -q https://git.example.com/team/app.git app && cd app
  pushed_branch topic
  was=$(tip topic)
  git -C "$(server_dir git.example.com/team/app)" update-ref -d refs/heads/topic
  run hub sync origin
  assert_success
  assert_output_equals "$warning topic was deleted on origin, but is not merged into origin/main"
  assert_equals "$(tip topic)" "$was"
  assert_gh_not_called
}

@test "hub --noop sync prints the deletion of a squash-merged branch and keeps it" {
  squashed_topic
  merged_prs mislav/dotfiles topic "$was"
  # --noop prints the fetch instead of running it: the branch is gone only once it was pruned.
  git fetch -q --prune origin
  run hub --noop sync
  assert_success
  assert_output_contains 'git branch -D -- topic'
  assert_equals "$(tip topic)" "$was"
}

@test "hub sync switches away from the current branch before deleting it" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  pushed_branch topic
  git switch -q topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync
  assert_success
  assert_line_equals 0 "Updated branch main (was $(short "$was_main"))."
  assert_line_equals 1 "Deleted branch topic (was $(short "$was"))."
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/main
  assert_equals "$(tip main)" "$was"
  assert_equals "$(tip topic)" ''
}

@test "hub sync fast-forwards the default branch it switched to when it tracks a local branch" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git branch -q -t base refs/remotes/origin/main
  git branch -q --set-upstream-to=base main
  was_main=$(tip main)
  pushed_branch topic
  git switch -q topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  main=$(server_commit mislav/dotfiles main 'after merge' README hello)
  run hub sync
  assert_success
  assert_output_equals "Updated branch base (was $(short "$was_main")).
Deleted branch topic (was $(short "$was")).
Updated branch main (was $(short "$was_main"))."
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/main
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip base)" "$main"
  assert_equals "$(tip topic)" ''
  assert_equals "$(git status --porcelain)" ''
  assert_equals "$(<README)" hello
}

@test "hub sync keeps the current branch when the default branch is not a local branch" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch topic
  git switch -q topic
  git branch -q -D main
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync
  assert_success
  assert_output_equals \
    "$warning topic is merged and deleted on origin (switch to another branch to delete it)"
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/topic
  assert_equals "$(tip topic)" "$was"
}

@test "hub sync asks gh for the default branch when refs/remotes/REMOTE/HEAD is missing" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git remote set-head origin -d
  git config remote.origin.followRemoteHEAD never
  pushed_branch topic
  server_merge_and_delete mislav/dotfiles topic
  stub_gh 'repo view github.com/mislav/dotfiles --json defaultBranchRef *' main
  run hub sync
  assert_success
  assert_equals "$(tip topic)" ''
  assert_gh_called \
    'repo view github.com/mislav/dotfiles --json defaultBranchRef --jq .defaultBranchRef.name'
}

@test "hub sync deletes nothing when the default branch is not known, and updates the rest" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git remote set-head origin -d
  git config remote.origin.followRemoteHEAD never
  pushed_branch topic
  pushed_branch feature
  was=$(tip topic) was_feature=$(tip feature)
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/topic
  stub_gh 'repo view *' '' 1
  run hub sync
  assert_success
  assert_output_contains "Updated branch feature (was $(short "$was_feature"))."
  assert_output_contains "$warning topic was deleted on origin, but the default branch of \
origin is not known; leaving it alone"
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(tip feature)" "$feature"
}

@test "hub sync leaves the default branch alone when it was deleted on the remote" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git config remote.origin.followRemoteHEAD never
  was=$(tip main)
  server_commit mislav/dotfiles trunk 'trunk' >/dev/null
  git -C "$(server_dir mislav/dotfiles)" symbolic-ref HEAD refs/heads/trunk
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/main
  stub_gh 'repo view github.com/mislav/dotfiles --json defaultBranchRef *' main
  run hub sync
  assert_success
  assert_output_equals "$warning main was deleted on origin, but it is the default branch of \
origin; leaving it alone"
  assert_equals "$(tip main)" "$was"
}

@test "hub sync in a fork's clone updates the default branch from upstream and fetches the fork" {
  serve_github octo/dotfiles mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  git remote add upstream https://github.com/octo/dotfiles.git
  pushed_branch topic
  was=$(tip topic)
  git -C "$(server_dir mislav/dotfiles)" update-ref -d refs/heads/topic
  git push -q https://github.com/octo/dotfiles.git refs/heads/topic:refs/heads/main 2>/dev/null
  run hub sync
  assert_success
  assert_output_equals "Deleted branch topic (was $(short "$was")).
Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip main)" "$was"
  assert_equals "$(git config branch.main.remote)" origin
  assert_equals "$(git rev-parse --verify --quiet refs/remotes/origin/topic)" ''
  assert_gh_not_called
}

@test "hub sync in a fork's clone says nothing once main matches upstream's" {
  serve_github octo/dotfiles mislav/dotfiles
  clone_served mislav/dotfiles
  git remote add upstream https://github.com/octo/dotfiles.git
  was=$(tip main)
  main=$(server_commit octo/dotfiles main 'new upstream')
  run hub sync
  assert_success
  assert_output_equals "Updated branch main (was $(short "$was"))."
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip main)" "$main"
}

@test "hub sync in a fork's clone warns about commits on main that upstream lacks" {
  serve_github octo/dotfiles mislav/dotfiles
  clone_served mislav/dotfiles
  git remote add upstream https://github.com/octo/dotfiles.git
  commit_on main 'mine'
  was=$(tip main)
  run hub sync
  assert_success
  assert_output_equals "$warning main seems to contain unpushed commits"
  assert_equals "$(tip main)" "$was"
}

@test "hub sync REMOTE syncs that remote and the remotes its branches track, nothing else" {
  serve_github octo/dotfiles mislav/dotfiles jane/dotfiles
  clone_served mislav/dotfiles
  git remote add upstream https://github.com/octo/dotfiles.git
  git remote add jane https://github.com/jane/dotfiles.git
  was=$(tip main)
  server_commit octo/dotfiles theirs 'theirs' >/dev/null
  git fetch -q upstream
  git branch -q -t theirs refs/remotes/upstream/theirs
  was_theirs=$(tip theirs)
  theirs=$(server_commit octo/dotfiles theirs 'new on theirs')
  server_commit octo/dotfiles main 'new upstream' >/dev/null
  server_commit jane/dotfiles main 'new on jane' >/dev/null
  main=$(server_commit mislav/dotfiles main 'new on the fork')
  run hub sync origin
  assert_success
  assert_output_equals "Updated branch theirs (was $(short "$was_theirs")).
Updated branch main (was $(short "$was"))."
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip theirs)" "$theirs"
  assert_equals "$(git for-each-ref --format='%(refname)' refs/remotes/jane)" ''
}

@test "hub sync fetches each remote once" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  run hub --noop sync
  assert_success
  assert_output_equals 'git fetch --prune --quiet -- origin'
}

@test "hub sync goes on past a branch checked out in another work tree and exits 1" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch busy
  pushed_branch feature
  git worktree add -q ../busy busy
  was=$(tip busy) was_feature=$(tip feature)
  server_commit mislav/dotfiles busy 'new on busy' busy new >/dev/null
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  run hub sync
  assert_status 1
  assert_output_contains "$warning busy is checked out in another work tree; leaving it alone"
  assert_output_contains "Updated branch feature (was $(short "$was_feature"))."
  assert_equals "$(tip busy)" "$was"
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(git -C ../busy status --porcelain)" ''
}

@test "hub sync does not fetch into a branch checked out in another work tree" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch busy
  pushed_branch feature
  git worktree add -q ../busy busy
  server_commit mislav/dotfiles busy 'new on busy' >/dev/null
  server_commit mislav/dotfiles feature 'new on feature' >/dev/null
  git fetch -q origin
  run hub --noop sync
  assert_status 1
  assert_output_contains "$warning busy is checked out in another work tree; leaving it alone"
  assert_output_contains "git fetch --quiet --no-recurse-submodules \
$(git rev-parse --absolute-git-dir) refs/remotes/origin/feature:refs/heads/feature"
  assert_output_lacks 'refs/heads/busy'
}

@test "hub sync fast-forwards other branches in a repository whose git directory is elsewhere" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  git switch -q feature
  gd=$HUB_TEST_TMP/gd.git
  git init -q --separate-git-dir="$gd"
  was=$(tip main)
  rm .git
  main=$(server_commit mislav/dotfiles main 'new on main')
  GIT_DIR=$gd GIT_WORK_TREE=$PWD run hub sync
  assert_success
  assert_output_equals "Updated branch main (was $(git --git-dir="$gd" rev-parse --short "$was"))."
  assert_equals "$(git --git-dir="$gd" rev-parse refs/heads/main)" "$main"
  assert_equals "$(git --git-dir="$gd" symbolic-ref HEAD)" refs/heads/feature
  # A repository in the work tree whose origin/main went elsewhere is not read.
  cp -R "$gd" .git
  git update-ref refs/remotes/origin/main "$(git commit-tree -p "$main" -m stray "$main^{tree}")"
  main=$(server_commit mislav/dotfiles main 'newer on main')
  run hub --git-dir="$gd" --work-tree=. sync
  assert_success
  assert_equals "$(git --git-dir="$gd" rev-parse refs/heads/main)" "$main"
}

@test "hub sync fast-forwards other branches when protocol.file.allow is never" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  was=$(tip feature)
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  git config --global protocol.file.allow never
  # The control: git itself refuses a fetch from a local path.
  run git fetch --quiet "$(git rev-parse --absolute-git-dir)" refs/heads/main:refs/heads/copy
  assert_status 128
  assert_output_contains "transport 'file' not allowed"
  run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was"))."
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(git rev-parse refs/remotes/origin/feature)" "$feature"
  assert_equals "$(git config --get protocol.file.allow)" never
}

@test "hub sync fast-forwards other branches when GIT_ALLOW_PROTOCOL leaves out file" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  was=$(tip feature)
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  # The https stub is git's https transport, which the list allows; file is not in it.
  export GIT_ALLOW_PROTOCOL=https:ssh
  run git fetch --quiet "$(git rev-parse --absolute-git-dir)" refs/heads/main:refs/heads/copy
  assert_status 128
  assert_output_contains "transport 'file' not allowed"
  run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was"))."
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(git rev-parse refs/remotes/origin/feature)" "$feature"
}

@test "hub sync fetches submodules with the remote, not again for other branches" {
  serve_github mislav/dotfiles mislav/vendor
  clone_served mislav/dotfiles
  git submodule add -q https://github.com/mislav/vendor.git vendor 2>/dev/null
  git commit -q -m 'add vendor'
  git push -q origin refs/heads/main
  pushed_branch feature
  was=$(tip feature)
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  vendor=$(server_commit mislav/vendor main 'new in vendor')
  git config fetch.recurseSubmodules yes
  run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was"))."
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(git -C vendor rev-parse refs/remotes/origin/main)" "$vendor"
}

@test "hub sync exits 1 when a merged branch cannot be deleted" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch topic
  git worktree add -q ../topic topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync
  assert_status 1
  assert_output_contains "cannot delete branch 'topic' used by worktree at"
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(tip main)" "$was"
}

@test "hub sync leaves the current branch when local changes are in the way and exits 1" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was=$(tip main)
  server_commit mislav/dotfiles main 'add README' README theirs >/dev/null
  printf 'mine\n' >README
  run hub sync
  assert_status 1
  assert_line_equals 0 \
    'error: The following untracked working tree files would be overwritten by merge:'
  assert_line_equals 1 $'\tREADME'
  assert_equals "$(tip main)" "$was"
  assert_equals "$(<README)" mine
}

@test "hub sync fast-forwards the current branch even when its merge options say --squash" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git config branch.main.mergeOptions --squash
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "$(tip main)" "$main"
  assert_equals "$(git rev-parse HEAD)" "$main"
  assert_equals "$(ls .git/SQUASH_MSG 2>/dev/null)" ''
}

@test "hub sync on a detached HEAD updates the branches and leaves HEAD alone" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was=$(tip main)
  git switch -q --detach
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_output_equals "Updated branch main (was $(short "$was"))."
  assert_equals "$(tip main)" "$main"
  assert_equals "$(git rev-parse HEAD)" "$was"
  assert_equals "$(git symbolic-ref --quiet HEAD)" ''
}

@test "hub sync skips symbolic refs" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git symbolic-ref refs/heads/alias refs/heads/main
  git config branch.alias.remote origin
  git config branch.alias.merge refs/heads/main
  was_main=$(tip main)
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_output_equals "Updated branch main (was $(short "$was_main"))."
  assert_equals "$(git symbolic-ref refs/heads/alias)" refs/heads/main
  assert_equals "$(tip main)" "$main"
}

@test "hub sync moves a branch without an upstream that is behind the remote's branch of its name" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  git branch -q --unset-upstream feature
  was=$(tip feature)
  there=$(server_commit mislav/dotfiles feature 'new on feature')
  run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was"))."
  assert_equals "$(tip feature)" "$there"
  # hub sets no upstream for it.
  run git config branch.feature.remote
  assert_failure
  run hub sync
  assert_success
  assert_output_equals ''
  # The current branch moves with its work tree.
  git switch -q feature
  was=$(tip feature)
  there=$(server_commit mislav/dotfiles feature 'more on feature' notes.txt 'a note')
  run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was"))."
  assert_equals "$(tip feature)" "$there"
  assert_equals "$(<notes.txt)" 'a note'
}

@test "hub sync keeps a branch without an upstream that has commits of its own" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  git branch -q --unset-upstream feature
  git branch -q local-only refs/heads/main && commit_on local-only 'never pushed'
  commit_on feature 'local work'
  was=$(tip feature)
  run hub sync
  assert_success
  assert_output_equals "$warning feature seems to contain unpushed commits"
  assert_equals "$(tip feature)" "$was"
  # Diverged is no different.
  server_commit mislav/dotfiles feature 'new on feature' >/dev/null
  run hub sync
  assert_success
  assert_output_equals "$warning feature seems to contain unpushed commits"
  assert_equals "$(tip feature)" "$was"
}

# fork_pull_branch : a clone of octocat/dotfiles with the local branch fix as gh pr checkout
# leaves it for a pull request from alice's fork: it pulls from the fork's URL. The project has
# a branch of the same name, one commit ahead. Sets alice, the pull request's head.
fork_pull_branch() {
  serve_github octocat/dotfiles alice/dotfiles
  clone_served octocat/dotfiles
  alice=$(server_commit alice/dotfiles fix 'alice: fix the bug')
  git -C "$(server_dir octocat/dotfiles)" fetch -q "$(server_dir alice/dotfiles)" fix:fix
  server_commit octocat/dotfiles fix 'maintainer: more on fix' >/dev/null
  git fetch -q https://github.com/alice/dotfiles.git fix:fix
  git config branch.fix.remote https://github.com/alice/dotfiles.git
  git config branch.fix.merge refs/heads/fix
  git config branch.fix.pushRemote https://github.com/alice/dotfiles.git
}

@test "hub sync leaves a branch alone that pulls from a URL, as gh pr checkout sets it up" {
  fork_pull_branch
  # The project's branch of that name is ahead: it is no stand-in for the fork's branch.
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip fix)" "$alice"
  # Next to an unrelated branch of that name, the pull request's branch is not unpushed.
  git -C "$(server_dir octocat/dotfiles)" update-ref -d refs/heads/fix
  server_commit octocat/dotfiles fix 'an unrelated branch of that name' >/dev/null
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip fix)" "$alice"
}

@test "hub sync leaves a branch alone that pulls from a ref outside the remote's refspec" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  git config branch.feature.merge refs/pull/7/head
  was=$(tip feature)
  server_commit mislav/dotfiles feature 'new on feature' >/dev/null
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip feature)" "$was"
}

@test "hub sync still moves a branch that has branch.NAME.merge alone, which is no upstream" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch topic
  git branch -q --unset-upstream topic
  git config branch.topic.merge refs/heads/topic
  run git rev-parse --abbrev-ref 'topic@{upstream}'
  assert_failure
  there=$(server_commit mislav/dotfiles topic 'new on topic')
  run hub sync
  assert_success
  assert_equals "$(tip topic)" "$there"
}

@test "hub sync exits 1 when a branch without an upstream is checked out in another work tree" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch feature
  git branch -q --unset-upstream feature
  server_commit mislav/dotfiles feature 'new on feature' >/dev/null
  git worktree add -q ../elsewhere feature
  was=$(tip feature)
  run hub sync
  assert_status 1
  assert_output_contains 'feature is checked out in another work tree; leaving it alone'
  assert_equals "$(tip feature)" "$was"
}

@test "hub sync updates the default branch from the remote even without an upstream" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git switch -q -c work
  git branch -q --unset-upstream main
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "$(tip main)" "$main"
}

@test "hub sync fails with git's status when the remote cannot be fetched" {
  make_repo work origin=https://github.com/mislav/missing.git
  was=$(tip main)
  run hub sync
  assert_status 128
  assert_output_contains 'nothing is served at https://github.com/mislav/missing.git'
  assert_equals "$(tip main)" "$was"
}

@test "hub sync goes on when another tracked remote cannot be fetched, and exits 1" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  git remote add dead https://github.com/nobody/dotfiles.git
  git branch -q stale refs/heads/main
  git config branch.stale.remote dead
  git config branch.stale.merge refs/heads/stale
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_status 1
  assert_output_contains 'nothing is served at https://github.com/nobody/dotfiles.git'
  assert_output_contains "Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip stale)" "$was_main"
}

@test "hub sync with a remote that is not on GitHub reads its default branch from its HEAD" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  pushed_branch topic
  git remote add mirror "$(server_dir mislav/dotfiles)"
  git fetch -q mirror
  git branch -q -u mirror/main main
  git branch -q -u mirror/topic topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync mirror
  assert_success
  assert_line_equals 0 "Deleted branch topic (was $(short "$was"))."
  assert_line_equals 1 "Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip topic)" ''
  assert_equals "$(tip main)" "$was"
  assert_gh_not_called
}

@test "hub sync with a remote that is not on GitHub and has no HEAD deletes none" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was_main=$(tip main)
  pushed_branch topic
  git remote add mirror "$(server_dir mislav/dotfiles)"
  git config remote.mirror.followRemoteHEAD never
  git fetch -q mirror
  git branch -q -u mirror/main main
  git branch -q -u mirror/topic topic
  was=$(tip topic)
  server_merge_and_delete mislav/dotfiles topic
  run hub sync mirror
  assert_success
  assert_line_equals 0 "$warning topic was deleted on mirror, but the default branch of mirror is \
not known; leaving it alone"
  assert_line_equals 1 "Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(tip main)" "$was"
  assert_gh_not_called
}

@test "hub sync without gh treats the default branch as unknown and still updates" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git remote set-head origin -d
  git config remote.origin.followRemoteHEAD never
  pushed_branch topic
  pushed_branch feature
  was=$(tip topic) was_feature=$(tip feature) was_main=$(tip main)
  feature=$(server_commit mislav/dotfiles feature 'new on feature')
  server_merge_and_delete mislav/dotfiles topic
  PATH=$(no_gh_path) run hub sync
  assert_success
  assert_output_equals "Updated branch feature (was $(short "$was_feature")).
$warning topic was deleted on origin, but the default branch of origin is not known; leaving \
it alone
Updated branch main (was $(short "$was_main"))."
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(tip feature)" "$feature"
  assert_equals "$(tip main)" "$was"
}

@test "hub sync switches away only when it can, and keeps the branch and local changes" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  pushed_branch topic
  printf 'main\n' >README
  git add README
  git commit -q -m 'README on main'
  git switch -q topic
  was=$(tip topic) was_main=$(tip main)
  server_merge_and_delete mislav/dotfiles topic
  printf 'mine\n' >README
  run hub sync
  assert_status 1
  assert_output_contains "$warning main seems to contain unpushed commits"
  assert_output_contains 'error: The following untracked working tree files would be overwritten'
  assert_output_lacks 'cannot delete branch'
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/topic
  assert_equals "$(tip topic)" "$was"
  assert_equals "$(tip main)" "$was_main"
  assert_equals "$(<README)" mine
}

@test "hub sync deletes a merged branch whose name looks like an option" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git update-ref refs/heads/-x refs/heads/main
  commit_on -x 'work on -x'
  git push -q origin refs/heads/-x:refs/heads/-x 2>/dev/null
  git fetch -q origin
  git config branch.-x.remote origin
  git config branch.-x.merge refs/heads/-x
  was=$(tip -x)
  server_merge_and_delete mislav/dotfiles -x
  run hub sync
  assert_success
  assert_line_equals 0 "Deleted branch -x (was $(short "$was"))."
  assert_equals "$(tip -x)" ''
  assert_equals "$(tip main)" "$was"
}

@test "hub sync fast-forwards a branch whose upstream is a local branch it updated first" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was=$(tip main)
  git branch -q -t localup refs/heads/main
  git branch -q -t other refs/heads/main
  git switch -q localup
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_line_equals 0 "Updated branch main (was $(short "$was"))."
  assert_equals "${#lines[@]}" 3
  assert_equals "$(tip localup)" "$main"
  assert_equals "$(tip other)" "$main"
  git switch -q main
  main=$(server_commit mislav/dotfiles main 'newer on main')
  run hub sync
  assert_success
  assert_equals "$(tip localup)" "$main"
  assert_equals "$(tip other)" "$main"
}

@test "hub sync fast-forwards a chain of local upstreams in one run" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git branch -q -t z-parent refs/heads/main
  git branch -q -t a-child refs/heads/z-parent
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "${#lines[@]}" 3
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip z-parent)" "$main"
  assert_equals "$(tip a-child)" "$main"
}

@test "hub sync fast-forwards the current branch after its local upstream" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git branch -q -t parent refs/heads/main
  git branch -q -t child refs/heads/parent
  git switch -q child
  main=$(server_commit mislav/dotfiles main 'new on main' README hello)
  run hub sync
  assert_success
  assert_equals "$(tip main)" "$main"
  assert_equals "$(tip parent)" "$main"
  assert_equals "$(tip child)" "$main"
  assert_equals "$(git rev-parse HEAD)" "$main"
  assert_equals "$(git symbolic-ref HEAD)" refs/heads/child
  assert_equals "$(git status --porcelain)" ''
}

@test "hub sync orders local upstreams against their names and gets past a cycle" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was=$(tip main)
  git branch -q -t m-mid refs/heads/main
  git branch -q -t z-top refs/heads/m-mid
  git branch -q -t a-leaf refs/heads/z-top
  git branch -q c1 refs/heads/main
  git branch -q -t c2 refs/heads/c1
  git config branch.c1.remote .
  git config branch.c1.merge refs/heads/c2
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "${#lines[@]}" 4
  assert_equals "$(tip m-mid)" "$main"
  assert_equals "$(tip z-top)" "$main"
  assert_equals "$(tip a-leaf)" "$main"
  assert_equals "$(tip c1)" "$was"
  assert_equals "$(tip c2)" "$was"
}

@test "hub sync fast-forwards the current branch when a tag has its name" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git tag main
  main=$(server_commit mislav/dotfiles main 'new on main')
  run hub sync
  assert_success
  assert_equals "$(tip main)" "$main"
  assert_equals "$(git rev-parse HEAD)" "$main"
}

@test "hub sync leaves a branch whose upstream is a deleted local branch alone" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git branch -q base refs/heads/main
  git branch -q -t child refs/heads/base
  git branch -q -D base
  was=$(tip child)
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip child)" "$was"
  assert_equals "$(git config branch.child.remote)" .
}

@test "hub sync leaves a branch made by gh pr checkout for a fork alone" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  git branch -q review refs/heads/main
  commit_on review 'their work'
  git config branch.review.remote https://github.com/jane/dotfiles.git
  git config branch.review.merge refs/pull/7/head
  was=$(tip review)
  run hub sync
  assert_success
  assert_output_equals ''
  assert_equals "$(tip review)" "$was"
}

@test "hub sync relays an invalid GH_REPO and names a GH_REPO no remote points to" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  was=$(git rev-parse refs/remotes/origin/main)
  server_commit mislav/dotfiles main 'new on main' >/dev/null
  GH_REPO='a b' run hub sync
  assert_status 1
  assert_output_equals \
    'hub sync: GH_REPO must be OWNER/REPO, HOST/OWNER/REPO or a repository URL'
  GH_REPO=octo/other run hub sync
  assert_status 1
  assert_output_equals \
    'hub sync: no remote points to GH_REPO: octo/other (name the remote to sync)'
  GH_REPO=$'https://a\nb@github.com/octo/other' run hub sync
  assert_status 1
  assert_output_equals "hub sync: no remote points to GH_REPO: \
\$'https://a\\nb@github.com/octo/other' (name the remote to sync)"
  assert_equals "$(git rev-parse refs/remotes/origin/main)" "$was"
  assert_gh_not_called
}

@test "hub sync with GH_REPO syncs the remote that points to it" {
  serve_github octo/dotfiles mislav/dotfiles
  clone_served mislav/dotfiles
  git remote add upstream https://github.com/octo/dotfiles.git
  was=$(tip main)
  server_commit octo/dotfiles main 'new upstream' >/dev/null
  main=$(server_commit mislav/dotfiles main 'new on the fork')
  GH_REPO=mislav/dotfiles.git run hub sync
  assert_success
  assert_output_equals "Updated branch main (was $(short "$was"))."
  assert_equals "$(tip main)" "$main"
  assert_equals "$(git for-each-ref --format='%(refname)' refs/remotes/upstream)" ''
}

@test "hub sync refuses extra arguments, unknown options and unknown remotes before fetching" {
  serve_github mislav/dotfiles
  clone_served mislav/dotfiles
  server_commit mislav/dotfiles main 'new on main' >/dev/null
  was=$(git rev-parse refs/remotes/origin/main)
  run hub sync origin upstream
  assert_status 1
  assert_line_equals 0 'hub sync: unexpected argument: upstream'
  assert_line_equals 1 'usage: hub sync [REMOTE]'
  run hub sync -q
  assert_status 1
  assert_line_equals 0 'hub sync: unknown option: -q'
  run hub sync origin --prune
  assert_status 1
  assert_line_equals 0 'hub sync: unknown option: --prune'
  run hub sync nope
  assert_status 1
  assert_output_equals 'hub sync: not a remote: nope'
  run hub sync -- -x
  assert_status 1
  assert_output_equals 'hub sync: not a remote: -x'
  run hub sync ''
  assert_status 1
  assert_output_equals "hub sync: not a remote: ''"
  run hub sync $'a\nhub sync: done'
  assert_status 1
  assert_output_equals "hub sync: not a remote: \$'a\\nhub sync: done'"
  assert_equals "$(git rev-parse refs/remotes/origin/main)" "$was"
  assert_gh_not_called
}

@test "hub sync refuses to guess the remote without a GitHub remote" {
  make_repo work origin=https://gitlab.com/mislav/dotfiles.git
  run hub sync
  assert_status 1
  assert_output_equals 'hub sync: no GitHub remote found (name the remote to sync)'
  assert_gh_not_called
}

@test "hub sync outside a repository says so" {
  run hub sync
  assert_status 1
  assert_output_contains 'not a git repository'
}

@test "hub sync --help and hub help sync print its manual" {
  run hub sync --help
  assert_success
  assert_manual sync
  run hub sync -h
  assert_success
  assert_manual sync
  run hub help sync
  assert_success
  assert_manual sync
}
