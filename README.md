# krikri-jinja-linter

A static linter for [Jinja2](https://jinja.palletsprojects.com/) templates,
written in Crystal on top of the
[krikri-jinja](https://github.com/weirdbricks/krikri-jinja) engine (our
clean-room Jinja2 implementation).

It is **inspired by** [aristanetworks/j2lint](https://github.com/aristanetworks/j2lint),
not a clone: we start from a similar rule set, but rule behavior, output format,
configuration and exit codes are this project's own. Matching upstream's findings
exactly is a non-goal.

Binary name: `jinja-lint`.

## Status

Version **0.2.0** (pre-1.0: rules, output format and config may still change).

**All ten rules are implemented.** S0 is the only rule that needs the engine; the
rest are source-text checks over the tags the scanner finds. The AST is still
unused, and it is what later rules (unused `{% set %}`, undefined variables) will
build on.

S0 accepts every tag the krikri-jinja engine parses (engine v1.2.0), including
`{% spaceless %}`, `{% debug %}` and the i18n tags (`{% trans %}`,
`{% pluralize %}`, `{% endtrans %}`, with the `trimmed`/`notrimmed` markers). No
known engine gap remains.

## Usage

```console
$ jinja-lint --help
$ jinja-lint templates/                     # directory: *.j2, *.jinja, *.jinja2
$ jinja-lint playbook/templates/site.j2     # explicit files, any extension
$ jinja-lint --format json templates/       # machine-readable output
$ jinja-lint --list-rules
```

Text output is one finding per line, `path:line[:column]: severity[RULE] message`:

```console
templates/site.j2:12: error[S0] unclosed "{{" tag
1 problem(s) in 3 template(s)
```

Exit codes:

| Code | Meaning |
|---|---|
| 0 | no findings |
| 1 | at least one finding |
| 2 | usage error (bad flag, unknown format, missing path) |

## Rules

| ID | Name | Checks |
|---|---|---|
| S0 | jinja-syntax-error | the template parses as valid Jinja2 |
| S1 | operator-enclosed-by-spaces | `{{ a + b }}`, not `{{ a+b }}`; `=` is exempt |
| S2 | jinja-statements-delimiter | statements use `{% %}`, not `{{ }}` |
| S3 | jinja-statements-single-space | exactly one space inside `{% %}` |
| S4 | single-space-decorator | exactly one space inside `{{ }}` |
| S5 | jinja-statements-no-tabs | no tabs in tags or in their indentation |
| S6 | single-statement-per-line | at most one `{% %}` per line |
| S7 | jinja-statements-indentation | closing and mid-block tags line up with their opener |
| V1 | jinja-variable-lower-case | variable names have no upper case letters |
| V2 | jinja-variable-format | lower case variable names are snake_case |

Rule details worth knowing:

- Trim markers are part of the delimiter, so `{{- name -}}` and `{%- if x -%}`
  satisfy S3/S4.
- S3 and S4 skip an inner side whose whitespace holds a tab: tabs are S5's
  finding, and each problem is reported once.
- S5 reports once per line, at the first offending tab. Plain text in a template
  and comments are not linted for tabs.
- S6 counts `{% %}` statements only; several `{{ }}` values on one line are fine.
- S7 compares a block's closing and mid-block tags with the column of its
  opener. Tags that do not own their line are left to S6, and mismatched blocks
  to S0.
- V1 and V2 check the variables referenced in `{{ }}`. Attribute names after a
  dot, filters after a pipe, keyword arguments, dict keys, test names and
  keywords are not variables and are skipped.
- A name with an upper case letter is V1's finding, not V2's, so one badly named
  variable is one finding.
- Tags inside `{% raw %}...{% endraw %}` are copied verbatim by the engine and
  are not linted.
- `{% spaceless %}` is a block: S7 checks that its `{% endspaceless %}` lines up
  with it, and S2 reports `{{ spaceless }}` as a statement keyword. `{% debug %}`
  is standalone, and `{{ debug }}` stays a variable.
- `{% trans %}` is a block too: S7 lines up its `{% pluralize %}` and
  `{% endtrans %}` with it, and S2 reports `{{ trans }}`, `{{ pluralize }}` and
  `{{ endtrans }}` as statement keywords. The variables a body substitutes
  (`{{ count }}`) are checked by V1 and V2 like any other expression.

## Licensing

This project is MIT, see [LICENSE.md](LICENSE.md).

j2lint is MIT (`Copyright (c) 2021 Arista Networks`). This project is written
from the rule descriptions; no upstream code is copied. If any upstream code or
text is ever copied verbatim, keep Arista's notice in the repo and ship it with
the binaries.
