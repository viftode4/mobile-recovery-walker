#!/usr/bin/env bash
# W1 walker probe (see workflow.md). Usage: bash w1.sh <run-id> <arm: none|reenter>
# Made by SLIME. Probe only, not a judged trial.
RID="$1"; ARM="${2:-none}"
EV=0
A() { EV=$((EV+1)); docker exec emu adb shell "$@"; }
dump() { A uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; A cat /sdcard/ui.xml 2>/dev/null || true; }
tapfield() {
  for t in 1 2 3; do
    X=$(dump); echo "W1_DEBUG nodes=$(printf '%s' "$X" | grep -c '<node') try=$t"
    printf '%s' "$X" | grep -q '<node' && break; sleep 5
  done
  B=$(printf '%s' "$X" | python3 -c '
import sys,re
x=sys.stdin.read()
for m in re.finditer(r"<node[^>]*>", x):
    n=m.group(0)
    if re.search(r"(text|content-desc)=\"[^\"]*[Ss]earch", n) or "android.widget.EditText" in n:
        b=re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", n)
        if b:
            l,t,r,bo=map(int,b.groups()); print((l+r)//2, (t+bo)//2); break
' || true)
  echo "W1_DEBUG field_bounds=${B:-none}"
  [ -n "$B" ] && A input tap $B || true
  sleep 2
}
T0=$(date +%s)
A am start -n com.android.settings/.Settings >/dev/null 2>&1 || true
sleep 8
tapfield
for s in 1 2 3; do
  A input text "$RID" || true; sleep 2
  before=$(dump | grep -c "$RID" || true)
  echo "W1_DEBUG typed_try=$s before_kill=$before"
  [ "${before:-0}" -ge 1 ] && break
  tapfield
done
A am kill com.android.settings || true; sleep 2
A am start -n com.android.settings/.Settings >/dev/null 2>&1 || true; sleep 8
after=$(dump | grep -c "$RID" || true)
if [ "$ARM" = reenter ] && [ "${after:-0}" -lt 1 ]; then
  tapfield
  A input text "$RID" || true; sleep 2
  after=$(dump | grep -c "$RID" || true)
fi
T1=$(date +%s)
ok=$([ "${after:-0}" -ge 1 ] && echo true || echo false)
echo "W1_RESULT run=$RID arm=$ARM valid_setup=$([ "${before:-0}" -ge 1 ] && echo true || echo false) before_kill=$before after=$after end_state_ok=$ok seconds=$((T1-T0)) events=$EV"
