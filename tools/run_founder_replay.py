#!/usr/bin/env python3
"""Play independent seeded full games using visible controls. Aggregate completed trials."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import secrets
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(["git", "-C", ROOT, *args], text=True).strip()


def read_result(folder):
    rows = [json.loads(line) for line in (folder / "trace.jsonl").read_text().splitlines()]
    first, last = rows[0], rows[-1]
    assert first["kind"] == "run_start" and first["fresh_title"]
    assert last["kind"] == "run_end" and not last["errors"] and last["ending"]
    seen = {r["event"]: r for r in rows if r["kind"] == "story_enter"}
    choices = {r["event"]: r for r in rows if r["kind"] == "story_choice"}
    founded = choices.get("startup_opportunity", {}).get("choice") == 0
    if founded:
        before, after = seen["startup_opportunity"], choices["startup_opportunity"]
        assert after["founded"] and after["money"] - before["money"] == -3_000_000
        assert 97 <= after["week"] <= 144
    sale = "arc_y5_startup_contract_execution_c3" if "arc_y5_startup_offer_c0" in seen else "startup_acquisition_offer"
    offered = sale in seen
    exited = last["ending"] == "startup_exit"
    if offered:
        before, after = seen[sale], choices[sale]
        assert founded and after["choice"] == 0 and after["money"] - before["money"] == 3_200_000_000
        assert choices["startup_opportunity"]["week"] < before["week"]
    assert offered == exited
    peak = max(last["peak_net_won"], max(row["total_assets"] for row in rows))
    net_goal = last["total_assets"] >= 3_000_000_000
    return {"seed":first["seed"], "founded":founded, "offered":offered, "startup_exit":exited,
            "terminal_assets":last["total_assets"], "peak":peak, "peak_goal":peak >= 3_000_000_000,
            "goal":net_goal, "founder_goal":founded and net_goal, "ending":last["ending"], "week":last["week"]}


def play(seed, args, commit, tree, template):
    profile = dict(template, seed=seed, id=f"founder_s{seed:04}")
    folder = args.out / profile["id"]
    folder.mkdir()
    profile_path = folder / "profile.json"
    profile_path.write_text(json.dumps({"profiles":[profile]}, ensure_ascii=False))
    profile_hash = hashlib.sha256(profile_path.read_bytes() + b"\0" + profile["id"].encode()).hexdigest()
    namespace = "GangnamDream_StoryNameplateQA_" + secrets.token_hex(16)
    cmd = [args.godot,"--headless","--fixed-fps","20","--path",args.project,
           "--script","res://tools/StoryNameplateBootstrap.gd","--scene","res://tools/FounderReplay.tscn","--",
           "--profile="+profile["id"],"--profiles="+str(profile_path),"--trace-output="+str(folder/"trace.jsonl"),
           "--candidate-commit="+commit,"--candidate-tree="+tree,"--candidate-dirty=false","--profile-hash="+profile_hash]
    with (folder / "engine.log").open("w") as log:
        subprocess.run(cmd, env={**os.environ, "STORY_NAMEPLATE_QA_NAMESPACE":namespace},
                       stdout=log, stderr=subprocess.STDOUT, check=True, timeout=1200)
    return read_result(folder)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--project", type=Path, default=ROOT, help="imported project, or a founder_offer_cohort.py instrumented QA copy")
    p.add_argument("--godot", default=os.environ.get("GODOT","godot"))
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--start", type=int, default=1)
    p.add_argument("--games", type=int, default=1)
    p.add_argument("--workers", type=int, default=1)
    args = p.parse_args(); args.out=args.out.resolve(); args.project=args.project.resolve()
    if min(args.start,args.games,args.workers) < 1:
        p.error("positive range and worker count required")
    if git("status","--porcelain","--untracked-files=no"):
        p.error("commit the product and probe together before recording a reproducible candidate")
    template = json.loads((ROOT/"tools/full_story_policy_profiles.json").read_text())["profiles"][0]
    template.update(description="창업 준비·현금·투자감각·평판 우선, 지분 20% 인수 수락",
                    choice_policy={"explore_rate":0,"effect_weights":{"investment_skill":5,"money":1,"reputation":4,"health":0.23,"mental":0.3},
                                   "keyword_weights":{"mindset_founder":1000,"startup_founded":1000,"startup_exit":1000,"tendency_found":1000,
                                                      "tendency_invest":-100,"freelance_started":100,"spec_tech_founder":100,"창업":2}},
                    target={},race_bets_per_visit=0,casino_spins_per_visit=0,holdem_hands_per_visit=0)
    commit, tree = git("rev-parse","HEAD"), git("rev-parse","HEAD^{tree}")
    args.out.mkdir(parents=True,exist_ok=True)
    with ThreadPoolExecutor(args.workers) as pool:
        rows = list(pool.map(lambda n:play(n,args,commit,tree,template),range(args.start,args.start+args.games)))
    totals = Counter()
    for r in rows:
        totals.update(k for k in ["founded","offered","startup_exit","goal","peak_goal","founder_goal"] if r[k])
    result = {"commit":commit,"first_seed":args.start,"new_games":len(rows),"counts":dict(totals),"rows":rows}
    (args.out/"summary.json").write_text(json.dumps(result,indent=2)+"\n")
    print("FOUNDER_REPLAY_OK",len(rows),dict(totals))

if __name__ == "__main__":
    main()
