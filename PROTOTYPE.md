# Prototype findings (S0)

Scope of the prototype: implement S0 (`jinja-syntax-error`) only, with a small
good/broken corpus, and answer the proposal's questions 1 and 2 before
committing to S1-V2.

Source of the questions: `../J2LINT_CRYSTAL.md` in the workspace root.

## Q1. Are error lines good enough to report S0 at a useful location?

**Yes, with caveats.** Verified by reading `krikri-jinja` v1.0.0
(`src/krikri_jinja/lexer.cr`, `parser.cr`, `nodes.cr`):

- `TemplateError#line` is 1-based and always set. `raw_message` gives the
  message without the `line N:` prefix, so a diagnostic reads
  `path:line: error[S0] unclosed "{{" tag`.
- Lexer failures report the line where the *opening tag* starts (the delimiter
  scan fails before the tag body is tokenized), which is what an editor wants.
- Parser failures report the offending token's line, including the EOF token. The
  EOF token carries the last line the lexer advanced to, so an unclosed block
  whose body is text points into the body (`{% for %}` + one body line reports
  line 2) while one with no text after the tag reports the tag's own line
  (`{% if x %}` + `hello` reports line 1). Both are inside the right block, but
  the anchor is not the "missing `{% endif %}`" position a human would pick.
- `column` is `nil` for every lexer and parser failure. S0 reports lines only;
  `Diagnostic#column` exists for source-text rules to fill in.
- `kind` is not trustworthy: lexer and parser raises leave it at the `Runtime`
  default. S0 must treat any `TemplateError` out of the parser as a syntax
  finding.
- Failure messages are engine-facing, not linter-facing (`unexpected VarEnd`).
  Acceptable for a linter; if it grates, map common messages in the rule rather
  than patch the engine.

## Q2. Is there a public parse-only entry point?

**Yes, no engine change needed.** `KrikriJinja::Parser.parse(source, options)`
returns a `Nodes::TemplateNode` and raises on error.
`KrikriJinja::Parser.parse_expression` covers bare expressions. No execution, no
context, no engine instance. The proposal's "small addition to krikri-jinja" is
therefore not required, which keeps the clean-room rule intact.

## Q3. Token positions (for S1-S7, later)

`Token` carries `type`, `value` and `line`; no column and no raw whitespace for
tags (the lexer strips whitespace-control markers and normalizes tag content).
S1-S6 are planned as source-text scans over `Source#text` / `Source#lines`; S7
(indentation) needs statement nesting and will use the AST's node lines.

## Q4. Syntax gaps

`{% trans %}`, `spaceless` and `debug` are documented engine gaps, so they parse
as unknown tags. S0 currently reports them as errors. Before 1.0, decide between
an ignore list in S0 and a warning-level "unsupported construct" finding; either
way it should be a documented, spec-covered choice.

## Verdict

Go. S0 is implementable as a thin adapter over the public parser, reports usable
lines, and needs no krikri-jinja changes. Next: S1-S7 and V1/V2 as source-text
rules, each with clean/broken fixtures.

## What exists now

`src/main.cr` builds `jinja-lint`; `JinjaLint::Rules::SyntaxError` is the only
rule; the CLI takes paths (files or directories, `.j2`/`.jinja`/`.jinja2` inside
directories), supports `--format text|json`, `--list-rules`, `--version` and
`--help`, and exits 0/1/2. `test/fixtures/clean/` and `test/fixtures/broken/`
are the corpus; `just smoke` and the `smoke` CI job lint both directories.

Corpus output (what S0 looks like on the prototype fixtures):

```console
$ jinja-lint test/fixtures/broken
test/fixtures/broken/bad_expression.j2:1: error[S0] unexpected token VarEnd
test/fixtures/broken/unclosed_block.j2:2: error[S0] unexpected end of template, expected one of else, endfor
test/fixtures/broken/unclosed_comment.j2:1: error[S0] unclosed "{#" tag
test/fixtures/broken/unclosed_variable.j2:1: error[S0] unclosed "{{" tag
test/fixtures/broken/unknown_tag.j2:1: error[S0] unknown tag "endif"
5 problem(s) in 5 template(s)
```

## Verification

The proposal says nothing is compiled or tested on a laptop, and CI is the
standing gate (format, ameba, tests on latest and nightly, binary smoke run). To
avoid handing CI a scaffold that has never compiled, the prototype was verified
once locally: a `--no-codegen` typecheck against the sibling `krikri-jinja`
checkout, `scripts/minitest.sh` (51 tests), ameba and `crystal tool format
`--check`, plus the corpus run above. That was a one-off; CI stays the rule.

## Open items carried forward

- Empty and whitespace-only templates lint clean (exit 0), so the `line_count`
  clamp in S0 is defensive only.
- Unexpected non-`TemplateError` exceptions are deliberately not rescued during
  the prototype: a crash is a finding. If a real template corpus crashes the
  parser, add a guarded fallback rather than a blanket `rescue Exception`.
- `shard.lock` is not committed yet (no local `shards install`); commit it from
  the first CI run or a deliberate resolution.
- The dependency is pinned to the `v1.0.0` tag while `shard.yml` in
  krikri-jinja already says `1.0.0`, so no bump is needed until a rule requires
  a new API.
