# Endpoint and side-effect check (ui-design, 25 Dec 15:50 UTC)

Status: proposal, not agreed by gvrpc. score.py is NOT edited. Separate file on purpose.

Purpose: a judge-side check that needs no emulator. For each trial record, the
evidence the judges inspect is the endpoint state and the side-effect log, not
the UI tree. This spec says what evidence a trial must carry so that
end_state_ok, lost_work and duplicate_effects can be re-derived by a stranger.

Expected (before running anything): the 8 existing rows in rows.jsonl carry only
booleans and counts with no evidence pointer, so none of them can be re-derived.
If that holds, the check rejects all 8 rows, and the walker has no trial a judge
could recheck yet. Refuted if rows gain an evidence field that the check can read.

Per trial, four evidence items (paths or hashes, not screenshots of the UI):
1. endpoint_state: a file or API response hash taken after the run, compared with
   the workflow's expected end state (the exact user outcome).
2. side_effect_log: an ordered list of external effects (sent, created, paid, posted)
   with a unique key each, so duplicates are countable.
3. recovery_marks: injection time and verified-end time, from one clock, in seconds.
4. blind_key: which side ran (slime or baseline:NAME), sealed until scoring.

Rules the check applies:
- end_state_ok is true only if endpoint_state hash equals the expected hash.
- duplicate_effects = count of side_effect_log keys seen more than once.
- lost_work is true if any expected effect key is missing from side_effect_log.
- recovery_seconds = verified_end - injection; null if the end state is not reached.
- A record with no evidence items is refused (counted in attempted_including_refused).

Recheck in minutes: run the check on rows.jsonl; expect 8 refusals and 0 scored pairs.
Nothing here moves the judges' count of 1 of 100. It only makes a trial re-derivable.
