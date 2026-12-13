"""Unit & end-to-end tests for `analysis/evaluate.py`."""

from __future__ import annotations

import csv
import json
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "analysis"))

import evaluate  # noqa: E402


def _write_synthetic_fixture(input_dir: Path) -> None:
    """Create a complete, physically consistent synthetic input dataset."""
    input_dir.mkdir(parents=True, exist_ok=True)

    scenarios = ["S0", "S1", "S2", "S3", "S4"]
    domains = ["software", "maschine", "anlage", "medizinprodukt"]

    ablation_fields = [
        "scenario",
        "domain",
        "seed",
        "win",
        "insolvent",
        "final_capital",
        "profit",
        "delay_days",
        "quality",
        "tech_debt",
        "open_bugs",
        "cpi",
        "spi",
        "eac",
        "delivered_cod",
        "wall_ms",
    ]
    with (input_dir / "ablation_campaign.csv").open(
        "w", encoding="utf-8", newline=""
    ) as handle:
        writer = csv.DictWriter(handle, fieldnames=ablation_fields)
        writer.writeheader()
        for s_idx, scen in enumerate(scenarios):
            for d_idx, dom in enumerate(domains):
                for seed in (101, 202, 303):
                    win = 1 if (s_idx >= 3 or (s_idx == 2 and seed == 101)) else 0
                    insolvent = 1 if (s_idx <= 1 and seed == 303) else 0
                    cap = 12000.0 + s_idx * 4500.0 - d_idx * 1200.0 + (seed % 50) * 40.0
                    if insolvent:
                        cap = -1500.0
                    writer.writerow(
                        {
                            "scenario": scen,
                            "domain": dom,
                            "seed": seed,
                            "win": win,
                            "insolvent": insolvent,
                            "final_capital": f"{cap:.2f}",
                            "profit": f"{cap - 10000.0:.2f}",
                            "delay_days": f"{max(0.0, 22.0 - s_idx * 4.2 + d_idx * 1.5):.2f}",
                            "quality": f"{62.0 + s_idx * 6.5:.2f}",
                            "tech_debt": f"{max(2.0, 30.0 - s_idx * 5.0):.2f}",
                            "open_bugs": max(0, 12 - s_idx * 2),
                            "cpi": f"{0.78 + s_idx * 0.08:.3f}",
                            "spi": f"{0.80 + s_idx * 0.06:.3f}",
                            "eac": f"{35000.0 + d_idx * 5000.0:.2f}",
                            "delivered_cod": f"{180.0 + s_idx * 35.0:.2f}",
                            "wall_ms": f"{12.5 + d_idx * 1.1:.2f}",
                        }
                    )

    knapsack_fields = [
        "instance_id",
        "domain",
        "n_items",
        "capacity",
        "fifo_cod",
        "moscow_cod",
        "wsjf_greedy_cod",
        "pckp_cod",
        "gap_moscow_pct",
        "gap_wsjf_pct",
        "pckp_us",
        "bnb_nodes",
    ]
    with (input_dir / "knapsack_vs_heuristics.csv").open(
        "w", encoding="utf-8", newline=""
    ) as handle:
        writer = csv.DictWriter(handle, fieldnames=knapsack_fields)
        writer.writeheader()
        for idx, dom in enumerate(domains * 3):
            fifo = 120.0 + idx * 5.0
            moscow = 145.0 + idx * 5.0
            wsjf = 162.0 + idx * 5.0
            pckp = 180.0 + idx * 5.0
            writer.writerow(
                {
                    "instance_id": f"INST-{idx:03d}",
                    "domain": dom,
                    "n_items": 16 + idx,
                    "capacity": 40,
                    "fifo_cod": f"{fifo:.2f}",
                    "moscow_cod": f"{moscow:.2f}",
                    "wsjf_greedy_cod": f"{wsjf:.2f}",
                    "pckp_cod": f"{pckp:.2f}",
                    "gap_moscow_pct": f"{100.0 * (pckp - moscow) / pckp:.2f}",
                    "gap_wsjf_pct": f"{100.0 * (pckp - wsjf) / pckp:.2f}",
                    "pckp_us": f"{42.0 + idx * 6.5:.2f}",
                    "bnb_nodes": 25 + idx * 4,
                }
            )

    sweep_fields = [
        "kind",
        "param_a",
        "param_b",
        "gross_vel",
        "net_vel",
        "comm_channels",
        "utilization",
        "wait_multiplier",
        "flow_efficiency",
        "implied_wip",
    ]
    with (input_dir / "brooks_kingman_sweep.csv").open(
        "w", encoding="utf-8", newline=""
    ) as handle:
        writer = csv.DictWriter(handle, fieldnames=sweep_fields)
        writer.writeheader()
        for n in range(2, 11):
            gross = n * 2.4
            net = gross - 0.12 * (n * (n - 1) / 2.0)
            writer.writerow(
                {
                    "kind": "brooks",
                    "param_a": n,
                    "param_b": 1,
                    "gross_vel": f"{gross:.3f}",
                    "net_vel": f"{max(0.5, net):.3f}",
                    "comm_channels": n * (n - 1) // 2,
                    "utilization": "0.80",
                    "wait_multiplier": "1.00",
                    "flow_efficiency": "0.75",
                    "implied_wip": "4.0",
                }
            )
        for rho_pct in range(30, 96, 5):
            rho = rho_pct / 100.0
            wait_mult = rho / (1.0 - rho)
            writer.writerow(
                {
                    "kind": "kingman",
                    "param_a": f"{rho:.2f}",
                    "param_b": "1.0",
                    "gross_vel": "10.0",
                    "net_vel": "8.0",
                    "comm_channels": 0,
                    "utilization": f"{rho:.2f}",
                    "wait_multiplier": f"{wait_mult:.4f}",
                    "flow_efficiency": f"{1.0 / (1.0 + wait_mult):.4f}",
                    "implied_wip": f"{1.0 + wait_mult:.4f}",
                }
            )

    (input_dir / "runtime_determinism_audit.json").write_text(
        json.dumps(
            {
                "roles_checked": 14,
                "determinism_mismatches": 0,
                "p50_cpm_us": 18.4,
                "p50_pckp_us": 58.0,
                "p99_pckp_us": 142.0,
                "sim_days_per_sec": 185000,
                "puzzle_count": 135,
            }
        ),
        encoding="utf-8",
    )

    (input_dir / "meta.json").write_text(
        json.dumps(
            {
                "synthetic": True,
                "flutter_version": "3.47.7",
                "dart_version": "3.13.5",
            }
        ),
        encoding="utf-8",
    )


class TestEvaluateStats(unittest.TestCase):
    def test_percentile_interpolation_and_edge_cases(self) -> None:
        self.assertEqual(evaluate.percentile([], 50), 0.0)
        self.assertEqual(evaluate.percentile([42.0], 95), 42.0)
        self.assertAlmostEqual(evaluate.percentile([10.0, 20.0, 30.0, 40.0], 50), 25.0)
        self.assertAlmostEqual(evaluate.percentile([10.0, 20.0, 30.0, 40.0], 90), 37.0)
        with self.assertRaises(ValueError):
            evaluate.percentile([1.0, 2.0], 101.0)

    def test_compute_stats(self) -> None:
        empty = evaluate.compute_stats([])
        self.assertEqual(empty["count"], 0)
        self.assertEqual(empty["mean"], 0.0)

        st = evaluate.compute_stats([10.0, 20.0, 30.0, 40.0, 50.0])
        self.assertEqual(st["count"], 5)
        self.assertAlmostEqual(st["mean"], 30.0)
        self.assertAlmostEqual(st["median"], 30.0)
        self.assertAlmostEqual(st["p10"], 14.0)
        self.assertAlmostEqual(st["p50"], 30.0)
        self.assertAlmostEqual(st["p90"], 46.0)
        self.assertGreater(st["stdev"], 0.0)


class TestPlausibilityChecksAndEndToEnd(unittest.TestCase):
    def test_end_to_end_valid_fixture_produces_reports_and_4_pngs(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            in_dir = root / "raw"
            proc_dir = root / "processed"
            assets_dir = root / "assets"
            _write_synthetic_fixture(in_dir)

            rc = evaluate.evaluate(in_dir, proc_dir, assets_dir)
            self.assertEqual(rc, 0)

            summary_json_path = proc_dir / "summary.json"
            summary_md_path = proc_dir / "summary.md"
            self.assertTrue(summary_json_path.is_file())
            self.assertTrue(summary_md_path.is_file())

            summary = json.loads(summary_json_path.read_text(encoding="utf-8"))
            self.assertTrue(summary["plausibility_checks"]["all_passed"])
            self.assertEqual(summary["plausibility_checks"]["passed_count"], 5)
            self.assertEqual(summary["ablation"]["total_runs"], 60)

            md_text = summary_md_path.read_text(encoding="utf-8")
            self.assertIn("Automated Plausibility Checks", md_text)
            self.assertIn("S4 Closed-Loop", md_text)

            expected_pngs = [
                "eval_scenario_overview.png",
                "eval_knapsack_cpm_pareto.png",
                "eval_brooks_kingman_roofline.png",
                "eval_evm_timeseries_campaign.png",
            ]
            for name in expected_pngs:
                png_path = assets_dir / name
                self.assertTrue(png_path.is_file(), f"Missing PNG: {name}")
                raw = png_path.read_bytes()
                self.assertGreater(len(raw), 1024)
                self.assertTrue(raw.startswith(b"\x89PNG\r\n\x1a\n"))
                with Image.open(png_path) as im:
                    self.assertEqual(im.size, (1600, 920))

    def test_corrupted_pckp_dominance_fails_exit_1(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            in_dir = root / "raw"
            _write_synthetic_fixture(in_dir)

            knap_path = in_dir / "knapsack_vs_heuristics.csv"
            with knap_path.open("r", encoding="utf-8", newline="") as handle:
                rows = list(csv.DictReader(handle))
            rows[0]["pckp_cod"] = "50.00"  # Lower than fifo_cod
            with knap_path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
                writer.writeheader()
                writer.writerows(rows)

            rc = evaluate.evaluate(in_dir, root / "processed", root / "assets")
            self.assertEqual(rc, 1)
            summary = json.loads(
                (root / "processed" / "summary.json").read_text(encoding="utf-8")
            )
            self.assertFalse(summary["plausibility_checks"]["all_passed"])
            failed = [
                c["id"]
                for c in summary["plausibility_checks"]["checks"]
                if not c["passed"]
            ]
            self.assertIn("pckp_dominance", failed)

    def test_determinism_mismatch_fails_exit_1(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            in_dir = root / "raw"
            _write_synthetic_fixture(in_dir)

            audit_path = in_dir / "runtime_determinism_audit.json"
            audit = json.loads(audit_path.read_text(encoding="utf-8"))
            audit["determinism_mismatches"] = 2
            audit_path.write_text(json.dumps(audit), encoding="utf-8")

            rc = evaluate.evaluate(in_dir, root / "processed", root / "assets")
            self.assertEqual(rc, 1)
            summary = json.loads(
                (root / "processed" / "summary.json").read_text(encoding="utf-8")
            )
            failed = [
                c["id"]
                for c in summary["plausibility_checks"]["checks"]
                if not c["passed"]
            ]
            self.assertIn("determinism_invariant", failed)

    def test_brooks_kingman_violation_fails_check(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            in_dir = root / "raw"
            _write_synthetic_fixture(in_dir)

            sweep_path = in_dir / "brooks_kingman_sweep.csv"
            with sweep_path.open("r", encoding="utf-8", newline="") as handle:
                rows = list(csv.DictReader(handle))
            # Corrupt first brooks comm_channels
            rows[0]["comm_channels"] = "999"
            with sweep_path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
                writer.writeheader()
                writer.writerows(rows)

            rc = evaluate.evaluate(in_dir, root / "processed", root / "assets")
            self.assertEqual(rc, 1)
            summary = json.loads(
                (root / "processed" / "summary.json").read_text(encoding="utf-8")
            )
            failed = [
                c["id"]
                for c in summary["plausibility_checks"]["checks"]
                if not c["passed"]
            ]
            self.assertIn("brooks_kingman_monotonicity", failed)


if __name__ == "__main__":
    unittest.main()
