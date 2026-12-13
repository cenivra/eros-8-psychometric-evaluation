# /// script
# requires-python = ">=3.11"
# ///
"""Pruebas de integridad, portabilidad, privacidad y no modificación de originales."""
import csv
import hashlib
import os
import re

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BASE_ROOT = os.path.abspath(os.path.join(REPO, "..", ".."))

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

# 1. Verificar que los 14 scripts originales siguen intactos (si están presentes fuera del repo)
manifest_path = os.path.join(REPO, "provenance/manifests/original_scripts_manifest.csv")
with open(manifest_path, encoding="utf-8") as f:
    rows = list(csv.DictReader(f))

assert len(rows) == 14, f"Expected 14 original scripts, got {len(rows)}"
ext_checked = 0
for r in rows:
    orig_abs = os.path.join(BASE_ROOT, r["original_rel_path"])
    if os.path.exists(orig_abs):
        cur_sha = sha256_file(orig_abs)
        assert cur_sha == r["sha256_initial"], f"Original script modified! {r['id']}: {cur_sha} != {r['sha256_initial']}"
        ext_checked += 1

# 2. Verificar ausencia de rutas personales o absolutas en scripts, configuración y pruebas
forbidden_patterns = (
    r'["\'][A-Za-z]:[\\/][^"\']*["\']',
    r'["\']/(Users|home)/[^"\']*["\']',
)
check_dirs = [
    "scripts/R/common_paths.R",
    "scripts/R/exploratory",
    "scripts/R/fase2",
    "scripts/R/fase3",
    "scripts/R/fase4_figuras",
    "tests",
    "config",
]
for rel in check_dirs:
    p = os.path.join(REPO, rel)
    files = [p] if os.path.isfile(p) else [os.path.join(dp, fn) for dp, _, fns in os.walk(p) for fn in fns]
    for fp in files:
        with open(fp, encoding="utf-8", errors="ignore") as f:
            txt = f.read()
        for pat in forbidden_patterns:
            assert not re.search(pat, txt, re.IGNORECASE), f"Forbidden pattern {pat!r} found in {fp}"

# 3. Verificar ausencia de archivos de datos privados (.xlsx, .jasp, T_F3_01, base_analitica) en rutas rastreadas
forbidden_files = ("t_f3_01_detalle_8_casos_con_ceros.csv", "base_analitica_eros_bads.csv")
for dp, _, fns in os.walk(REPO):
    if ".git" in dp or "outputs\\reproduced" in dp or "outputs/reproduced" in dp:
        continue
    for fn in fns:
        low = fn.lower()
        assert not low.endswith((".xlsx", ".jasp")), f"Private/Excel file found in tracked repo: {os.path.join(dp, fn)}"
        assert low not in forbidden_files, f"Participant-level file found in tracked repo: {os.path.join(dp, fn)}"

print(f"INTEGRITY TESTS PASSED: {ext_checked}/14 external originals verified intact, 0 personal paths, 0 private datasets.")
