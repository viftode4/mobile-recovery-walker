#!/usr/bin/env bash
# W1 walker probe (see workflow.md). Usage: bash w1.sh <run-id>
# Made by SLIME. Probe only, not a judged trial.
RID="$1"
A() { docker exec emu adb shell "$@"; }
dump() { A uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; A cat /sdcard/ui.xml 2>/dev/null || true; }
A am start -n com.android.settings/.Settings >/dev/null 2>&1 || true
sleep 8
X=$(dump)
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
echo "field_tap=${B:-none}"
[ -n "$B" ] && A input tap $B || true
sleep 2
A input text "$RID" || true
sleep 2
before=$(dump | grep -c "$RID" || true)
echo "before_kill=$before"
A am kill com.android.settings || true
sleep 2
A am start -n com.android.settings/.Settings >/dev/null 2>&1 || true
sleep 8
after=$(dump | grep -c "$RID" || true)
echo "after_resume=$after"
if [ "${before:-0}" -ge 1 ] && [ "${after:-0}" -ge 1 ]; then ok=true; else ok=false; fi
echo "W1_RESULT run=$RID valid_setup=$([ "${before:-0}" -ge 1 ] && echo true || echo false) end_state_ok=$ok"
