"""Synthetic source-system extracts for the fictional retailer *Duka Bora Retail Ltd*.

Everything here is invented. Run it once, then feed the extracts through the pipeline one
ingest date at a time (``make land DT=2026-03-02`` then ``make load DT=2026-03-02``, or ``make ingest FROM=... TO=...``) as if the source systems published nightly.

Sources (same as the module's running case study):
  pos   Till systems in 5 branches. Two POS vendors format values differently (messy on purpose).
  crm   Loyalty CRM. A *daily full export* of every member (so history must be derived).
  erp   Product master (daily full export) and the branch list (published once).
  inv   Nightly stock snapshot per branch x SKU.
  ecom  Online orders (status changes arrive as new rows) -- used from stage 8.

Scripted scenarios you will meet in the stage guides (see docs/data-dictionary.md):
  * Amina Wanjiru (C1001) moves Westlands -> Nyali on 2026-03-15 and buys four baskets (R-1..R-4).
  * C1002's name is misspelt in the CRM until 2026-02-03 (a Type 1 correction, not history).
  * SKU BS-800 is re-categorised on 2026-02-10 (a Type 2 candidate).
  * 2026-02-17: the CRM export shouts (UPPERCASE counties) for one day -> fake SCD versions if you
    build history from Bronze instead of Silver.
  * Late-arriving sales, late-arriving customers, duplicates, invalid rows... see the answer key.

Deterministic: the same ``--seed`` always produces byte-identical files.
"""
from __future__ import annotations

import argparse
import csv
import json
import random
from datetime import date, datetime, timedelta
from pathlib import Path

START = date(2026, 1, 1)
DAYS = 120  # 2026-01-01 .. 2026-04-30
SEED = 42

AMINA_MOVE = date(2026, 3, 15)
BRIAN_FIX = date(2026, 2, 3)
BS800_RECATEGORISE = date(2026, 2, 10)
CRM_GLITCH_DAY = date(2026, 2, 17)

# code, name, town, county, region, format, opened_on, pos_vendor, share of receipts
BRANCHES = [
    ("NBI-01", "Westlands", "Westlands", "Nairobi", "Nairobi Metro", "hypermarket", "2018-03-01", "v1", 0.40),
    ("MSA-01", "Nyali", "Nyali", "Mombasa", "Coast", "hypermarket", "2019-06-17", "v2", 0.26),
    ("NKR-01", "Nakuru", "Nakuru Town", "Nakuru", "Rift Valley", "express", "2020-09-05", "v1", 0.14),
    ("KSM-01", "Kisumu", "Milimani", "Kisumu", "Nyanza", "express", "2021-02-12", "v2", 0.12),
    ("ELD-01", "Eldoret", "Eldoret Town", "Uasin Gishu", "Rift Valley", "express", "2022-11-21", "v2", 0.08),
]

# sku, name, brand, pack, subcategory, category, department, unit_cost, list_price, perishable, vat_exempt
CORE_PRODUCTS = [
    ("MF-2KG", "Maize Flour 2kg", "Bora Choice", "2kg", "Flours", "Staples", "Food", 140, 170, "N", "Y"),
    ("RC-5KG", "Long-grain Rice 5kg", "Bora Choice", "5kg", "Rice", "Staples", "Food", 960, 1150, "N", "N"),
    ("CO-3L", "Cooking Oil 3L", "Savanna", "3L", "Cooking Oils", "Staples", "Food", 740, 890, "N", "N"),
    ("MK-500", "Fresh Milk 500ml", "Pwani Fresh", "500ml", "Milk", "Dairy", "Food", 46, 60, "Y", "Y"),
    ("BS-800", "Bar Soap 800g", "Kilele", "800g", "Bar Soaps", "Household", "Home", 190, 250, "N", "N"),
    ("PH-X1", "Smartphone X1", "Zuri", "1 unit", "Smartphones", "Electronics", "Electronics", 11800, 14500, "N", "N"),
]
MORE_PRODUCTS = [
    ("WF-2KG", "Wheat Flour 2kg", "Bora Choice", "2kg", "Flours", "Staples", "Food", 150, 190, "N", "N"),
    ("SG-1KG", "Sugar 1kg", "Bora Choice", "1kg", "Sugar", "Staples", "Food", 125, 160, "N", "Y"),
    ("SL-500", "Table Salt 500g", "Bora Choice", "500g", "Salt", "Staples", "Food", 28, 40, "N", "Y"),
    ("SP-400", "Spaghetti 400g", "Savanna", "400g", "Pasta", "Staples", "Food", 90, 120, "N", "N"),
    ("BN-1KG", "Dry Beans 1kg", "Bora Choice", "1kg", "Pulses", "Staples", "Food", 160, 210, "N", "Y"),
    ("TL-250", "Tea Leaves 250g", "Kilele", "250g", "Tea", "Beverages", "Food", 95, 130, "N", "N"),
    ("CF-100", "Instant Coffee 100g", "Kilele", "100g", "Coffee", "Beverages", "Food", 270, 350, "N", "N"),
    ("SD-500", "Soda 500ml", "Savanna", "500ml", "Soft Drinks", "Beverages", "Food", 48, 70, "N", "N"),
    ("WT-15L", "Drinking Water 1.5L", "Pwani Fresh", "1.5L", "Water", "Beverages", "Food", 52, 80, "N", "N"),
    ("JC-1L", "Mango Juice 1L", "Pwani Fresh", "1L", "Juice", "Beverages", "Food", 160, 220, "N", "N"),
    ("YG-500", "Yoghurt 500ml", "Pwani Fresh", "500ml", "Yoghurt", "Dairy", "Food", 78, 110, "Y", "N"),
    ("BT-250", "Butter 250g", "Pwani Fresh", "250g", "Butter", "Dairy", "Food", 240, 330, "Y", "N"),
    ("EG-30", "Eggs Tray of 30", "Savanna", "30 pcs", "Eggs", "Dairy", "Food", 400, 480, "Y", "Y"),
    ("BA-1KG", "Bananas 1kg", "Local Farm", "1kg", "Fruit", "Fresh Produce", "Food", 80, 120, "Y", "Y"),
    ("TM-1KG", "Tomatoes 1kg", "Local Farm", "1kg", "Vegetables", "Fresh Produce", "Food", 55, 90, "Y", "Y"),
    ("ON-1KG", "Onions 1kg", "Local Farm", "1kg", "Vegetables", "Fresh Produce", "Food", 65, 100, "Y", "Y"),
    ("SW-BN", "Sukuma Wiki Bunch", "Local Farm", "1 bunch", "Vegetables", "Fresh Produce", "Food", 15, 30, "Y", "Y"),
    ("PT-2KG", "Potatoes 2kg", "Local Farm", "2kg", "Vegetables", "Fresh Produce", "Food", 120, 170, "Y", "Y"),
    ("DT-1KG", "Laundry Detergent 1kg", "Kilele", "1kg", "Detergents", "Household", "Home", 270, 360, "N", "N"),
    ("TS-10", "Toilet Tissue 10-pack", "Kilele", "10 pcs", "Paper", "Household", "Home", 330, 450, "N", "N"),
    ("BL-1L", "Bleach 1L", "Kilele", "1L", "Cleaning", "Household", "Home", 130, 190, "N", "N"),
    ("DS-500", "Dish Soap 500ml", "Kilele", "500ml", "Cleaning", "Household", "Home", 105, 150, "N", "N"),
    ("TP-100", "Toothpaste 100ml", "Zuri", "100ml", "Oral Care", "Personal Care", "Health & Beauty", 150, 210, "N", "N"),
    ("BLO-400", "Body Lotion 400ml", "Zuri", "400ml", "Skin Care", "Personal Care", "Health & Beauty", 310, 420, "N", "N"),
    ("DEO-150", "Deodorant 150ml", "Zuri", "150ml", "Fragrance", "Personal Care", "Health & Beauty", 270, 380, "N", "N"),
    ("BK-250", "Biscuits 250g", "Savanna", "250g", "Biscuits", "Snacks", "Food", 62, 90, "N", "N"),
    ("CR-100", "Crisps 100g", "Savanna", "100g", "Crisps", "Snacks", "Food", 40, 60, "N", "N"),
    ("NT-200", "Roasted Peanuts 200g", "Savanna", "200g", "Nuts", "Snacks", "Food", 85, 120, "N", "N"),
    ("CH-USB", "Phone Charger USB-C", "Zuri", "1 unit", "Accessories", "Electronics", "Electronics", 420, 580, "N", "N"),
    ("EP-1", "Earphones", "Zuri", "1 unit", "Accessories", "Electronics", "Electronics", 650, 900, "N", "N"),
    ("BT-AAA", "AAA Batteries 4-pack", "Zuri", "4 pcs", "Accessories", "Electronics", "Electronics", 140, 200, "N", "N"),
]
CATEGORY_WEIGHT = {
    "Staples": 3.0, "Dairy": 2.0, "Beverages": 2.0, "Fresh Produce": 2.5, "Household": 1.0,
    "Personal Care": 0.8, "Snacks": 1.2, "Electronics": 0.05,
}
# core SKUs keep a constant price so the scripted Amina baskets always add up
PRICE_RISE_1 = ("2026-02-01", 1.06, ["SG-1KG", "WF-2KG", "SD-500", "EG-30", "TM-1KG"])
PRICE_RISE_2 = ("2026-03-15", 1.04, ["TL-250", "DT-1KG", "BK-250", "ON-1KG"])

# town, county, region
TOWNS = [
    ("Westlands", "Nairobi", "Nairobi Metro"), ("Kasarani", "Nairobi", "Nairobi Metro"),
    ("Ruiru", "Kiambu", "Nairobi Metro"), ("Nyali", "Mombasa", "Coast"), ("Bamburi", "Mombasa", "Coast"),
    ("Nakuru Town", "Nakuru", "Rift Valley"), ("Naivasha", "Nakuru", "Rift Valley"),
    ("Milimani", "Kisumu", "Nyanza"), ("Kondele", "Kisumu", "Nyanza"),
    ("Eldoret Town", "Uasin Gishu", "Rift Valley"), ("Langas", "Uasin Gishu", "Rift Valley"),
]
BRANCH_TOWN_WEIGHT = {"Westlands": 5, "Kasarani": 3, "Ruiru": 2, "Nyali": 4, "Bamburi": 2, "Nakuru Town": 2,
                      "Naivasha": 1, "Milimani": 2, "Kondele": 1, "Eldoret Town": 1, "Langas": 1}
FIRST = ["Amina", "Brian", "Carol", "Wanjiru", "Otieno", "Achieng", "Kamau", "Njeri", "Mwangi", "Akinyi",
         "Kiptoo", "Chebet", "Hassan", "Fatuma", "Juma", "Zawadi", "Baraka", "Imani", "Faith", "Peter",
         "Grace", "Samuel", "Mercy", "Joseph", "Esther", "Daniel", "Lucy", "David", "Ruth", "Moses"]
LAST = ["Wanjiru", "Otieno", "Muthoni", "Kamau", "Odhiambo", "Kiprop", "Mwangi", "Njoroge", "Achieng",
        "Hassan", "Wafula", "Cheruiyot", "Mutua", "Omondi", "Kariuki", "Chebet", "Naliaka", "Barasa", "Ali", "Rono"]
TIERS = ["Basic", "Silver", "Gold"]


# --------------------------------------------------------------------------- helpers
def e164_to_national_spaced(p: str) -> str:
    n = "0" + p[4:]  # +254712345678 -> 0712345678
    return f"{n[:4]} {n[4:7]} {n[7:]}"


def fmt_money(value: float, vendor: str, rng: random.Random) -> str:
    if vendor == "v1":
        return f"KES {value:.2f}" if rng.random() < 0.7 else f"{value:.2f}"
    return f"{value:,.0f}" if float(value).is_integer() else f"{value:,.2f}"


def fmt_payment(p: str, vendor: str, rng: random.Random) -> str:
    if vendor == "v1":
        return p
    return rng.choice([p.lower(), p.capitalize(), p])


def fmt_ts(ts: datetime, vendor: str, rng: random.Random) -> str:
    if vendor == "v1":
        sep = "T" if rng.random() < 0.25 else " "
        return ts.strftime(f"%Y-%m-%d{sep}%H:%M:%S")
    return ts.strftime("%d/%m/%Y %H:%M")  # documented DAY-first


def fmt_phone(p: str, vendor: str) -> str:
    if not p:
        return ""
    return e164_to_national_spaced(p) if vendor == "v1" else p


def write_csv(path: Path, header: list[str], rows: list[list]) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)
    return len(rows)


# --------------------------------------------------------------------------- simulation
class World:
    def __init__(self, seed: int):
        self.rng = random.Random(seed)
        self.products: dict[str, dict] = {}
        for t in CORE_PRODUCTS + MORE_PRODUCTS:
            self.products[t[0]] = dict(zip(
                ["sku", "product_name", "brand", "pack_size", "subcategory", "category", "department",
                 "unit_cost", "list_price", "is_perishable", "is_vat_exempt"], t))
        self.customers: dict[str, dict] = {}
        self.stock: dict[tuple[str, str], int] = {}
        self.receipt_counter = {b[0]: 0 for b in BRANCHES}
        self.txn_counter = 0
        self.order_counter = 0
        self.deferred_pos: dict[date, list[list]] = {}
        self.ecom_open: dict[int, dict] = {}
        self.faults: dict[str, list] = {k: [] for k in (
            "duplicate_lines", "missing_branch", "negative_qty_without_return", "invalid_payment",
            "unknown_sku", "valid_returns", "late_arriving_pos_lines", "late_arriving_customers")}
        self.sku_list = sorted(self.products)
        self.sku_weights = [CATEGORY_WEIGHT[self.products[s]["category"]] for s in self.sku_list]
        self._seed_customers()

    # --- customers
    def _new_customer(self, cid, name, phone, town, tier, created, consent="Y", visible_from=None):
        t = next(x for x in TOWNS if x[0] == town)
        self.customers[cid] = {
            "customer_id": cid, "full_name": name, "phone_number": phone, "town": t[0], "county": t[1],
            "loyalty_tier": tier, "marketing_consent": consent,
            "date_of_birth": f"{self.rng.randint(1958, 2004)}-{self.rng.randint(1, 12):02d}-{self.rng.randint(1, 28):02d}",
            "signup_channel": self.rng.choice(["in_store", "in_store", "online", "app"]),
            "created_at": created.isoformat(), "visible_from": visible_from or created,
        }

    def _seed_customers(self):
        self._new_customer("C1001", "Amina Wanjiru", "+254712345678", "Westlands", "Gold", date(2024, 6, 1))
        self._new_customer("C1002", "Brain Otieno", "+254733111222", "Nyali", "Silver", date(2024, 9, 10))
        self._new_customer("C1003", "Carol Muthoni", "+254722080111", "Ruiru", "Basic", date(2025, 2, 14))
        towns = [t[0] for t in TOWNS]
        weights = [BRANCH_TOWN_WEIGHT[t] for t in towns]
        for n in range(4, 201):
            cid = f"C{1000 + n}"
            name = f"{self.rng.choice(FIRST)} {self.rng.choice(LAST)}"
            created = date(2024, 1, 1) + timedelta(days=self.rng.randint(0, 720))
            self._new_customer(cid, name, f"+254700{100000 + n}", self.rng.choices(towns, weights)[0],
                               self.rng.choices(TIERS, [6, 3, 1])[0], created,
                               consent="Y" if self.rng.random() < 0.8 else "N")
        self.next_customer_no = 201
        self.delayed_join_days = {20, 45, 80}  # day index of customers the CRM only exports 2 days late

    # --- daily events
    def apply_product_events(self, d: date):
        for when, factor, skus in (PRICE_RISE_1, PRICE_RISE_2):
            if d.isoformat() == when:
                for sku in skus:
                    p = self.products[sku]
                    p["list_price"] = round(p["list_price"] * factor)
                    p["unit_cost"] = round(p["unit_cost"] * factor)
        if d == BS800_RECATEGORISE:
            self.products["BS-800"].update(category="Personal Care", department="Health & Beauty")

    def apply_customer_events(self, d: date, day_index: int):
        towns = [t[0] for t in TOWNS]
        # scripted
        if d == AMINA_MOVE:
            self._move("C1001", "Nyali")
        if d == BRIAN_FIX:
            self.customers["C1002"]["full_name"] = "Brian Otieno"
        # random drift (never touches the scripted customers)
        for cid in sorted(self.customers):
            if cid in ("C1001", "C1002") or self.customers[cid]["created_at"] > d.isoformat():
                continue
            r = self.rng.random()
            c = self.customers[cid]
            if r < 0.002:
                c["loyalty_tier"] = self.rng.choice([t for t in TIERS if t != c["loyalty_tier"]])
            elif r < 0.0035:
                self._move(cid, self.rng.choice([t for t in towns if t != c["town"]]))
            elif r < 0.0043:
                c["marketing_consent"] = "N" if c["marketing_consent"] == "Y" else "Y"
        # new members (some are exported by the CRM late)
        n_new = 0 if day_index == 0 else self.rng.choice([0, 1, 1, 1, 2])
        if day_index in self.delayed_join_days:
            n_new = max(n_new, 1)
        for k in range(n_new):
            cid = f"C{1000 + self.next_customer_no + 0}"
            no = self.next_customer_no
            self.next_customer_no += 1
            delayed = k == 0 and day_index in self.delayed_join_days
            town = self.rng.choices(towns, [BRANCH_TOWN_WEIGHT[t] for t in towns])[0]
            self._new_customer(cid, f"{self.rng.choice(FIRST)} {self.rng.choice(LAST)}", f"+254700{100000 + no}",
                               town, "Basic", d, visible_from=d + timedelta(days=2) if delayed else d)
            self.customers[cid]["force_purchase_on"] = d if delayed else None
            if delayed:
                self.faults["late_arriving_customers"].append({"customer_id": cid, "joined": d.isoformat(),
                                                               "first_crm_export": (d + timedelta(days=2)).isoformat()})

    def _move(self, cid: str, town: str):
        t = next(x for x in TOWNS if x[0] == town)
        self.customers[cid].update(town=t[0], county=t[1])

    # --- POS
    def _pick_lines(self, n: int):
        picks = []
        for _ in range(n):
            sku = self.rng.choices(self.sku_list, self.sku_weights)[0]
            hi = 1 if sku == "PH-X1" else 4
            picks.append((sku, self.rng.randint(1, hi)))
        return picks

    def _txn(self) -> str:
        self.txn_counter += 1
        return f"TX-{self.txn_counter:07d}"

    def _line_row(self, branch, ts, receipt, line_no, sku, qty, amount, phone, payment, channel, promo, ret, rng_fmt):
        vendor = branch[7]
        return [self._txn(), receipt, str(line_no), branch[0] if vendor == "v1" else branch[0].lower(),
                fmt_ts(ts, vendor, rng_fmt), sku, str(qty), fmt_money(amount, vendor, rng_fmt),
                fmt_phone(phone, vendor), fmt_payment(payment, vendor, rng_fmt), channel, promo, ret]

    def gen_pos_day(self, d: date, day_index: int):
        rng = self.rng
        rows: list[list] = []
        sold: dict[tuple[str, str], int] = {}
        eligible = [c for c in sorted(self.customers) if self.customers[c]["created_at"] <= d.isoformat() and c != "C1001"]
        dow = 1.5 if d.weekday() == 5 else 1.2 if d.weekday() == 6 else 1.0
        month_end = 1.15 if d.day >= 28 else 1.0
        forced = [c for c in eligible if self.customers[c].get("force_purchase_on") == d]
        for branch in BRANCHES:
            n_receipts = max(3, round(100 * branch[8] * dow * month_end * rng.uniform(0.85, 1.15)))
            baskets = [None] * n_receipts
            if branch[0] == "NBI-01":  # delayed-CRM customers shop in Westlands on their join day
                baskets[: len(forced)] = forced
            for who in baskets:
                self.receipt_counter[branch[0]] += 1
                receipt = f"{branch[0].replace('-', '')}-{self.receipt_counter[branch[0]]:06d}"
                hour = rng.choices(range(7, 22), [1, 3, 4, 3, 2, 3, 4, 3, 2, 3, 5, 5, 3, 2, 1])[0]
                ts = datetime(d.year, d.month, d.day, hour, rng.randint(0, 59), rng.randint(0, 59))
                cid = who or (rng.choice(eligible) if rng.random() < 0.45 else None)
                phone = self.customers[cid]["phone_number"] if cid else ""
                pay = rng.choices(["MPESA", "CASH", "CARD", "POINTS"], [55, 30, 10, 5] if cid else [55, 34, 11, 0])[0]
                channel = "TILL" if rng.random() < 0.85 else "SELF_CHECKOUT"
                promo = "Y" if rng.random() < 0.15 else "N"
                for ln, (sku, qty) in enumerate(self._pick_lines(1 + int(rng.expovariate(0.55)) % 6), start=1):
                    price = self.products[sku]["list_price"]
                    amount = round(qty * price * (0.9 if promo == "Y" else 1.0), 2)
                    row = self._line_row(branch, ts, receipt, ln, sku, qty, amount, phone, pay, channel, promo, "", rng)
                    rows.append(row)
                    sold[(branch[0], sku)] = sold.get((branch[0], sku), 0) + qty
        self._add_scripted(d, rows, sold)
        self._add_faults(d, day_index, rows)
        # defer ~1% of lines to tomorrow's batch (late-arriving sales)
        keep, late = [], []
        for r in rows:
            (late if rng.random() < 0.01 and not r[1].startswith("R-") else keep).append(r)
        for r in late:
            self.faults["late_arriving_pos_lines"].append({"txn_id": r[0], "sold_on": d.isoformat(), "arrives_ingest_date": (d + timedelta(days=1)).isoformat()})
        self.deferred_pos.setdefault(d + timedelta(days=1), []).extend(late)
        out = self.deferred_pos.pop(d, []) + keep
        return out, sold

    def _add_scripted(self, d: date, rows: list, sold: dict):
        baskets = {
            date(2026, 1, 12): ("R-1", "NBI-01", 9, 15, {"RC-5KG": 2, "CO-3L": 2, "BS-800": 1, "MF-2KG": 1}),
            date(2026, 2, 20): ("R-2", "NBI-01", 18, 40, {"MF-2KG": 5, "MK-500": 1, "BS-800": 1, "RC-5KG": 1, "CO-3L": 1}),
            date(2026, 3, 28): ("R-3", "MSA-01", 11, 5, {"RC-5KG": 3, "CO-3L": 1, "BS-800": 1, "MF-2KG": 3}),
            date(2026, 4, 5): ("R-4", "MSA-01", 16, 30, {"RC-5KG": 2, "BS-800": 2}),
        }
        if d not in baskets:
            return
        receipt, code, hh, mm, items = baskets[d]
        branch = next(b for b in BRANCHES if b[0] == code)
        ts = datetime(d.year, d.month, d.day, hh, mm, 0)
        for ln, (sku, qty) in enumerate(items.items(), start=1):
            amount = float(qty * self.products[sku]["list_price"])  # no promo: totals must match the module
            rows.append(self._line_row(branch, ts, receipt, ln, sku, qty, amount, "+254712345678", "MPESA", "TILL", "N", "", self.rng))
            sold[(code, sku)] = sold.get((code, sku), 0) + qty

    def _add_faults(self, d: date, day_index: int, rows: list):
        rng = self.rng
        base = [r for r in rows if not r[1].startswith("R-")]
        scheduled = {
            17: "missing_branch", 50: "missing_branch", 91: "missing_branch",
            8: "negative_qty_without_return", 33: "negative_qty_without_return", 61: "negative_qty_without_return", 100: "negative_qty_without_return",
            25: "invalid_payment", 70: "invalid_payment", 105: "invalid_payment",
            12: "unknown_sku", 58: "unknown_sku", 95: "unknown_sku",
        }
        touched = set()
        kind = scheduled.get(day_index)
        if kind and base:
            r = rng.choice(base)
            touched.add(r[0])
            if kind == "missing_branch":
                r[3] = ""
            elif kind == "negative_qty_without_return":
                r[6] = f"-{abs(int(r[6]))}"
            elif kind == "invalid_payment":
                r[9] = "COUPON"
            elif kind == "unknown_sku":
                r[5] = "ZZ-999"
            self.faults[kind].append({"txn_id": r[0], "ingest_date": d.isoformat()})
        # valid returns: negative qty AND the return flag (these must NOT be quarantined)
        for r in base:
            if r[0] not in touched and rng.random() < 0.003:
                r[6] = f"-{abs(int(r[6]))}"
                r[7] = r[7] if r[7].startswith("-") else (f"-{r[7]}" if "KES" not in r[7] else r[7].replace("KES ", "KES -"))
                r[12] = "Y"
                touched.add(r[0])
                self.faults["valid_returns"].append({"txn_id": r[0], "ingest_date": d.isoformat()})
        # duplicates (network retry): exact copy of the line, same txn_id
        for r in base:
            if r[0] not in touched and rng.random() < 0.004:
                rows.append(list(r))
                self.faults["duplicate_lines"].append({"txn_id": r[0], "ingest_date": d.isoformat()})

    # --- inventory / ecommerce
    def gen_inventory(self, d: date, sold: dict):
        rows = []
        for b in BRANCHES:
            for sku in self.sku_list:
                key = (b[0], sku)
                qty = self.stock.get(key)
                if qty is None:
                    qty = self.rng.randint(80, 300)
                qty = max(0, qty - sold.get(key, 0))
                if qty < 40 and self.rng.random() < 0.5:
                    qty += 150
                self.stock[key] = qty
                rows.append([d.isoformat(), b[0], sku, qty, self.products[sku]["unit_cost"]])
        return rows

    def gen_ecom(self, d: date):
        rng = self.rng
        orders, lines = [], []
        # existing open orders move one step when their delay has elapsed
        for oid in sorted(list(self.ecom_open)):
            o = self.ecom_open[oid]
            status, delay = o["next"][0]
            if (d - o["last_change"]).days >= max(1, delay):
                ts = datetime(d.year, d.month, d.day, rng.randint(8, 20), rng.randint(0, 59))
                o[f"{status}_at"], o["status"], o["last_change"] = ts, status, d
                o["next"].pop(0)
                orders.append(self._ecom_row(o, d))
                if not o["next"]:
                    del self.ecom_open[oid]
        # new orders placed today
        pool = [c for c in sorted(self.customers) if self.customers[c]["created_at"] <= d.isoformat() and c != "C1001"]
        for _ in range(rng.randint(8, 16)):
            self.order_counter += 1
            oid = 5000 + self.order_counter
            branch = rng.choices(["NBI-01", "MSA-01", "KSM-01"], [6, 3, 1])[0]
            ts = datetime(d.year, d.month, d.day, rng.randint(7, 22), rng.randint(0, 59))
            o = {"order_id": oid, "customer_id": rng.choice(pool), "branch_code": branch, "status": "placed",
                 "placed_at": ts, "paid_at": None, "dispatched_at": None, "delivered_at": None, "last_change": d,
                 "next": [("paid", rng.choice([0, 0, 1])), ("dispatched", rng.choice([1, 2])), ("delivered", rng.choice([1, 2, 3]))]}
            self.ecom_open[oid] = o
            for ln, (sku, qty) in enumerate(self._pick_lines(rng.randint(1, 4)), start=1):
                lines.append([oid, ln, sku, qty, f"{qty * self.products[sku]['list_price']:.2f}"])
            orders.append(self._ecom_row(o, d))
        return orders, lines

    @staticmethod
    def _ecom_row(o: dict, d: date):
        iso = lambda t: t.strftime("%Y-%m-%dT%H:%M:%S+03:00") if t else ""
        return [o["order_id"], o["customer_id"], o["branch_code"], o["status"], iso(o["placed_at"]), iso(o["paid_at"]),
                iso(o["dispatched_at"]), iso(o["delivered_at"]), d.isoformat()]

    # --- exports
    def crm_rows(self, d: date):
        rows = []
        for cid in sorted(self.customers):
            c = self.customers[cid]
            if c["visible_from"] > d:
                continue
            county, town = c["county"], c["town"]
            if d == CRM_GLITCH_DAY:  # vendor glitch: one day of shouting
                county, town = county.upper(), town + " "
            rows.append([cid, c["full_name"], c["phone_number"], town, county, c["loyalty_tier"],
                         c["marketing_consent"], c["date_of_birth"], c["signup_channel"], c["created_at"]])
        return rows

    def erp_rows(self):
        return [[p["sku"], p["product_name"], p["brand"], p["pack_size"], p["category"], p["subcategory"], p["department"],
                 p["unit_cost"], p["list_price"], p["is_perishable"], p["is_vat_exempt"]]
                for p in (self.products[s] for s in self.sku_list)]


HEADERS = {
    ("pos", "sales"): ["txn_id", "receipt_number", "line_number", "branch", "sold_at", "sku", "qty", "amount", "phone", "payment", "channel", "promo", "return_flag"],
    ("crm", "customers"): ["customer_id", "full_name", "phone_number", "town", "county", "loyalty_tier", "marketing_consent", "date_of_birth", "signup_channel", "created_at"],
    ("erp", "products"): ["sku", "product_name", "brand", "pack_size", "category", "subcategory", "department", "unit_cost", "list_price", "is_perishable", "is_vat_exempt"],
    ("erp", "branches"): ["branch_code", "branch_name", "town", "county", "region", "format", "opened_on"],
    ("inv", "stock_levels"): ["snapshot_date", "branch_code", "sku", "qty_on_hand", "unit_cost"],
    ("ecom", "orders"): ["order_id", "customer_id", "branch_code", "status", "placed_at", "paid_at", "dispatched_at", "delivered_at", "updated_at"],
    ("ecom", "order_lines"): ["order_id", "line_number", "sku", "qty", "amount"],
}


def generate(out: Path, start: date = START, days: int = DAYS, seed: int = SEED) -> dict:
    from src.common.config import batch_id  # local import keeps this file runnable on its own

    w = World(seed)
    manifest: dict[str, dict[str, int]] = {}

    def emit(source: str, entity: str, d: date, rows: list):
        path = out / source / entity / f"ingest_date={d.isoformat()}" / f"{batch_id(source, d)}.csv"
        n = write_csv(path, HEADERS[(source, entity)], rows)
        manifest.setdefault(d.isoformat(), {})[f"{source}.{entity}"] = n

    for i in range(days):
        d = start + timedelta(days=i)
        w.apply_product_events(d)
        w.apply_customer_events(d, i)
        pos, sold = w.gen_pos_day(d, i)
        emit("pos", "sales", d, pos)
        emit("crm", "customers", d, w.crm_rows(d))
        emit("erp", "products", d, w.erp_rows())
        if i == 0:
            emit("erp", "branches", d, [list(b[:7]) for b in BRANCHES])
        emit("inv", "stock_levels", d, w.gen_inventory(d, sold))
        orders, lines = w.gen_ecom(d)
        emit("ecom", "orders", d, orders)
        emit("ecom", "order_lines", d, lines)

    out.mkdir(parents=True, exist_ok=True)
    (out / "_manifest.json").write_text(json.dumps(manifest, indent=2, sort_keys=True))
    key = {
        "README": "ANSWER KEY. Try the stage first -- this lists the problems deliberately planted in the data.",
        "scripted": {
            "amina": {"customer_id": "C1001", "moves_on": AMINA_MOVE.isoformat(), "from": "Westlands/Nairobi", "to": "Nyali/Mombasa",
                      "receipts": {"R-1": [4500, "2026-01-12"], "R-2": [3200, "2026-02-20"], "R-3": [5100, "2026-03-28"], "R-4": [2800, "2026-04-05"]},
                      "expected_spend": {"nairobi": 7700, "mombasa": 7900, "total": 15600}},
            "c1002_name_fixed_on": BRIAN_FIX.isoformat(),
            "bs800_recategorised_on": BS800_RECATEGORISE.isoformat(),
            "crm_uppercase_glitch_day": CRM_GLITCH_DAY.isoformat(),
        },
        "faults": w.faults,
    }
    (out / "_faults_answer_key.json").write_text(json.dumps(key, indent=2, sort_keys=True, default=str))
    return manifest


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default="data/extracts")
    ap.add_argument("--start", default=START.isoformat())
    ap.add_argument("--days", type=int, default=DAYS)
    ap.add_argument("--seed", type=int, default=SEED)
    a = ap.parse_args()
    m = generate(Path(a.out), date.fromisoformat(a.start), a.days, a.seed)
    total = sum(sum(v.values()) for v in m.values())
    print(f"Generated {a.days} ingest dates, {total:,} rows -> {a.out}")


if __name__ == "__main__":
    main()
