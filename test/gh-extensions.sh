#!/bin/bash
set -euo pipefail

script=$(cd -- "$(dirname -- "$0")/../src/.chezmoiscripts/unix" && pwd -P)/run_after_01_gh_extensions.sh
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export TEST_LOG="$test_dir/log" TEST_EXTENSIONS="$test_dir/extensions"
mkdir -p "$test_dir/bin"
export PATH="$test_dir/bin:$PATH"

cat >"$test_dir/bin/gh" <<'MOCK'
#!/bin/sh
set -eu
case "$1 $2" in
  'auth token')
    [ "${TEST_AUTHENTICATED:-}" = true ] || exit 1
    printf '%s\n' 'gh-extensions-test-token'
    ;;
  'extension list')
    [ "${GH_TOKEN:-${GITHUB_TOKEN:-}}" = gh-extensions-test-token ]
    cat "$TEST_EXTENSIONS"
    exit "${TEST_LIST_STATUS:-0}"
    ;;
  'extension remove')
    printf '%s\n' "$*" >>"$TEST_LOG"
    exit "${TEST_REMOVE_STATUS:-0}"
    ;;
  'extension install')
    printf '%s\n' "$*" >>"$TEST_LOG"
    exit "${TEST_INSTALL_STATUS:-0}"
    ;;
  *) exit 1 ;;
esac
MOCK
cat >"$test_dir/bin/chronic" <<'MOCK'
#!/bin/sh
exec "$@"
MOCK
chmod +x "$test_dir/bin/"*

pinned_version() {
  awk -v repository="$1" '
    $1 == "install_extension" && $2 == repository && NF == 3 { print $3; found = 1 }
    END { if (!found) exit 1 }
  ' "$script"
}

assert_log() {
  local expected actual
  expected=$(printf '%s\n' "$@")
  actual=$(cat "$TEST_LOG")
  if [[ $actual != "$expected" ]]; then
    printf 'Expected log:\n%s\nActual log:\n%s\n' "$expected" "$actual" >&2
    exit 1
  fi
}

actions_lock_version=$(pinned_version github/gh-actions-lock)
infra_version=$(pinned_version babarot/gh-infra)
poi_version=$(pinned_version seachicken/gh-poi)
install="extension install github/gh-actions-lock --pin $actions_lock_version"
install_infra="extension install babarot/gh-infra --pin $infra_version"
install_poi="extension install seachicken/gh-poi --pin $poi_version"

: >"$TEST_EXTENSIONS"
: >"$TEST_LOG"
unset GH_TOKEN GITHUB_TOKEN TEST_AUTHENTICATED
output=$(sh "$script" 2>&1)
[[ $output == 'Skipping gh extensions'* ]] || exit 1
assert_log

GITHUB_TOKEN=gh-extensions-test-token sh "$script"
assert_log "$install" "$install_infra" "$install_poi"

: >"$TEST_LOG"
export TEST_AUTHENTICATED=true
sh "$script"
assert_log "$install" "$install_infra" "$install_poi"

infra=$(printf 'gh infra\tbabarot/gh-infra\t%s' "$infra_version")
poi=$(printf 'gh poi\tseachicken/gh-poi\t%s' "$poi_version")
printf 'gh other\towner/gh-other\tv1.0.0\n' >"$TEST_EXTENSIONS"
printf '%s\n' "$infra" "$poi" >>"$TEST_EXTENSIONS"
: >"$TEST_LOG"
sh "$script"
assert_log "$install"

for version in "$actions_lock_version" v0.0.0 v999.0.0; do
  printf 'gh actions-lock\tgithub/gh-actions-lock\t%s\n' "$version" >"$TEST_EXTENSIONS"
  printf '%s\n' "$infra" "$poi" >>"$TEST_EXTENSIONS"
  : >"$TEST_LOG"
  sh "$script"
  if [[ $version == "$actions_lock_version" ]]; then
    assert_log
  else
    assert_log 'extension remove gh-actions-lock' "$install"
  fi
done

printf 'gh actions-lock\tgithub/gh-actions-lock\t%s\n' "$actions_lock_version" >"$TEST_EXTENSIONS"
printf 'gh infra\tbabarot/gh-infra\tv0.0.0\n' >>"$TEST_EXTENSIONS"
printf '%s\n' "$poi" >>"$TEST_EXTENSIONS"
: >"$TEST_LOG"
sh "$script"
assert_log 'extension remove gh-infra' "$install_infra"

: >"$TEST_LOG"
status=0
TEST_LIST_STATUS=4 sh "$script" || status=$?
[[ $status == 4 ]] || exit 1
assert_log

: >"$TEST_LOG"
status=0
TEST_REMOVE_STATUS=1 sh "$script" || status=$?
[[ $status == 1 ]] || exit 1
assert_log 'extension remove gh-infra'

: >"$TEST_EXTENSIONS"
: >"$TEST_LOG"
status=0
TEST_INSTALL_STATUS=1 sh "$script" || status=$?
[[ $status == 1 ]] || exit 1
assert_log "$install"

printf '%s\n' 'gh extension checks passed'
