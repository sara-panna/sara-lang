#!/bin/sh
# 使い方: spec/check.sh [isara のパス]
# 各 .sara の `(* expect: 値 *)` と、isara の `main = 値` を突き合わせる。
ISARA=${1:-../../cotta/_build/default/stage0/isara.exe}
cd "$(dirname "$0")" || exit 1
fail=0
for f in *.sara; do
  want=$(sed -n 's/.*(\* expect: \(.*\) \*).*/\1/p' "$f" | head -1)
  got=$("$ISARA" "$f" 2>&1 | sed -n 's/^main = //p')
  if [ "$want" = "$got" ]; then echo "ok   $f"; else echo "FAIL $f (want: $want / got: $got)"; fail=1; fi
done
exit $fail
