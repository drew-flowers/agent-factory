#!/usr/bin/env bash
# #595: skills/shape/templates/rules/comments.sh, run as <rule> <checkout> on one git repo.
# - With COMMENT_LINE unset or empty, it prints nothing and exits 0, though a source file has a comment. A
#   COMMENT_LINE in the environment isn't a setting.
# - A comment on line 3 of the one source file gives one line, "src/A.cs:3: <what's wrong and what to do>".
# - Each line of each source file that matches COMMENT_LINE gives a line, except a line that holds "ADR", a space
#   and four digits, and a first line that starts with "#!".
# - A file that git doesn't track, and a file whose path doesn't match SOURCE_FILES, give nothing.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/595-lib.sh"
fx_src_repo
SRC="SOURCE_FILES='^src/.*\.cs\$'"
ON="COMMENT_LINE='^[[:space:]]*//'"
fx_file src/A.cs 'class A' '{' '    /// <summary>x</summary>' '    int x; // after code' '}'
fx_track

# Off.
fx_config "$SRC"
fx_run "$COMMENTS"
expect_quiet
fx_config "$SRC" 'COMMENT_LINE='
fx_run "$COMMENTS"
expect_quiet
fx_config "$SRC"
fx_run "$COMMENTS" 'COMMENT_LINE=^'
expect_quiet

# One comment. The config has CRLF endings.
printf '%s\r\n' "$SRC" "$ON" > "$WORK/.factory/config"
fx_run "$COMMENTS"
expect_found src/A.cs:3
line="$(cat "$OUT.stdout")"
case "${line#src/A.cs:3: }" in *comment*": "*) ;; *) fail "the line doesn't say what is wrong and what to do: $line" ;; esac

# Which lines: files that git doesn't track, or that SOURCE_FILES doesn't match, are beside the source files.
fx_config "SOURCE_FILES='^src/.*\.(cs|sh)\$'" "COMMENT_LINE='^[[:space:]]*(//|#)'"
fx_file src/A.cs '// one' '// see ADR 0001.' '  // ADR 0077: why' '// ADR 007' '// ADR0077' '// the ADR'
printf '// no newline at the end' >> "$WORK/src/A.cs"
fx_file src/b.sh '#!/usr/bin/env bash' 'echo a' '#!/not/first' '# two'
fx_file src/c.sh '# not a shebang' 'echo c'
printf '// caf\xe9\r\n// nul \0 here\r\nint y;\r\n' > "$WORK/src/d.cs"
fx_file src/e.txt '// not matched'
fx_file lib/f.cs '// not matched'
fx_file .gitignore 'src/ignored.cs'
fx_track
fx_file src/new.cs '// not tracked'
fx_file src/ignored.cs '// not tracked'
fx_run "$COMMENTS"
expect_found src/A.cs:1 src/A.cs:4 src/A.cs:5 src/A.cs:6 src/A.cs:7 src/b.sh:3 src/b.sh:4 src/c.sh:1 \
  src/d.cs:1 src/d.cs:2

# A COMMENT_LINE that starts with a dash.
fx_config "SOURCE_FILES='^src/c\.sh\$'" "COMMENT_LINE='-- *a'"
fx_file src/c.sh 'x' 'y -- a comment'
fx_run "$COMMENTS"
expect_found src/c.sh:2
exit 0
