#!/usr/bin/env bats
# script/man: hub's manuals as man pages and as Markdown, from the checkout and a fixture copy.

load test_helper

man_pages() { "$HUB_TEST_ROOT/script/man" "$@"; }

# squeeze : stdin with every run of white space as one space, none at either end.
squeeze() { tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//'; }

# page_text FILE : the text of a man page: its requests dropped, section names kept, escapes
# and fonts undone, squeezed.
page_text() {
  sed -e '/^\.TH /d' -e 's/^\.SH //' -e '/^\.[A-Za-z]/d' -e 's/^\\&//' \
    -e 's/\\f[BR]//g' -e 's/\\-/-/g' -e 's/\\e/\\/g' "$1" | squeeze
}

# make_fixture : a copy of the checkout's sources in fixture/, with a module zz of its own.
make_fixture() {
  mkdir fixture
  cp -R "$HUB_TEST_ROOT"/{bin,lib,script,VERSION,CHANGELOG.md} fixture/
  cat >fixture/lib/hub/cmd/zz.sh <<'SH'
# shellcheck shell=bash
# NAME
#     hub-zz - Do A & B <C>
#
# SYNOPSIS
#     hub zz [-x] ARG
#     hub zz --long
#
# DESCRIPTION
#     The first line of a paragraph that uses `code` and
#     ends *here* _now_ [a] | b {{ c }} <d>.
#
#     .A line that starts with a dot, and a back\slash.
#
#         literal   <b> & `kept`
#
#         .dot  second part, after a blank line
#
# OPTIONS
#     -x, --extra VALUE
#         The x option, with `<code>` in it
#         on two lines.
#
#     --deep
#         A deeper one.
#
# EXAMPLES
#     Run it:
#
#         $ hub zz a
#         > cmd && other
#
# SEE ALSO
#     hub-sync(1), hub(1), git-fetch(1), gh-pr-create(1), other(7)

hub_cmd_zz() { :; }
SH
}

@test "man writes hub.1 and a page for every command, with its name and summary" {
  local file name
  run man_pages out
  assert_success
  assert_output_equals ''
  grep -q '^\.TH HUB 1 ' out/hub.1
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && name=${name%.sh}
    [[ -s out/hub-$name.1 ]] || {
      echo "no page for $name"
      return 1
    }
    assert_equals "$(sed -n 1p "out/hub-$name.1" | cut -d ' ' -f 1-3)" \
      ".TH HUB-${name^^} 1"
    assert_equals "$(sed -n '/^\.SH NAME$/{n;p;}' "out/hub-$name.1" | sed 's/\\-/-/g')" \
      "$(manual "$name" | sed -n '2s/^    //p')"
  done
  assert_equals "$(find out -type f | wc -l | tr -d ' ')" \
    "$(($(find "$HUB_TEST_ROOT/lib/hub/cmd" -name '*.sh' | wc -l) + 1))"
}

@test "a page holds the whole manual that hub help prints, and nothing else" {
  local file name
  man_pages out
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh "$HUB_TEST_ROOT/bin/hub"; do
    name=${file##*/} && name=${name%.sh}
    [[ $name == hub ]] && page=out/hub.1 || page=out/hub-$name.1
    assert_equals "$(page_text "$page")" "$(manual "$name" | tr -d '`' | squeeze)"
  done
}

@test "a page names the version and the day of the latest release" {
  make_fixture
  printf '9.8.7\n' >fixture/VERSION
  printf '# Changelog\n\n## [Unreleased]\n\n## [9.8.7] - 2031-02-03\n\n## [9.8.6] - 2030-01-01\n' \
    >fixture/CHANGELOG.md
  run fixture/script/man out
  assert_success
  assert_equals "$(sed -n 1p out/hub-zz.1)" '.TH HUB-ZZ 1 "2031-02-03" "hub 9.8.7" "hub manual"'
}

@test "man renders sections, paragraphs, terms, literal blocks and inline code as roff" {
  make_fixture
  run fixture/script/man --roff hub-zz
  assert_success
  assert_output_contains '.SH NAME
hub\-zz \- Do A & B <C>
.SH SYNOPSIS
.nf
hub zz [\-x] ARG
hub zz \-\-long
.fi
.SH DESCRIPTION
The first line of a paragraph that uses \fBcode\fR and
ends *here* _now_ [a] | b {{ c }} <d>.
.PP
\&.A line that starts with a dot, and a back\eslash.
.PP
.RS 4
.nf
literal   <b> & `kept`

\&.dot  second part, after a blank line
.fi
.RE
.SH OPTIONS
.TP
\fB\-x, \-\-extra VALUE\fR
The x option, with \fB<code>\fR in it
on two lines.
.TP
\fB\-\-deep\fR
A deeper one.
.SH EXAMPLES
Run it:
.PP
.RS 4
.nf
$ hub zz a
> cmd && other
.fi
.RE
.SH SEE ALSO
hub\-sync(1), hub(1), git\-fetch(1), gh\-pr\-create(1), other(7)'
}

@test "man renders the same manual as Markdown for the website" {
  make_fixture
  run fixture/script/man --markdown hub-zz
  assert_success
  local see_also="[\`hub-sync(1)\`](./hub-sync), [\`hub(1)\`](./hub), "
  see_also+="[\`git-fetch(1)\`](https://git-scm.com/docs/git-fetch), "
  see_also+="[\`gh-pr-create(1)\`](https://cli.github.com/manual/gh_pr_create), \`other(7)\`"
  assert_output_equals '# hub zz

Do A & B \<C\>.

## Synopsis

```text
hub zz [-x] ARG
hub zz --long
```

## Description

The first line of a paragraph that uses `code` and
ends \*here\* \_now\_ \[a\] \| b \{\{ c \}\} \<d\>.

.A line that starts with a dot, and a back\\slash.

```text
literal   <b> & `kept`

.dot  second part, after a blank line
```

## Options

<dl v-pre>
<dt><code>-x, --extra VALUE</code></dt>
<dd>The x option, with <code>&lt;code&gt;</code> in it
on two lines.
</dd>
<dt><code>--deep</code></dt>
<dd>A deeper one.
</dd>
</dl>

## Examples

Run it:

```sh
$ hub zz a
> cmd && other
```

## See also

'"$see_also"
}

@test "a code span that goes on in the next line is one span in both formats" {
  make_fixture
  cat >fixture/lib/hub/cmd/zz.sh <<'SH'
# NAME
#     hub-zz - Do it
#
# DESCRIPTION
#     Run `hub zz
#     --long <x>` and then *this* `one`.
#
#     A new paragraph starts outside code: <y>.
#
# OPTIONS
#     -x
#         Like `git zz
#         -x`, but <more>.
#
#     -y
#         Plain *text*.
SH
  run fixture/script/man --roff hub-zz
  assert_success
  assert_output_contains 'Run \fBhub zz
\-\-long <x>\fR and then *this* \fBone\fR.
.PP
A new paragraph starts outside code: <y>.'
  assert_output_contains 'Like \fBgit zz
\-x\fR, but <more>.
.TP'
  run fixture/script/man --markdown hub-zz
  assert_success
  assert_output_contains 'Run `hub zz
--long <x>` and then \*this\* `one`.

A new paragraph starts outside code: \<y\>.'
  assert_output_contains '<dd>Like <code>git zz
-x</code>, but &lt;more&gt;.
</dd>
<dt><code>-y</code></dt>
<dd>Plain *text*.
</dd>'
}

@test "a SEE ALSO list that goes on in the next line keeps every link" {
  make_fixture
  cat >fixture/lib/hub/cmd/zz.sh <<'SH'
# NAME
#     hub-zz - Do it
#
# SEE ALSO
#     hub-sync(1), hub(1),
#     gh-pr-create(1)
SH
  run fixture/script/man --markdown hub-zz
  assert_success
  assert_output_contains '[`hub-sync(1)`](./hub-sync), [`hub(1)`](./hub),
[`gh-pr-create(1)`](https://cli.github.com/manual/gh_pr_create)'
  run fixture/script/man --roff hub-zz
  assert_success
  assert_output_contains 'hub\-sync(1), hub(1),
gh\-pr\-create(1)'
  local file page
  for file in "$HUB_TEST_ROOT"/bin/hub "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    page=${file##*/} page=hub-${page%.sh}
    [[ $file != */bin/hub ]] || page=hub
    run "$HUB_TEST_ROOT/script/man" --markdown "$page"
    assert_success
    # A link without a name or a target.
    assert_output_lacks '[``]'
    assert_output_lacks '](./hub-)'
  done
}

@test "the Markdown of hub's own manual links every command to its page" {
  local file name
  run man_pages --markdown hub
  assert_success
  assert_line_equals 0 '# hub'
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh; do
    name=${file##*/} && name=${name%.sh}
    assert_output_contains "[\`$name\`](./hub-$name)"
  done
  assert_output_lacks '```text
am, apply'
}

@test "every manual keeps to the layout, within 80 columns, and refers to pages that exist" {
  local file name line
  for file in "$HUB_TEST_ROOT"/lib/hub/cmd/*.sh "$HUB_TEST_ROOT/bin/hub"; do
    name=${file##*/} && name=${name%.sh}
    run manual "$name"
    assert_line_equals 0 NAME
    assert_output_contains $'\nSYNOPSIS\n'
    assert_output_contains $'\nDESCRIPTION\n'
    assert_output_contains $'\nSEE ALSO\n'
    for line in "${lines[@]}"; do
      ((${#line} <= 80)) || {
        echo "$name: longer than 80 columns: $line"
        return 1
      }
      [[ $line != *$'\t'* || $name == ci-status ]] || {
        echo "$name: a tab in: $line"
        return 1
      }
      # A comment sign left behind in the header turns a literal block into a paragraph.
      [[ $line != '#'* ]] || {
        echo "$name: starts with a comment sign: $line"
        return 1
      }
    done
    # Every hub page a manual points to exists.
    while read -r line; do
      [[ $line == hub || -f $HUB_TEST_ROOT/lib/hub/cmd/${line#hub-}.sh ]] || {
        echo "$name: SEE ALSO names a page that does not exist: $line"
        return 1
      }
    done < <(manual "$name" | sed -n '/^SEE ALSO$/,$p' | grep -o 'hub[a-z-]*(1)' | sed 's/(1)//')
  done
}

@test "the pages pass mandoc's lint and fit in 80 columns, when mandoc is installed" {
  command -v mandoc >/dev/null || skip 'mandoc is not installed'
  local page
  man_pages out
  for page in out/*.1; do
    run mandoc -T lint -W warning "$page"
    assert_output_equals ''
    # man indents more than the manual does, so a line that fits there may not fit here.
    run bash -c 'mandoc -T ascii -O width=80 "$1" | col -b | awk "length > 80"' bash "$page"
    assert_output_equals ''
  done
}

@test "two runs write the same bytes" {
  man_pages one
  man_pages two
  run diff -r one two
  assert_success
  assert_output_equals ''
}

@test "man replaces its pages in an existing directory and leaves other files alone" {
  mkdir -p a/b
  echo old >a/b/hub-sync.1
  echo mine >a/b/notes.txt
  mkdir decoy && cd decoy
  run man_pages ../a/b
  assert_success
  assert_equals "$(<../a/b/notes.txt)" mine
  grep -q '^\.SH NAME$' ../a/b/hub-sync.1
  [[ -f ../a/b/hub.1 && ! -e a ]]
}

@test "man without a directory, with two, or with an unknown page is an error" {
  run man_pages
  assert_status 1
  assert_line_equals 0 'script/man: no directory given'
  assert_line_equals 1 'Usage: script/man DIR'
  run --separate-stderr man_pages
  assert_status 1
  assert_output_equals ''
  run man_pages one two
  assert_status 1
  assert_line_equals 0 'script/man: unexpected argument: two'
  run man_pages --bogus
  assert_status 1
  assert_line_equals 0 'script/man: unknown option: --bogus'
  run man_pages --roff
  assert_status 1
  assert_line_equals 0 'script/man: no page given'
  run man_pages --markdown hub-nope
  assert_status 1
  assert_output_equals 'script/man: no such page: hub-nope'
  run man_pages --markdown sync
  assert_status 1
  assert_output_equals 'script/man: no such page: sync'
  [[ ! -e one && ! -e two ]]
}

@test "man -h and --help print the header" {
  run man_pages -h
  assert_success
  assert_line_equals 0 "Summary: Render hub's manuals as man pages, or one of them as Markdown."
  assert_line_equals 1 'Usage: script/man DIR'
  assert_output_lacks 'set -euo'
  run man_pages --help
  assert_success
  assert_line_equals 1 'Usage: script/man DIR'
}

@test "man refuses a manual whose NAME section is missing or names another page" {
  make_fixture
  printf '# SYNOPSIS\n#     hub zz\n' >fixture/lib/hub/cmd/zz.sh
  run fixture/script/man out
  assert_status 1
  assert_output_equals \
    'script/man: lib/hub/cmd/zz.sh: the manual does not start with a NAME section for hub-zz'
  printf '# NAME\n#     hub-other - Something\n' >fixture/lib/hub/cmd/zz.sh
  run fixture/script/man --markdown hub-zz
  assert_status 1
  assert_output_contains 'the manual does not start with a NAME section for hub-zz'
}

@test "man refuses a DIR that is a file" {
  echo file >out
  run man_pages out
  assert_status 1
  assert_output_equals 'script/man: not a directory: out'
  assert_equals "$(<out)" file
}
