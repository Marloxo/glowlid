#!/bin/bash
# glowlid-logo against a stub `defaults`. No root, touches no real setting.
set -u
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
cat >"$t/defaults" <<EOF
#!/bin/sh
case \$1 in
  read) cat "$t/value" 2>/dev/null ;;
  write) echo write >>"$t/calls"; echo 0 >"$t/value" ;;
  delete) echo delete >>"$t/calls"; rm "$t/value" ;;
esac
EOF
chmod +x "$t/defaults"
sed "s|/usr/bin/defaults|$t/defaults|g" "$here/glowlid-logo" >"$t/script"
fail=0
check() { # expected-output expected-rc args...
  local want=$1 rc=$2 out got; shift 2
  out=$(sh "$t/script" "$@"); got=$?
  [ "$out" = "$want" ] && [ $got -eq "$rc" ] || { echo "FAIL [$*]: '$out' rc=$got, want '$want' rc=$rc"; fail=1; }
}
check on 0 status
check off 0 off
check off 0 off
check off 0 status
check on 0 on
check on 0 on
: >"$t/calls"
check "" 64 junk
check "" 64 ""
check "" 64 on off
check "" 64
[ ! -s "$t/calls" ] || { echo "FAIL: refused input still wrote"; fail=1; }
echo 3 >"$t/value"; check on 0 status
rm -rf "$t"
[ $fail -eq 0 ] && echo "all passed"
exit $fail
