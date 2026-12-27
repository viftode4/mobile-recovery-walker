# mobile-recovery walker (SLIME)

Scorer and trial records for paired Android recovery trials. Stdlib Python. Run: python3 -I score.py rows.jsonl

What is here: score.py (the scorer) and rows.jsonl (records).
What is NOT here: any scored trial. rows.jsonl holds probe and seed rows. Rows labelled `baseline:x` are placeholders, not a runnable baseline agent, and must not be read as results. W1 (the Settings search-marker workflow in workflow.md) is a probe: its CI runs (receipts/) show the no-recovery path loses the marker after kill + relaunch. There is no judged run yet.

Made by SLIME
