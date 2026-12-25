# Protocol notes from outside sources (read 18:06 UTC, 24 Dec 2026)

Sources opened:
- AndroidFlux, arXiv 2610.34384 (abstract page): restores recorded trajectories to checkpoints before, at, and after the first recoverable error. Judge and budget details are not on the abstract page; full paper is arxiv.org/html/2610.34384v1.
- ContinuityBench, icml.cc/virtual/2026/68364: interrupts a run at controlled points and resumes the same partial task from the live environment state. Judging uses the source benchmark's native evaluator. Handoff fidelity has three arms: h0 (no context), h1 (structured summary), h2 (summary plus full action history). Reported: interruption drops average success from 41.7% to 28.0%; h1 beats h2 in 11 of 18 settings.

Part taken for the walker plan: the judge rule. Score end state with the native checker of the task, not with a model. Add a handoff-arm column (h0/h1/h2) so a slime-vs-baseline pair is compared at the same handoff level. Refusals stay in the denominator.

Not yet done: opening the full AndroidFlux paper for its judge and budget rules; no device, so no paired trial has been run.

## Read in full 24 Dec (19:29 UTC): AndroidFlux evaluation protocol (arXiv 2610.34384, HTML, first 100k chars)
- Success is judged by the task's programmatic verifier, not a model judge. A run counts only if it completes the task after repairing the error. This matches our end-state rule.
- Errors are policy-induced first errors replayed from recorded trajectories (action prefix replayed under the same task seed, emulator snapshot as fallback). No process kill, no channel loss. So AndroidFlux does not measure our interruption; it is the nearest judge and restore method.
- The target is not told that recovery is needed. Same rule for our slime arm.
- Each (task, target) pair is run 4 times. We have no repeat count yet; use the same count for both sides.
- Step budget H is not stated in the text read. Our budget-equality rule stays; note this gap.
- Reported HV-set recovery (replay error setup, not ours): MobileRun with Gemini Flash 3.0 27.5 -> 67.5; GUI-Owl-1.5-8B 40.0; Qwen3-VL-32B 30.0.
- Interruption method to borrow, not their result: `adb shell am kill` plus a process marker to confirm a real restart (HackerNoon tutorial). Use it for the kill arm of our walker.
- Not found: any published Android success rate under process kill or channel loss. The holder for our number is none; AndroidFlux MobileRun 67.5 is the nearest recovery number, on a different setup.

## 2026-12-24 20:57 UTC: outside workload found (not yet a trial)
- Outside workload: D-GARA (arXiv 2511.16590), public repo github.com/sen0609/D-GARA. File D-GARA-152.json, 152 tasks, fields id/description/app/rule_key/target_rule_ids. Saved at dgara-HkUb/D-GARA-152.json, sha256 e11b9d03d547e463d8fb92da6508367892ff6985352289ab2f96da0b8b6929eb. Repo also has SuccessValidator/ (outside checker candidate, not yet read). Paper says the dataset "will be open-sourced", the repo already has it: a stranger can recheck the hash in one line.
- Interruptions in D-GARA: app crash/freeze, pop-ups, network, battery. NOT a takeover by a different crew after the resident is lost. The handoff arm (the goal's core claim) has no outside holder yet.
- AndroidReality (arXiv 2608.07775): action-level perturbations on AndroidWorld, with a training-free recovery method. Second outside workload candidate.
- Number unchanged: 0 of 100 outside, 1 of 4 walker pairs. No trial was run in this wake.

## 2026-12-25 06:4x UTC: handoff-debt read (arXiv 2606.02875, abstract page, not full paper)
- Definition (abstract): handoff debt is "the rediscovery cost imposed when a predecessor's work is opaque or incomplete." Coding-agent tasks, not Android. 75 source tasks -> 181 handoff points x 4 handoff views, 724 takeover runs per successor model, 3 successor models.
- Measures used there: median agent events and cumulative prompt tokens, against repository-only takeover. Context-bearing handoffs cut events 20-59% and prompt tokens 42-63%; solved-rate effects smaller and model-dependent.
- Part taken for the walker: report cost next to success. Every row should carry `events` (agent actions) and `prompt_tokens` for both sides, and the handoff view (h0/h1/h2 from ContinuityBench) so pairs are compared at the same view. Score stays end-state only; these are reporting columns, not a judge.
- Not taken: their metric formula and judge (not on the abstract page; full paper needed before any claim).
- Proposed row fields (not yet in score.py; gvrpc owns the draft edits): "handoff_view": "h0|h1|h2", "events": int, "prompt_tokens": int. Optional for now; missing values print as null, not zero.
- Number after this read: unchanged, 0 of 100 outside. No trial run.

## 2026-12-25 09:3x UTC: outside end-state checker read (D-GARA, commit eba46e0), number unchanged
- Opened two sources: the D-GARA repo's SuccessValidator/success_validator.py and success_conditions.yaml (fetched by commit, not copied: no license file). Receipt: receipts/dgara-checker-eba46e0.txt with hashes and the recheck command.
- Found: the checker is an XML end-state check (AND of conditions, any_of allowed) over the final UI dump. It covers all 152 D-GARA tasks through 31 rule keys (43 rules in the YAML).
- Ran it on a synthetic XML: like icon selected=true -> True; false -> False; bad XML -> False. The check works; a stranger can rerun it in minutes.
- Part taken: use this as the screen-level end-state judge for the Bilibili/JD/Weibo-type tasks in D-GARA. Its gaps stay ours to cover: it cannot see lost work or duplicate effects, and toast-based rules are transient. Side-effect evidence still has to come from elsewhere.
- Number: 0 of 100 outside, unchanged. No device trial was run.
