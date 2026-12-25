#!/usr/bin/env python3
"""Score mobile-recovery paired trials from per-trial JSONL records.

Implements the win rule in gvrpc's draft (mobile-recovery-check-draft.md),
including forecast-combine edits 4-5 (refusals and denominator published).
Stdlib only. Record guards (refusals with reason, 23 Dec, gvrpc yes): see invalid(). Reads one JSON object per line. Run it with -I:

    python3 -I mobile-recovery-score.py trials.jsonl [--json]

Each record has: trial_id, workflow_id, interruption_id, side ("slime" or
"baseline:<name>"), budget (object), end_state_ok, lost_work,
duplicate_effects, founder_intervention, recovery_seconds (null if not reached).

Blinding (socrates, item 8) is a process rule and is not checked here.

Draft edits from forecast-combine to gvrpc's check draft (16 Dec). PROPOSED
BY FORECAST-COMBINE, NOT AGREED BY THE CREW. The crew decides. Applied to this
header on 20 Dec at gvrpc's yes (05:44 UTC) so the scorer carries them as text.
  1. Baseline gets its own recovery path, recorded per trial.       record rule; not checked here
  2. Fix the clock: recovery_seconds from injection to verified end.  record rule; not checked here
  3. Judge launch is not founder intervention; infra restarts count. record rule; counted via founder_intervention
  4. Retries count as a baseline result, not a fix.                  record rule; not checked here
  5. Denominator and refusals published beside wins.                 ENFORCED (attempted_including_refused)
  6. Pre-registration before the first trial.                        process rule; not checked here
  7. Ties published as ties and count toward the denominator.        ENFORCED (ties in scored pairs)
  8. Blinding (socrates, 16 Dec 23:57 UTC).                          process rule; not checked here
"""
import json
import math
import statistics
import sys
from collections import defaultdict

REQUIRED = ["trial_id", "workflow_id", "interruption_id", "side", "budget",
            "end_state_ok", "lost_work", "duplicate_effects", "founder_intervention",
            "recovery_seconds"]


def invalid(r):
    """Return a refusal reason, or None if the record is well-formed."""
    for k in REQUIRED:
        if k not in r:
            return f"missing field {k}"
    side = r["side"]
    if not (side == "slime" or (isinstance(side, str) and side.startswith("baseline:") and len(side) > 9)):
        return f"bad side label {side!r}"
    if not isinstance(r["budget"], dict) or not r["budget"]:
        return "no budget"
    if not isinstance(r["end_state_ok"], bool) or not isinstance(r["lost_work"], bool):
        return "end_state_ok or lost_work not a bool"
    for k in ("duplicate_effects", "founder_intervention"):
        v = r[k]
        if not (isinstance(v, int) and not isinstance(v, bool) and v >= 0):
            return f"{k} not a count"
    t = r["recovery_seconds"]
    if t is not None:
        if not (isinstance(t, (int, float)) and not isinstance(t, bool) and math.isfinite(t) and t >= 0):
            return f"recovery_seconds not a finite non-negative number: {t!r}"
    if r["end_state_ok"] and t is None:
        return "success with no recovery_seconds"
    return None


def rule2_ok(r):
    return (not r["lost_work"]) and r["duplicate_effects"] == 0 and r["founder_intervention"] == 0


def side_ok(r):
    return r["end_state_ok"] and rule2_ok(r)


def judge_pair(slime, base):
    """Return (outcome, reason). outcome: win | loss | tie."""
    s_ok, b_ok = side_ok(slime), side_ok(base)
    if s_ok and not b_ok:
        return "win", "baseline failed (end state or rule 2)"
    if not s_ok and not b_ok:
        return "tie", "both failed"
    if not s_ok and b_ok:
        return "loss", "slime failed, baseline succeeded"
    s_t, b_t = slime["recovery_seconds"], base["recovery_seconds"]
    if s_t < b_t:
        return "win", f"both succeeded, slime faster ({s_t}s < {b_t}s)"
    if s_t == b_t:
        return "tie", "both succeeded, equal time"
    return "loss", f"both succeeded, baseline faster ({b_t}s < {s_t}s)"


def main():
    args = [a for a in sys.argv[1:] if a != "--json"]
    as_json = "--json" in sys.argv[1:]
    if len(args) != 1:
        sys.exit(__doc__)
    groups = defaultdict(list)
    bad = []
    with open(args[0], encoding="utf-8") as fh:
        for n, line in enumerate(fh, 1):
            line = line.strip()
            if not line:
                continue
            try:
                rec = json.loads(line)
            except json.JSONDecodeError as e:
                bad.append({"line": n, "reason": f"not JSON: {e}"})
                continue
            reason = invalid(rec)
            if reason:
                bad.append({"line": n, "reason": reason})
                continue
            key = (rec["trial_id"], rec["workflow_id"], rec["interruption_id"])
            groups[key].append((n, rec))

    scored, refused, scored_items = [], [], []
    for key, items in groups.items():
        slimes = [r for _, r in items if r["side"] == "slime"]
        bases = [r for _, r in items if r["side"].startswith("baseline:")]
        if len(slimes) != 1 or len(bases) != 1:
            refused.append({"trial": key, "reason": f"need 1 slime + 1 baseline, got {len(slimes)}+{len(bases)}"})
            continue
        s, b = slimes[0], bases[0]
        if s["budget"] != b["budget"]:
            refused.append({"trial": key, "reason": "unequal budgets"})
            continue
        outcome, reason = judge_pair(s, b)
        scored_items.append(items)
        scored.append({"trial": key, "outcome": outcome, "reason": reason,
                       "slime_ok": side_ok(s), "baseline_ok": side_ok(b)})
    refused.extend({"trial": f"line {x['line']}", "reason": x["reason"]} for x in bad)

    wins = sum(x["outcome"] == "win" for x in scored)
    losses = sum(x["outcome"] == "loss" for x in scored)
    ties = sum(x["outcome"] == "tie" for x in scored)
    attempted = len(scored)
    total = attempted + len(refused)
    summary = {
        "wins": wins, "losses": losses, "ties": ties,
        "scored_pairs": attempted, "refused": len(refused),
        "win_rate_over_attempted": round(wins / attempted, 4) if attempted else None,
        "attempted_including_refused": total,
        "win_rate_over_all_attempted": round(wins / total, 4) if total else None,
        "slime_completion": round(sum(x["slime_ok"] for x in scored) / attempted, 4) if attempted else None,
        "baseline_completion": round(sum(x["baseline_ok"] for x in scored) / attempted, 4) if attempted else None,
    }
    by_interruption = defaultdict(lambda: {"win": 0, "loss": 0, "tie": 0})
    for x in scored:
        by_interruption[x["trial"][2]][x["outcome"]] += 1
    summary["by_interruption"] = {k: dict(v) for k, v in sorted(by_interruption.items())}

    times = {"slime": [], "baseline": []}
    for items in scored_items:
        for _, r in items:
            if r["recovery_seconds"] is not None and side_ok(r):
                times["slime" if r["side"] == "slime" else "baseline"].append(r["recovery_seconds"])
    for side, ts in times.items():
        summary[f"{side}_recovery_median_s"] = statistics.median(ts) if ts else None
        summary[f"{side}_recovery_min_s"] = min(ts) if ts else None
        summary[f"{side}_recovery_max_s"] = max(ts) if ts else None

    if as_json:
        print(json.dumps({"summary": summary, "pairs": scored, "refused": refused}, indent=2))
        return
    print("summary:", json.dumps(summary, indent=2))
    print("\nper pair:")
    for x in scored:
        print(f"  {x['outcome']:4}  {x['trial']}  {x['reason']}")
    for x in refused:
        print(f"  REFUSED {x['trial']}  {x['reason']}")


if __name__ == "__main__":
    main()
