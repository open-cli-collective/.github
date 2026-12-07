#!/usr/bin/env bash
# Portable unit tests for order.sh compare.
set -uo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d); fails=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails+1)); }

cask() {
  cat > "$tmp/$1.rb" <<RB
cask "jtk" do
  version "$2"
  sha256 arm: "aaa", intel: "bbb"
  binary "jtk"
end
RB
}

expect() {
  local name="$1" tap="$2" rendered="$3" want="$4" got
  got=$(bash order.sh compare "$tap" "$rendered" 2>/dev/null)
  [ "$got" = "$want" ] && ok "$name" || bad "$name: got '$got', want '$want'"
}

cask v3_2_85 3.2.85
cask v3_2_86 3.2.86
cask v3_2_9 3.2.9
cask v3_2_10 3.2.10
cask v4_0_1 4.0.1

expect "tap newer than rendered" "$tmp/v3_2_86.rb" "$tmp/v3_2_85.rb" older
expect "rendered newer than tap" "$tmp/v3_2_85.rb" "$tmp/v3_2_86.rb" newer
expect "equal versions (rerun)" "$tmp/v3_2_85.rb" "$tmp/v3_2_85.rb" same
expect "no cask in the tap yet" "$tmp/absent.rb" "$tmp/v3_2_85.rb" new
expect "numeric, not lexical (3.2.10 > 3.2.9)" "$tmp/v3_2_9.rb" "$tmp/v3_2_10.rb" newer
expect "numeric, not lexical (3.2.9 < 3.2.10)" "$tmp/v3_2_10.rb" "$tmp/v3_2_9.rb" older
expect "major bump" "$tmp/v3_2_86.rb" "$tmp/v4_0_1.rb" newer

# --- an unreadable version must fail, never default to a write ---
printf 'cask "jtk" do\n  binary "jtk"\nend\n' > "$tmp/noversion.rb"
bash order.sh compare "$tmp/v3_2_85.rb" "$tmp/noversion.rb" >/dev/null 2>&1 \
  && bad "rendered cask without a version should fail" || ok "rendered cask without a version fails"
bash order.sh compare "$tmp/noversion.rb" "$tmp/v3_2_85.rb" >/dev/null 2>&1 \
  && bad "tap cask without a version should fail" || ok "tap cask without a version fails"
bash order.sh compare "$tmp/v3_2_85.rb" "$tmp/absent.rb" >/dev/null 2>&1 \
  && bad "missing rendered cask should fail" || ok "missing rendered cask fails"

echo "----"
if [ "$fails" -eq 0 ]; then echo "all order tests passed"; else echo "$fails failed"; exit 1; fi
