#!/bin/sh
# Periksa semua DAG tanpa menjalankannya. Butuh binary `dagu` di PATH.
# Pakai: scripts/check.sh [path/ke/api/package.json]
pkg=${1:+$(realpath "$1")}
cd "$(dirname "$0")/.." || exit 1
rc=0
fail() { echo "GAGAL $1" >&2; rc=1; }
ref=''

for f in *.yaml; do
  out=$(dagu validate "$f" 2>&1) || { echo "$out" >&2; fail "$f: dagu validate"; }

  if grep -q '^schedule:' "$f"; then
    block=$(sed -n '/^handler_on:/,$p' "$f")
    [ -n "$block" ] || fail "$f: tidak punya handler_on"
    [ -n "$ref" ] || ref=$block
    [ "$block" = "$ref" ] || fail "$f: blok handler_on berbeda dari DAG lain"
    grep -Eq '^  - ALERT_AFTER: "[1-9][0-9]*"$' "$f" || fail "$f: ALERT_AFTER belum diisi"
  fi

  if [ -n "$pkg" ]; then
    for cmd in $(sed -n 's/^ *command: pnpm \([^ ]*\).*/\1/p' "$f"); do
      grep -q "\"$cmd\":" "$pkg" || fail "$f: script pnpm $cmd tidak ada di $pkg"
    done
  fi
done

[ "$rc" -eq 0 ] && echo "Semua DAG lolos"
exit "$rc"
