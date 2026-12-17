#!/bin/bash
# Run the tests and print the result, such as PASSED=62 FAILED=0.
#   bash scripts/run_tests.sh                 all tests
#   bash scripts/run_tests.sh tests/<file>.m  one test file
#   bash scripts/run_tests.sh fingerprint     no tests, only the fingerprint
# The fingerprint is a short code made from the content of the tested files. It
# changes when any of them changes. When all tests pass, it is saved, and
# .claude/hooks/tdd_check.py allows a commit only while it is still the same.
cd "$(dirname "$0")/.." || exit 1

fingerprint() {
    find src tests config scripts README.md RESULTS.md -type f \( -name '*.m' -o -name '*.json' -o -name '*.md' \) -print0 \
        | LC_ALL=C sort -z | xargs -0 shasum | shasum
}
if [ "$1" = fingerprint ]; then fingerprint; exit; fi

before=$(fingerprint)  # taken before the run, so an edit made during the run is not counted as tested
output=$(/Applications/MATLAB_R2026a.app/bin/matlab -batch "openProject(pwd); r = runtests('${1:-tests}'); fprintf('PASSED=%d FAILED=%d\n', nnz([r.Passed]), nnz([r.Failed]))" 2>&1)
result=$(echo "$output" | grep -E '^PASSED=[0-9]+ FAILED=[0-9]+$' | tail -1)
if [[ ! "$result" =~ ^PASSED=[1-9][0-9]*\ FAILED=0$ ]]; then
    echo "$output"
    exit 1
fi
echo "$result"
if [ -z "$1" ]; then echo "$before" > .git/tests_passed; fi
