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

**Spike.** Only S0 (`jinja-syntax-error`) is implemented; every other rule in
the planned set is still open. See `SPIKE.md` for the go/no-go findings and the
rule table in the workspace proposal (`../J2LINT_CRYSTAL.md`).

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

## Development

```console
$ just install     # shards install
$ just test        # scripts/minitest.sh (weirdbricks/minitest.cr fork)
$ just lint        # ameba 1.7.0 (PATH, else lib/ameba), over src/ and test/
$ just fmt-check   # crystal tool format --check
$ just smoke       # lint the fixture corpora end to end
$ just hooks       # enable the pre-commit gate
```

Tests use our minitest fork (`weirdbricks/minitest.cr`), the same one krikri
does, not the stdlib spec framework. `scripts/minitest.sh` globs
`test/**/*_test.cr` into one entrypoint, builds it once, and reuses the binary
until sources change; `scripts/minitest.sh test/unit/cli_test.cr` runs one file
and `scripts/minitest.sh -- -n /cli/` filters by test name.

Quality gates, all enforced in CI and locally:

- **ameba everywhere**: `just lint` covers every `.cr` file in the repo
  (`src/` and `test/`), default rule set, no per-file exclusions. The
  pre-commit hook (`.githooks/pre-commit`) blocks a commit unless ameba is
  clean and both entrypoints compile with `--error-on-warnings`.
- **format**: `crystal tool format --check`.
- **tests**: `scripts/minitest.sh` on latest and nightly Crystal.
- **smoke**: the built `jinja-lint` lints the clean corpus (must exit 0) and
  the broken corpus (must exit 1).

All compiling and testing runs in GitHub Actions; nothing is built on a
developer laptop. Push a branch and let `.github/workflows/ci.yml` be the
verdict.

`shards install` also writes `shard.lock`; commit it once it appears.

## Layout

```
src/jinja_lint.cr              library entry (VERSION)
src/main.cr                    jinja-lint binary entry
src/jinja_lint/source.cr       one template: path + text
src/jinja_lint/diagnostic.cr   a finding (path, line, severity, rule, message)
src/jinja_lint/rule.cr         the Rule interface
src/jinja_lint/rules.cr        the rule registry
src/jinja_lint/rules/*.cr      one file per rule
src/jinja_lint/linter.cr       runs rules, expands paths
src/jinja_lint/cli.cr          flags, output, exit codes
scripts/minitest.sh            build-once minitest runner
test/minitest_helper.cr        minitest bootstrap + shared test helpers
test/unit/*_test.cr            one test file per source file
test/fixtures/clean/           templates that must lint clean
test/fixtures/broken/          templates that must report S0
.githooks/pre-commit           ameba + warning-free build gate
.ameba.yml                     ameba config (defaults, no exclusions)
```

## Licensing

j2lint is MIT (`Copyright (c) 2021 Arista Networks`). This project is written
from the rule descriptions; no upstream code is copied. If any upstream code or
text is ever copied verbatim, keep Arista's notice in the repo and ship it with
the binaries.
