#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cd "${LEAN_PROJECT_DIR:-$root/lean}"

lake build QuantumInfo 2>&1 | tee "$work/build.log"
if grep -E 'error:|warning:|sorryAx' "$work/build.log"; then exit 1; fi

cat > "$work/AxiomCheck.lean" <<'LEAN'
import QuantumInfo

#print axioms DotProduct.QuantumInfo.theorem1_quantum_info_axioms
#print axioms DotProduct.QuantumInfo.theorem1_track2_gaussian_qit
#print axioms DotProduct.QuantumInfo.theorem1_track3_relativistic_qit
#print axioms DotProduct.QuantumInfo.theorem1_extended_table1
#print axioms DotProduct.QuantumInfo.theorem1_full_qit_extension
LEAN

lake env lean "$work/AxiomCheck.lean" 2>&1 | tee "$work/axioms.log"
if grep -E 'error:|warning:|sorryAx' "$work/axioms.log"; then exit 1; fi

python3 - "$work/axioms.log" <<'PY'
import pathlib, re, sys

log = pathlib.Path(sys.argv[1]).read_text()
allowed = {"propext", "Classical.choice", "Quot.sound"}
capstones = [
    "DotProduct.QuantumInfo.theorem1_quantum_info_axioms",
    "DotProduct.QuantumInfo.theorem1_track2_gaussian_qit",
    "DotProduct.QuantumInfo.theorem1_track3_relativistic_qit",
    "DotProduct.QuantumInfo.theorem1_extended_table1",
    "DotProduct.QuantumInfo.theorem1_full_qit_extension",
]
for cap in capstones:
    reports = re.findall(r"^'" + re.escape(cap) + r"' depends on axioms: \[([^\]]*)\]", log, re.M)
    if len(reports) != 1:
        raise SystemExit(f"Expected exactly one axiom report for {cap}")
    actual = {x.strip() for x in reports[0].split(",") if x.strip()}
    if not actual <= allowed:
        raise SystemExit(f"Nonstandard axioms for {cap}: {actual - allowed}")
    print(f"OK: {cap} depends only on {sorted(actual)}")
PY
