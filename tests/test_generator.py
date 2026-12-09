"""Sanity checks for the synthetic Duka Bora extracts (run: ``make test``)."""
from __future__ import annotations

import csv
import hashlib
import json
from datetime import date
from pathlib import Path

import pytest

from src.generator.generate import generate


@pytest.fixture(scope="module")
def extracts(tmp_path_factory) -> Path:
    out = tmp_path_factory.mktemp("extracts")
    generate(out)
    return out


def rows(path: Path) -> list[dict]:
    with path.open(newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def pos_file(root: Path, d: str) -> Path:
    return root / "pos" / "sales" / f"ingest_date={d}" / f"pos_{d.replace('-', '')}_01.csv"


def crm_file(root: Path, d: str) -> Path:
    return root / "crm" / "customers" / f"ingest_date={d}" / f"crm_{d.replace('-', '')}_01.csv"


def digest(root: Path) -> str:
    h = hashlib.sha256()
    for p in sorted(root.rglob("*.csv")):
        h.update(p.read_bytes())
    return h.hexdigest()


def test_deterministic(tmp_path, extracts):
    other = tmp_path / "again"
    generate(other)
    assert digest(other) == digest(extracts)


def test_one_ingest_date_per_day(extracts):
    assert len(list((extracts / "pos" / "sales").iterdir())) == 120


def test_amina_receipts_add_up_to_the_module_numbers(extracts):
    expected = {"2026-01-12": ("R-1", 4500), "2026-02-20": ("R-2", 3200), "2026-03-28": ("R-3", 5100), "2026-04-05": ("R-4", 2800)}
    for d, (receipt, total) in expected.items():
        lines = [r for r in rows(pos_file(extracts, d)) if r["receipt_number"] == receipt]
        assert lines, receipt
        got = sum(float(r["amount"].replace("KES", "").replace(",", "")) for r in lines)
        assert got == total, (receipt, got)


def test_amina_moves_on_15_march(extracts):
    before = next(r for r in rows(crm_file(extracts, "2026-03-14")) if r["customer_id"] == "C1001")
    after = next(r for r in rows(crm_file(extracts, "2026-03-15")) if r["customer_id"] == "C1001")
    assert (before["town"], before["county"]) == ("Westlands", "Nairobi")
    assert (after["town"], after["county"]) == ("Nyali", "Mombasa")


def test_amina_is_the_only_customer_shopping_with_her_phone(extracts):
    n = 0
    for p in (extracts / "pos" / "sales").rglob("*.csv"):
        for r in rows(p):
            digits = "".join(ch for ch in r["phone"] if ch.isdigit())
            if digits.endswith("712345678"):
                n += 1
                assert r["receipt_number"].startswith("R-")
    assert n == 15  # 4 + 5 + 4 + 2 lines across R-1..R-4


def test_pos_formats_are_messy_on_purpose(extracts):
    sample = rows(pos_file(extracts, "2026-03-02"))
    assert {r["branch"] for r in sample} & {"NBI-01", "nbi-01", "msa-01", "MSA-01"}
    assert any("/" in r["sold_at"] for r in sample)  # day-first vendor
    assert any(r["amount"].startswith("KES") for r in sample)
    assert any("," in r["amount"] for r in sample) or any(float(r["amount"].replace("KES", "").replace(",", "")) < 1000 for r in sample)


def test_faults_are_planted_and_documented(extracts):
    key = json.loads((extracts / "_faults_answer_key.json").read_text())
    f = key["faults"]
    assert len(f["missing_branch"]) == 3
    assert len(f["negative_qty_without_return"]) == 4
    assert len(f["invalid_payment"]) == 3
    assert len(f["unknown_sku"]) == 3
    assert len(f["late_arriving_customers"]) == 3
    assert len(f["duplicate_lines"]) > 0 and len(f["valid_returns"]) > 0


def test_crm_glitch_day_shouts(extracts):
    glitch = rows(crm_file(extracts, "2026-02-17"))
    assert all(r["county"] == r["county"].upper() for r in glitch)
    normal = rows(crm_file(extracts, "2026-02-18"))
    assert any(r["county"] != r["county"].upper() for r in normal)


def test_brian_name_fixed_on_3_feb(extracts):
    name = lambda d: next(r["full_name"] for r in rows(crm_file(extracts, d)) if r["customer_id"] == "C1002")
    assert name("2026-02-02") == "Brain Otieno"
    assert name("2026-02-03") == "Brian Otieno"


def test_bar_soap_recategorised(extracts):
    cat = lambda d: next(r["category"] for r in rows(extracts / "erp" / "products" / f"ingest_date={d}" / f"erp_{d.replace('-', '')}_01.csv") if r["sku"] == "BS-800")
    assert cat("2026-02-09") == "Household"
    assert cat("2026-02-10") == "Personal Care"
