#!/usr/bin/env bash
# The headless gate. `make test` delegates here — one table row per gate, same shape as
# crawler's tools/run_tests.sh so the convention reads the same across the org.
#
# Every gate is a loft program that prints a single "<NAME> OK" line and nothing else on
# success. The marker is grepped, not the exit code: a loft program that fails a check
# still exits 0, so the marker IS the pass/fail signal.
#
# Args: [$1 = loft binary] [$2 = loft flags (word-split: --path/--lib …)] [$3 = mode flag]
# Or standalone: ./tools/run_tests.sh [--interpret|--native|--ship]
# Env overrides: MODE=--interpret (or GATE_NO_NATIVE=1 -> --interpret); default is --native.
set -u
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
if [ "${1-}" = "--interpret" ] || [ "${1-}" = "--native" ] || [ "${1-}" = "--ship" ]; then
  MODE="$1"
  LOFT="${LOFT:-loft}"
  FLAGS="${FLAGS:---lib src/}"
else
  LOFT="$(trim "${1:-${LOFT:-loft}}")"
  FLAGS="${2---lib src/}"
  if [ -n "${3-}" ]; then
    MODE="$3"
  elif [ -n "${GATE_NO_NATIVE:-}" ]; then
    MODE="--interpret"
  else
    MODE="${MODE:---native}"
  fi
fi

# run <src-file> <ok-marker> <log> <fail-text> <label>
run() {
  echo "  $5"
  # shellcheck disable=SC2086  # FLAGS must word-split into --path/--lib
  "$LOFT" "$MODE" $FLAGS "$1" | tee "$3"
  grep -q "$2" "$3" || { echo "    FAIL: $4"; exit 1; }
}

# run_red <src-file> <red-marker> <ok-marker> <log> <label>
#
# A gate written BEFORE its subject exists (DESIGN.md 8.0: `rt_trip` is written before `rebuild`).
# It must be RED — and red for the STATED reason, not because it crashed — until the step that
# turns it green. Asserting the redness means the gate still RUNS every time (it cannot rot), and
# if it ever goes green by accident the runner FAILS and demands the row be promoted to the table.
run_red() {
  echo "  $5"
  # shellcheck disable=SC2086
  "$LOFT" "$MODE" $FLAGS "$1" | tee "$4"
  if grep -q "$3" "$4"; then
    echo "    FAIL: this gate is GREEN — move its row from run_red into the table"; exit 1
  fi
  grep -q "$2" "$4" || { echo "    FAIL: red for the WRONG reason (expected: $2)"; exit 1; }
  echo "    RED, as expected — $2"
}

# table <<EOF — file|marker|log|fail-text|label  (order = execution order)
table() {
  while IFS='|' read -r file marker log fail label; do
    [ -n "$file" ] || continue
    run "$file" "$marker" "$log" "$fail" "$label"
  done
}

# tests/foxel.loft writes HXF documents to /tmp. `doc_write` APPENDS (the gate's section 0 gates
# exactly this), so a file left by a previous run would be read INSTEAD of the one just written.
# Clearing them here keeps that hazard confined to the section that measures it.
rm -f /tmp/hexbody-foxel-*.hxf

table <<'EOF'
tests/form.loft|FORM OK|/tmp/hexbody_form.log|headings|[1/24] the 12 headings, the exact rotation and reflection (S0/S1) ...
tests/wall.loft|WALL OK|/tmp/hexbody_wall.log|walls|[2/24] the 24-direction wall: edge table, foxel write, mesh evaluation ...
tests/box.loft|BOX OK|/tmp/hexbody_box.log|boxes|[3/24] the box in 12 directions, thin wall and thick wall ...
tests/census.loft|CENSUS OK|/tmp/hexbody_census.log|census|[4/24] the census, grown by level: law F decided at levels 1-3 ...
tests/text.loft|TEXT OK|/tmp/hexbody_text.log|text|[5/24] the canonical text: write(read(T)) = T byte-for-byte ...
tests/house.loft|HOUSE OK|/tmp/hexbody_house.log|house|[6/24] floor/walls/openings/roof at all 12 orientations ...
tests/surface.loft|SURFACE OK|/tmp/hexbody_surface.log|wall surface|[7/24] the wall surface by averaging: exact direction, exact bands ...
tests/arc.loft|ARC OK|/tmp/hexbody_arc.log|arcs|[8/24] the round tower + the doored tower: centre exact, radius a shell, a door is one arc ...
tests/combine.loft|COMBINE OK|/tmp/hexbody_combine.log|combine|[9/24] two stencils adjacent: union-then-cut is order-free, the shared edge fuses (A8) ...
tests/seam.loft|SEAM OK|/tmp/hexbody_seam.log|frame seam|[10/24] the frame seam: ε_seam is machine-ε and confined, κ counted, arbitration order-free (K1/K2) ...
tests/arb.loft|ARB OK|/tmp/hexbody_arb.log|nearest surface|[11/24] cut_arb: each boundary edge → its nearest analytic surface, order-free, ties to lower id (A8) ...
tests/line.loft|LINE OK|/tmp/hexbody_line.log|linework|[12/24] stencil against linework: the cut spans domains A/B, a world line recovers eave_spread 0 (A8) ...
tests/level.loft|LEVEL OK|/tmp/hexbody_level.log|levels|[13/24] the bridge guarantee: different levels never fuse, arbitrate or contend (A8) ...
tests/terrain.loft|TERRAIN OK|/tmp/hexbody_terrain.log|terrain|[14/24] seating on terrain: the height slot is orthogonal, the residual is flagged (A8, OD-4) ...
tests/embed.loft|EMBED OK|/tmp/hexbody_embed.log|embedded linework|[15/24] OD-13: a stencil carrying an in-between wall — footprint and rebuild untouched ...
tests/censusb.loft|CENSUSB OK|/tmp/hexbody_censusb.log|domain-B census|[16/24] rt_census_b: the period cost table over D — 3 classes, 3 axes, and delta decides linking ...
tests/flip.loft|FLIP OK|/tmp/hexbody_flip.log|orientations|[17/24] linework under the 12 orientations: the segment mirror rule, in-between included (law G) ...
tests/fit.loft|FIT OK|/tmp/hexbody_fit.log|doorstep|[18/24] the doorstep for features, arcs, levels and terrain: accepts exactly what recovers (K-FIT) ...
tests/palette.loft|PALETTE OK|/tmp/hexbody_palette.log|palette|[19/24] the palette seam: moros's schema checked every run, and an opening is never 'no wall' ...
tests/foxel.loft|FOXEL OK|/tmp/hexbody_foxel.log|foxel storage|[20/24] the foxel as a STORAGE format: all six slots cross, X15's lossy path is the control ...
tests/scope.loft|SCOPE OK|/tmp/hexbody_scope.log|the seam|[21/24] SPEC L6: the seam runs one way — no consumer import, no settlement vocabulary in src/ ...
tests/scale.loft|SCALE OK|/tmp/hexbody_scale.log|the scale ladder|[22/24] SPEC L8: the ladder is exact to 1 ulp, every float const is registered, no truncated copy ...
tests/joint.loft|JOINT OK|/tmp/hexbody_joint.log|the moving body|[23/24] SPEC I6/G1: a pose is a pure function of joint values; wheel angle = travel/radius, skid machine-eps ...
tests/trip.loft|TRIP OK|/tmp/hexbody_trip.log|round trip|[24/24] rt_trip: write(rebuild(draw(read(T)))) == T over corpus a1+a2+a3, 119 entries ...
EOF

echo "  PASS"
