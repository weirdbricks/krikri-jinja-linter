# AGENTS.md

Guidance for AI agents working in `krikri-jinja-linter`.

## What this is

A static Jinja2 linter in Crystal, depending on
[krikri-jinja](https://github.com/weirdbricks/krikri-jinja) for parsing. Rules
are inspired by `aristanetworks/j2lint`; implementations, output format and
configuration are our own. Nothing here is a port of j2lint source.

State: all eleven rules (S0-S8, V1, V2) are implemented. S0 is the only rule
that uses the engine; the others are source-text checks over `Scanner.segments`.
Rule IDs follow j2lint v1.3.0; S8 is our own addition (a statement written in
`{{ }}`), so it sits outside the upstream ID block.
The rule table and open questions live in the workspace proposal at
`../J2LINT_CRYSTAL.md`; its findings are kept locally, not in the repo.

## Commands

```sh
just shards        # shards install (builds lib/ameba/bin/ameba via postinstall)
just test          # scripts/minitest.sh (whole suite)
just test-one test/unit/cli_test.cr
just build         # bin/jinja-lint
just install       # build and install the binary into /usr/local/bin (sudo)
just lint          # ameba over every .cr file, src/ and test/
just fmt           # crystal tool format .
just fmt-check     # crystal tool format --check
just smoke         # clean corpus must pass, every violation corpus must report
just hooks         # git config core.hooksPath .githooks
```

Raw runner forms: `scripts/minitest.sh test/unit/cli_test.cr` (one file),
`scripts/minitest.sh -- -n /cli/` (name filter, minitest's `-n`).

## Hard rules

- **Nothing is compiled or tested on the laptop.** All builds and tests run in
  GitHub Actions (`.github/workflows/ci.yml`). Write code and tests carefully;
  the CI run is the verification step. Do not add local build scripts that
  assume a compiler is present.
- **ameba is the gate, everywhere.** `just lint` must be clean over `src/` and
  `test/` with the default rule set of ameba 1.7.0 (the version `shard.yml` pins and
  CI builds); `.ameba.yml` is deliberately exclusion-free.
  Fix the code, do not add an exclusion. The tracked pre-commit hook
  (`.githooks/pre-commit`) also compiles `src/main.cr` and
  `test/minitest_helper.cr` with `--error-on-warnings`, so a clean commit means
  no ameba findings and no compiler warnings.
- **krikri-jinja stays untouched.** This repo consumes it as a `github:` tag
  dependency (currently `v1.2.0`). If a rule needs a new public API, add it to
  krikri-jinja as a small documented addition, tag a release, then bump the tag
  here. Do not switch to a `path:` dependency.
- **krikri-jinja is clean-room** (implemented from the Jinja2 docs only, never
  from Jinja2 source). Do not consult Jinja2 or j2lint implementation source to
  write rules; use the public docs and our own tests.
- **Exit codes are a contract**: 0 clean, 1 findings, 2 usage error. A finding
  from a rule named by `--warn` does not fail the run, so those runs exit 0. CI
  and the smoke recipe depend on the numbers.
- Keep the rule table in `README.md`, `Rules.all`, and the tests in sync when a
  rule is added or changed.
- The license is MIT (`LICENSE.md`, matching `license:` in `shard.yml`);
  third-party notices stay in `README.md`.

## Layout conventions

- One rule per file under `src/jinja_lint/rules/`, registered in
  `src/jinja_lint/rules.cr` in ID order. A rule implements `id`, `name`,
  `description`, `run(source) : Array(Diagnostic)` and is stateless (a rule
  instance is shared across all files in a run).
- Diagnostics carry a 1-based line and an optional column. Use `Severity::Error`
  for anything that makes the template invalid or unrenderable, `Warning` for
  style. Source-text rules may fill in `column`; engine-derived findings get a
  line only, because krikri-jinja tokens do not carry columns.
- `Source#lines` is the parsed text split on newlines; prefer it over re-splitting
  when a rule needs line content. `Source#line_column` turns a byte offset into a
  1-based line and column for findings.
- Source-text rules walk `JinjaLint::Scanner.segments(text)` (see
  `src/jinja_lint/segment.cr`) rather than the raw template: it yields each
  `{{ }}`, `{% %}` and `{# #}` span with the text between the delimiters and its
  byte offset, and respects quoted strings. It is not a parser; anything about
  validity is S0's job. Tags inside `{% raw %}...{% endraw %}` are skipped, since
  the engine copies them verbatim. `Scanner.first_word` gives a tag body's
  leading keyword for the rules that classify statements.
- Shared source-text helpers live next to the scanner: `DecoratorSpace` (S1/S4's
  "one space inside the delimiters" check, driven by `Segment#body` so trim
  markers are handled once), `Identifier` (the variable-reference scan V1 and V2
  share, which skips attributes, filters, keyword arguments, dict keys, test
  names and keywords) and `DisableDirective` (the per-file
  `{# j2lint: disable=S6 #}` comments `Linter#rules_for` applies). Extend these
  rather than growing another copy.
- Every rule instance is shared across files in a run, so rules must stay
  stateless (a rule instance is created once in `Rules.all`).
- **Tests use our minitest fork** (`weirdbricks/minitest.cr`, the same tag
  krikri pins), not the stdlib spec framework. Files live under `test/unit/`
  named `*_test.cr`, require `../minitest_helper`, and use minitest's
  `describe`/`it` DSL with classic assertions (`assert_equal`, `assert_empty`,
  `refute_includes`, `assert_raises`, ...). There is no `crystal spec` path: the
  runner globs `test/**/*_test.cr` into `.minitest_all.cr` and builds one binary.
  Every `it` needs a unique name (the fork makes duplicates a compile error).
- CLI flags: `-f/--format`, `-j/--json`, `-e/--extensions`, `-s/--stdin`,
  `-v/--verbose`, `-l/--list` (with `--list-rules` kept as an alias),
  `--version`, `-h/--help`. `-i/--ignore` and `-w/--warn` are pulled out of
  argv before OptionParser runs (`CLI#rule_options`), so they can take
  a list: `-i S1 S2 -- templates/`.
- `--warn` keeps a rule's findings in the output but takes them out of the exit
  code, and reports them as warnings; `--ignore` drops the rule from the run.
  The per-file `{# j2lint: disable=... #}` comments in `DisableDirective` are
  the third switch, applied per template by `Linter#rules_for`.
- S3 does not copy j2lint's "a statement nested in a block must be indented 4
  more spaces" check: upstream reports every nested statement whatever its
  indentation, even a correctly indented one, so only the alignment half is
  implemented here.
- Every source file has a matching test file, and every CLI flag, exit code and
  diagnostic field is asserted somewhere. When adding a rule, add a test file,
  register the rule, and add clean/broken fixtures.
- Fixtures: `test/fixtures/clean/` must stay clean. Each violation corpus holds
  templates that must report one rule and nothing else: `broken/` (S0),
  `decorator/` (S1), `spacing/` (S2), `indentation/` (S3), `singlespace/` (S4),
  `tabs/` (S5), `delimiters/` (S6, the trim markers), `statements/` (S7),
  `outputdelimiter/` (S8), `lowercase/` (V1), `variableformat/` (V2).
  `Linter.templates_in` plus that map in `test/unit/linter_test.cr` is what keeps
  the corpora honest. Add a corpus and a fixture whenever a rule's edge case
  changes, and list it in `just smoke` and the CI smoke step too.

## krikri-jinja API notes (verified against v1.2.0)

- The shard entry file is `src/krikri_jinja.cr` (underscore), so the require is
  `require "krikri-jinja/krikri_jinja"`; `require "krikri-jinja"` does not
  resolve. krikri's own sources require it the same way.
- `KrikriJinja::Parser.parse(source, options = LexerOptions.new)` is a public
  parse-only entry point returning `Nodes::TemplateNode`; it raises
  `KrikriJinja::TemplateError` on bad input. No rendering, no context needed.
- `TemplateError` carries `line` (1-based), optional `column` (nil for lexer and
  parser failures), `raw_message` (message without the `line N:` prefix) and
  `kind`. `kind` stays at its `Runtime` default even for syntax failures, so
  never filter S0 on `kind`.
- Lines are useful: lexer failures report the line of the opening tag, parser
  failures report the offending token's line.
- `{% spaceless %}` and `{% debug %}` parse since v1.1.0 (`Nodes::SpacelessNode`,
  `Nodes::DebugNode`), so templates using them are clean. `spaceless` is also
  listed in S8's `KEYWORDS` and S3's `OPENERS`, since it is a block.
- The i18n tags parse since v1.2.0 (`Nodes::TransNode`): `{% trans %}` takes
  `name=expr` substitution arguments and an optional `trimmed`/`notrimmed`
  marker, and `{% pluralize %}` splits the singular and plural bodies. A
  `pluralize` or `endtrans` outside a `trans` block is still an error. `trans`
  is in S3's `OPENERS`, `pluralize` in its `MID_TAGS` (matched against a `trans`
  opener), and all three in S8's `KEYWORDS`.
- No known engine gap produces false S0 findings today. Templates using the i18n
  tags, `{% spaceless %}` and `{% debug %}` lint clean.
