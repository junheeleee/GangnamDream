#!/usr/bin/env python3
"""Regression examples for the ORDER-837 policy trace and release-board metrics."""
import csv
import gzip
import io
import json
import lzma
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import full_story_policy_run as policy
import release_gate_board as gates


class PolicyRhythmTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name)
        self.trace = self.folder / "diligent_s01.jsonl"
        self.rows = []
        self.add(1, "run_start", {})
        # Two complete months and an open terminal week. Both offer several
        # buttons. Only W4 contains a decision with distinct consequences.
        for week in range(1, 10):
            self.add(week, "week_open", {"state": {"health": 39, "mental": 60}})
            if week == 9:
                break
            if week in (3, 5, 8):
                event = "health_checkup_00" if week == 5 else "callback"
                self.add(week, "story_enter", {"event_id": event})
            self.add(week, "choice_offer", {"event_id": "offer", "choices": [{}, {}]})
            receipt = {"turn": week, "event_id": "offer", "offered_decision": week == 4}
            self.add(week, "week_close", {"state_after": {"event_log": [receipt]}})
        self.add(240, "run_end", {"status": "pass", "final_state": {"ending_id": "burnout"}})

    def add(self, week, kind, payload):
        self.rows.append(dict(sequence=len(self.rows) + 1, week=week,
                              record_type=kind, payload=payload, candidate_dirty=False,
                              candidate_commit="a" * 40, candidate_tree="b" * 40,
                              profile_id="diligent_s01"))

    def measure(self):
        self.trace.write_bytes(b"".join(json.dumps(r).encode() + b"\n" for r in self.rows))
        return policy.read_trace(self.trace)

    def test_resume_accepts_verified_early_ending_and_archives_partial_attempts(self):
        profile = "diligent_s01"
        schedule = self.folder / "ladder_profiles.json"
        schedule.write_text("{}")
        self.rows[0]["profile_hash"] = policy.profile_hash(profile, schedule)
        result = self.measure()
        self.assertTrue(result["rhythm_trace_complete"])
        result["engine_verified"] = True
        (self.folder / (profile + ".summary.json")).write_text(json.dumps(result))
        with lzma.open(self.trace.with_suffix(".jsonl.xz"), "wb") as stream:
            stream.write(self.trace.read_bytes())
        self.trace.unlink()
        namespace = "GangnamDream_StoryNameplateQA_" + "1" * 32
        log = (f"STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR=/{namespace}\n"
               f"FULL_GAME_RUNTIME_TRACE_RUN_OK profile={profile} exit=0\n")
        for suffix in [".log", ".engine.log"]:
            (self.folder / (profile + suffix)).write_text(log)
        self.assertTrue(policy.resume_ladder_profile(self.folder, profile, "a" * 40, schedule))
        packed = self.trace.with_suffix(".jsonl.xz")
        self.trace.write_bytes(lzma.decompress(packed.read_bytes()))
        packed.unlink()
        self.assertTrue(policy.resume_ladder_profile(self.folder, profile, "a" * 40, schedule))
        self.assertTrue(packed.is_file())
        self.assertFalse(self.trace.is_file())
        with self.assertRaises(ValueError):
            policy.resume_ladder_profile(self.folder, profile, "b" * 40, schedule)
        partial = self.folder / "gamble_s01.jsonl"
        partial.write_text("interrupted")
        self.assertFalse(policy.resume_ladder_profile(self.folder, "gamble_s01", "a" * 40, schedule))
        self.assertEqual(next(self.folder.glob("attempts/gamble_s01/*/*.jsonl")).read_text(), "interrupted")

    def test_capital_checkpoint_uses_closed_month_and_actual_fills(self):
        self.rows = []
        self.add(1, "run_start", {})
        for week in range(1, 50):
            self.add(week, "week_open", {"state": {}})
            if week == 49:
                break
            if week == 31:
                self.add(week, "trading_order", {"side": "mortgage", "filled": False})
            if week == 36:
                self.add(week, "trading_order", {"side": "mortgage", "filled": True, "after": {"loans": {}}})
            if week == 41:
                self.add(week, "story_choice", {"event_id": "arc_sangchul_03_network", "authored_index": 1})
            self.add(week, "week_close", {"state_after": {"market": {
                "net_assets": week * 10, "loans": {"bank": week, "mortgage": 7}}}})
        self.add(240, "run_end", {"status": "pass"})
        self.assertEqual(self.measure()["capital_checkpoints"], {"12": {
            "net_assets": 480, "loans": {"bank": 48, "mortgage": 7},
            "decisions": ["W36 mortgage", "W41 arc_sangchul_03_network[1]"]}})
        self.rows.pop()
        self.assertEqual(self.measure()["capital_checkpoints"], {})

    def test_ladder_schedule_and_lossless_archive(self):
        profiles = policy.build_ladder_profiles(1000)["profiles"]
        self.assertEqual(len({row["id"] for row in profiles}), 1000)
        counts = policy.Counter(row["id"].rsplit("_s", 1)[0] for row in profiles)
        self.assertEqual(set(counts), set(policy.LADDER_POLICIES))
        self.assertEqual(sorted(counts.values()), [166, 166, 167, 167, 167, 167])
        expected = self.measure()
        path = self.trace.with_suffix(".jsonl.xz")
        path.write_bytes(lzma.compress(self.trace.read_bytes(), preset=1))
        self.assertEqual(policy.read_trace(path), expected)

    def test_market_observation_and_order_fills(self):
        self.assertIsNone(self.measure()["market"])
        for row in self.rows:
            if row["record_type"] == "week_open":
                row["payload"]["state"]["market"] = {
                    "market_context": {"crypto_bubble": {"active": row["week"] in (2, 9)},
                                       "gangnam_boom": {"active": row["week"] == 4}},
                    "portfolio": {}, "loans": {}}
        final = self.rows.pop()
        self.add(4, "trading_board_open", {
            "listed": ["gangnam_share"], "market": {"market_context": {"gangnam_boom": {"active": True}}},
            "planned_orders": [["mortgage", "gangnam_share", 0.5]]})
        self.add(4, "trading_order", {"side": "mortgage", "filled": False})
        self.add(4, "trading_order", {"side": "mortgage", "filled": True,
                                      "after": {"loans": {"mortgage": 3_000_000}}})
        self.add(240, "run_end", final["payload"])
        self.assertEqual(self.measure()["market"], {
            "observed_weeks": 8, "mania_weeks": [2], "gangnam_boom_weeks": [4],
            "board_weeks": [4], "order_fills": {"mortgage": 1}, "peak_mortgage": 3_000_000,
            "home_boards": {"listed": 1, "listed_in_boom": 1, "mortgage_planned": 1}})
        next(r for r in self.rows if r["record_type"] == "week_open")["payload"]["state"].pop("market")
        self.assertIsNone(self.measure()["market"])

    def test_terminal_stamp_preserves_legacy_closed_week_metrics(self):
        legacy = self.measure()
        self.assertEqual(self.rows[-1]["record_type"], "run_end")
        self.rows[-1]["week"] = 9
        current = self.measure()
        self.assertNotEqual(current.pop("trace_sha256"), legacy.pop("trace_sha256"))
        self.assertEqual(current, legacy)
        self.assertEqual(legacy["last_week"], 8)

    def test_last_choice_uses_terminal_body_without_settling_an_extra_week(self):
        self.rows.pop()
        self.rows[-1]["payload"]["state"].update(money=40000, total_assets=40000)
        self.add(9, "early_ending", {"ending_id": "burnout", "week": 9,
                 "state": {"turn": 9, "health": 0, "mental": 57, "money": -12000, "total_assets": -12000}})
        self.add(9, "run_end", {"status": "pass", "final_state": {"ending_id": "burnout", "total_assets": -12000}})
        result = self.measure()
        self.assertTrue(result["rhythm_trace_complete"])
        self.assertEqual((result["last_week"], result["terminal_week"]), (8, 9))
        self.assertEqual((result["health_min"], result["mental_min"], result["cash_min"]), (0, 57, -12000))
        self.assertEqual([result["final"][k] for k in ("health", "mental", "money")], [0, 57, -12000])
        self.assertEqual(result["decision_free_months"], [2])
        self.assertEqual(result["longest_body_warning_gap"], 4)
        self.assertIn("| 8 | 9 | burnout |", policy.summary(self.folder))
        self.rows[-2]["payload"]["state"]["turn"] = 8
        self.assertFalse(self.measure()["rhythm_trace_complete"])

    def test_ending_week_needs_a_record_and_legacy_totals_stay_unknown(self):
        self.assertIsNone(self.measure()["terminal_week"])
        self.rows.pop()
        self.add(9, "early_ending", {"ending_id": "mental_break"})
        self.add(240, "run_end", {"status": "pass", "final_state": {"ending_id": "mental_break"}})
        result = self.measure()
        self.assertEqual((result["last_week"], result["terminal_week"]), (8, 9))
        self.assertIsNone(result["final"].get("money"))
        self.assertIsNone(result["cash_min"])

    def test_final_settlement_and_ending_can_share_week_240(self):
        self.rows = []
        self.add(1, "run_start", {})
        for week in range(1, 241):
            self.add(week, "week_open", {"state": {}})
            self.add(week, "week_close", {"state_after": {"total_assets": week, "money": week}})
        self.add(240, "ending_open", {"ending_id": "ordinary_life", "state": {"turn": 241}})
        self.add(240, "run_end", {"status": "pass", "final_state": {"ending_id": "ordinary_life"}})
        result = self.measure()
        self.assertEqual((result["last_week"], result["terminal_week"], result["m60"]), (240, 240, 240))

    def test_terminal_worth_and_lifetime_peak_leave_unsettled_month_empty(self):
        self.rows = []
        self.add(1, "run_start", {})
        for week in range(1, 241):
            self.add(week, "week_open", {"state": {}})
            if week < 240:
                self.add(week, "week_close", {"state_after": {}})
        self.add(240, "early_ending", {"ending_id": "jaehyuk_way", "terminal_receipt": {
            "ending_id": "jaehyuk_way", "ending_net_won": 846_211_043,
            "autosave_sha256": "a" * 64, "last_settled_week": 239}})
        for page in range(6):
            self.add(240, "ending_page", {"page_index": page})
        self.add(240, "run_end", {"status": "pass", "final_state": {
            "total_assets": 846_211_043, "lifetime_peak_net_won": 5_615_050_511}})
        result = self.measure()
        self.assertTrue(result["rhythm_trace_complete"])
        self.assertIsNone(result["m60"])
        self.assertEqual((result["last_week"], result["terminal_week"]), (239, 240))
        self.assertEqual(result["final"]["total_assets"], 846_211_043)
        self.assertEqual(result["final"]["lifetime_peak_net_won"], 5_615_050_511)
        self.assertEqual(result["terminal_receipt"]["autosave_sha256"], "a" * 64)
        (self.folder / "ladder_profiles.json").write_text(json.dumps({
            "profiles": [{"id": "diligent_s01", "seed": 1}]}))
        (self.folder / "diligent_s01.summary.json").write_text(json.dumps({
            **result, "engine_verified": True}))
        self.trace.with_suffix(".jsonl.xz").write_bytes(lzma.compress(self.trace.read_bytes()))
        table = io.StringIO()
        policy.ladder_bands(self.folder, table)
        table.seek(0)
        band = next(csv.DictReader(table, delimiter="\t"))
        self.assertEqual([band[k] for k in ("verified", "early_endings", "w240_before_settlement",
                          "M60_observed", "terminal_net_at_least_3bn", "lifetime_peak_at_least_3bn")],
                         ["1", "0", "1", "0", "0", "1"])
        self.rows[-2]["payload"]["page_index"] = 4
        self.assertFalse(self.measure()["rhythm_trace_complete"])

    def test_closed_weeks_and_real_decisions(self):
        result = self.measure()
        self.assertTrue(result["rhythm_trace_complete"])
        self.assertEqual((result["last_week"], result["longest_gap"], result["gaps_ge4"]), (8, 2, []))
        self.assertEqual(result["decision_free_months"], [2])
        self.assertEqual(result["longest_body_warning_gap"], 4)
        for row in self.rows:
            if row["record_type"] == "week_close":
                del row["payload"]["state_after"]["event_log"][0]["offered_decision"]
        self.assertIsNone(self.measure()["months_no_decision"])

    def test_verified_summary_binds_to_uncompressed_trace(self):
        result = self.measure()
        saved = {"id": "diligent_s01", **result, "engine_verified": True}
        (self.folder / "diligent_s01.summary.json").write_text(json.dumps(saved))
        zipped = self.trace.with_suffix(".jsonl.gz")
        zipped.write_bytes(gzip.compress(self.trace.read_bytes()))
        self.trace.unlink()
        self.assertEqual(policy.read_trace(zipped)["trace_sha256"], result["trace_sha256"])
        self.assertIn("| 통과 |", policy.summary(self.folder))
        self.rows[-1]["payload"]["final_state"]["ending_id"] = "mental_break"
        self.measure()
        self.assertIn("| 미확인 |", policy.summary(self.folder))
        del self.rows[1]
        self.assertFalse(self.measure()["rhythm_trace_complete"])

    @patch.object(gates, "check", return_value=True)
    def test_release_board_distinguishes_unknown_from_zero(self, _check):
        known = {"id": "diligent_s01", "_policy": "diligent", **self.measure(),
                 "engine_verified": True}
        for peak, verdict in [(3, "통과"), (4, "쉼표 확인 필요"), (5, "미통과")]:
            rows = gates.board([{**known, "longest_gap": peak}], "unknown")[0]
            self.assertEqual(next(r[2] for r in rows if r[1].startswith("연속 공백")), verdict)
        for extra in ({"engine_verified": False}, {"rhythm_trace_complete": False}):
            rows = gates.board([{**known, "months_no_decision": 0, **extra}], "unknown")[0]
            self.assertEqual(next(r[2] for r in rows if r[1] == "결정 없는 달 0"), "확인 필요")

    def test_engine_error_after_success_marker(self):
        namespace = "GangnamDream_StoryNameplateQA_" + "0" * 32
        output = (f"STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR={self.folder / namespace}\n"
                  "FULL_GAME_RUNTIME_TRACE_RUN_OK profile=diligent_s01 weeks=240\n")
        console = self.folder / "diligent_s01.log"
        engine = self.folder / "diligent_s01.engine.log"
        console.write_text(output)
        engine.write_text(output)
        self.assertIsNone(policy.engine_failure(self.folder, "diligent_s01", namespace))
        engine.write_text(output + "ERROR: 3 resources still in use at exit\n")
        self.assertIn("resources still in use", policy.engine_failure(
            self.folder, "diligent_s01", namespace))

    def test_boot_failure_keeps_a_summary(self):
        with patch.dict("os.environ", {"GODOT": str(self.folder / "missing-godot")}):
            _, code, _ = policy.run_one("diligent_s01", self.folder, 1)
        self.assertNotEqual(code, 0)
        saved, = gates.load_runs([self.folder])
        self.assertFalse(saved["engine_verified"])
        self.assertTrue(saved["errors"])


if __name__ == "__main__":
    unittest.main()
