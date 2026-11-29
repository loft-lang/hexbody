# hexbody — geometry-body prototyping harness.
#
# hexbody is a CONSUMER of loft (see CLAUDE.md); it tracks loft's releases, not its desk.
# Override `LOFT=/path/to/loft` (and `LOFT_PATH=/path/to/loft` only when `default/` is not
# beside the binary) for a deliberate test against an unreleased toolchain.
#
# The hex_* family is COMPILED from the registry (loft.toml + loft.lock, like graphics).
# TWO SIBLING WORKING TREES STILL FEED THE GATES as data, and neither is pinned:
#   ../loft-libs-world   READ as source by tests/scale.loft and tests/scope.loft (the constant
#                        register and the seam scan) — keep it on `main`, at the locked releases
#   ../moros             the STORAGE OF RECORD (SPEC L13). tests/palette.loft reads four of its
#                        source files directly, so an uncommitted edit there moves the limit on
#                        M* with no trace in hexbody's history. The gate PRINTS moros's revision
#                        so a green is attributable; it cannot see whether that tree is dirty.
#
# loft.lock pins the registry packages (the hex_* family, graphics/glb/mesh3d) and nothing else.

LOFT      ?= loft
LOFT_PATH ?=
# --lib src/ lets tests/ live outside src/ and still `use` the modules there.  ../loft/lib is NOT
# on the path: nothing in src/ or tests/ imports from it (tests/scope.loft gates exactly that).
FLAGS  := $(if $(strip $(LOFT_PATH)),--path $(LOFT_PATH)) --lib src/

.PHONY: test check shot help

help:
	@echo "make test   run the 24 headless gates in tests/ (--native; MODE=--interpret for bytecode)"
	@echo "make check  compile-check the standalone tools in src/"
	@echo "make shot   render the 12-orientation contact sheet -> /tmp/house12.png"

# The gate. At 3 entries this moved to crawler's tools/run_tests.sh table, as planned.
test:
	@tools/run_tests.sh "$(LOFT)" "$(FLAGS)"

check:
	@$(LOFT) --native --check $(FLAGS) src/corpusgen.loft
	@$(LOFT) --native --check $(FLAGS) src/houseshot.loft

shot:
	@$(LOFT) --ship $(FLAGS) src/houseshot.loft
