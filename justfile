# krikri-jinja-linter — see README.md for usage and status.

BIN := "bin/jinja-lint"
PREFIX := "/usr/local"

# Every violation corpus under test/fixtures/; each must report findings.
CORPORA := "broken decorator spacing indentation singlespace tabs delimiters statements outputdelimiter lowercase variableformat"

# Print the available recipes (just with no arguments).
default:
    @just --list

# Install shard dependencies.
shards:
    shards install

# Build the linter binary into bin/.
build: shards
    mkdir -p bin
    crystal build src/main.cr -o {{BIN}}

# Build the binary and install it as /usr/local/bin/jinja-lint (needs sudo).
install: build
    sudo install -d {{PREFIX}}/bin
    sudo install -m 755 {{BIN}} {{PREFIX}}/bin/jinja-lint

# Run the minitest suite (our weirdbricks/minitest.cr fork, under test/).
test: shards
    scripts/minitest.sh

# Run one test file, e.g. `just test-one test/unit/cli_test.cr`.
test-one FILE: shards
    scripts/minitest.sh {{FILE}}

# Lint the whole repo with ameba (PATH ameba, else lib/ameba/bin/ameba).
lint: shards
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

# Lint the fixture corpora: clean must pass, every violation corpus must report.
smoke: build
    {{BIN}} test/fixtures/clean
    @echo "clean corpus: ok"
    @for dir in {{CORPORA}}; do \
      if {{BIN}} test/fixtures/$dir >/dev/null; then \
        echo "$dir corpus: no findings (regression)" >&2; exit 1; \
      fi; \
      echo "$dir corpus: findings reported"; \
    done
