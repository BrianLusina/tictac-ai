setup:
	python3 -m venv .venv
	source .venv/bin/activate

install:
	pip install --upgrade pip
	pip install poetry
	cd tictacai && poetry install

test:
	pytest

test-cover:
	pytest --cov=tictacai tictacai/tests/

precommit:
	pre-commit run --verbose --all-files --show-diff-on-failure

lint:
	black tictacai
	black clients

# Build application
build:
	cd tictacai && poetry build

all: setup install lint test build

# Architecture diagrams: LikeC4 for structure (docs/architecture/*.c4, exported to PNG) and Archify for request flows
# (docs/architecture/*.sequence.json, exported to SVG). See docs/architecture/README.md.
LIKEC4 = npx -y likec4@1.62.0
SKILLS = npx -y skills@1.12.2
ARCHIFY = node .claude/skills/archify/bin/archify.mjs
DIAGRAM_SOURCES = docs/architecture
DIAGRAM_HASH = docs/diagrams/SOURCES.sha256
SEQUENCES = $(wildcard $(DIAGRAM_SOURCES)/*.sequence.json)

# Restores the Archify skill pinned in skills-lock.json
diagrams-tools:
	$(SKILLS) install --frozen-lockfile --agent claude-code --copy --no-telemetry

# Exports the LikeC4 views to PNGs and the Archify sequences to SVGs in docs/diagrams
diagrams:
	$(LIKEC4) validate $(DIAGRAM_SOURCES)
	$(LIKEC4) export png $(DIAGRAM_SOURCES) -o docs/diagrams --flat
	@hash=$$(cat $(DIAGRAM_SOURCES)/*.c4 | shasum -a 256 | cut -d' ' -f1) && test -n "$$hash" \
		&& echo "$$hash" > $(DIAGRAM_HASH) \
		|| { echo "could not hash $(DIAGRAM_SOURCES)/*.c4; is shasum installed?"; exit 1; }
	@for f in $(SEQUENCES); do \
		name=$$(basename $$f .sequence.json); \
		$(ARCHIFY) validate sequence $$f --quality showcase --repo-root . \
			&& $(ARCHIFY) export-svg sequence $$f docs/diagrams/$$name.svg --theme light --repo-root . \
			|| exit 1; \
	done

# Fails if a diagram source is invalid or changed since docs/diagrams was exported
diagrams-check:
	$(LIKEC4) validate $(DIAGRAM_SOURCES)
	@test "$$(cat $(DIAGRAM_SOURCES)/*.c4 | shasum -a 256 | cut -d' ' -f1)" = "$$(cat $(DIAGRAM_HASH))" \
		|| (echo "docs/architecture changed since docs/diagrams was exported; run 'make diagrams' and commit the result" && exit 1)
	@for view in $$(sed -nE 's/^[[:space:]]*view[[:space:]]+([A-Za-z0-9_]+).*/\1/p' $(DIAGRAM_SOURCES)/*.c4); do \
		test -f docs/diagrams/$$view.png \
			|| { echo "docs/diagrams/$$view.png is missing; run 'make diagrams' and commit the result"; exit 1; }; \
	done
	@tmp=$$(mktemp -d); for f in $(SEQUENCES); do \
		name=$$(basename $$f .sequence.json); \
		$(ARCHIFY) validate sequence $$f --quality showcase --repo-root . || exit 1; \
		$(ARCHIFY) export-svg sequence $$f $$tmp/$$name.svg --theme light --repo-root . > /dev/null || exit 1; \
		cmp -s $$tmp/$$name.svg docs/diagrams/$$name.svg \
			|| { echo "$$f changed since docs/diagrams/$$name.svg was exported; run 'make diagrams' and commit the result"; exit 1; }; \
	done
