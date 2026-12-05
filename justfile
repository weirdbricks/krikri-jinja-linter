# krikri-jinja-linter — see README.md for usage and PROTOTYPE.md for status.

BIN := "bin/jinja-lint"

# Print the available recipes (just with no arguments).
default:
    @just --list

# Install shard dependencies.
install:
    shards install

# Build the linter binary into bin/.
build: install
    mkdir -p bin
    crystal build src/main.cr -o {{BIN}}

# Run the minitest suite (our weirdbricks/minitest.cr fork, under test/).
test: install
    scripts/minitest.sh

# Run one test file, e.g. `just test-one test/unit/cli_test.cr`.
test-one FILE: install
    scripts/minitest.sh {{FILE}}

# Lint the whole repo with ameba (PATH ameba, else lib/ameba/bin/ameba).
lint: install
    @if command -v ameba >/dev/null 2>&1; then ameba; else test -x lib/ameba/bin/ameba || crystal build lib/ameba/bin/ameba.cr -o lib/ameba/bin/ameba; lib/ameba/bin/ameba; fi

# Format every Crystal source file.
fmt:
    crystal tool format .

# Fail when anything is unformatted (the CI gate).
fmt-check:
    crystal tool format --check

# Enable the tracked git hooks (pre-commit runs ameba and a warning-free build).
hooks:
    git config core.hooksPath .githooks

# Lint the fixture corpora: clean must pass, broken must report.
smoke: build
    {{BIN}} test/fixtures/clean
    @echo "clean corpus: ok"
    @if {{BIN}} test/fixtures/broken >/dev/null; then echo "broken corpus: no findings (S0 regression)" >&2; exit 1; fi
    @echo "broken corpus: findings reported"
