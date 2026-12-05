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

Version **0.1.0** (pre-1.0: rules, output format and config may still change).

**Prototype.** Only S0 (`jinja-syntax-error`) is implemented; every other rule
in the planned set is still open. See `PROTOTYPE.md` for the go/no-go findings
and the rule table in the workspace proposal (`../J2LINT_CRYSTAL.md`).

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

| ID | Name | Status |
|---|---|---|
| S0 | jinja-syntax-error | implemented |
| S1 | operator-enclosed-by-spaces | planned |
| S2 | jinja-statements-delimiter | planned |
| S3 | jinja-statements-single-space | planned |
| S4 | single-space-decorator | planned |
| S5 | jinja-statements-no-tabs | planned |
| S6 | single-statement-per-line | planned |
| S7 | jinja-statements-indentation | planned |
| V1 | jinja-variable-lower-case | planned |
| V2 | jinja-variable-format | planned |

Only S0 needs the engine; the rest are source-text checks over the template
text, with the AST available later for rules upstream does not have (unused
`{% set %}`, undefined variables).

## Licensing

j2lint is MIT (`Copyright (c) 2021 Arista Networks`). This project is written
from the rule descriptions; no upstream code is copied. If any upstream code or
text is ever copied verbatim, keep Arista's notice in the repo and ship it with
the binaries.
