#!/bin/bash
set -euo pipefail
script="$(cd "$(dirname "$0")" && pwd)/check-coverage.rb"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
git config user.name "Test"
git config user.email "test@example.invalid"
git config commit.gpgsign false
git commit -qm base --allow-empty
base=$(git rev-parse HEAD)
mkdir model
echo 'package model' > model/example.odin
cat > model/example_test.odin <<'ODIN'
package model

import "core:testing"

@(test)
limit_check :: proc(t: ^testing.T) {
    limit := 2
    if !testing.expect(t, limit == 2) { return }
}
ODIN
git add model
git commit -qm test
git fetch -q . HEAD
head=$(git rev-parse HEAD)

export GITHUB_EVENT_PATH="$PWD/event.json" GITHUB_REPOSITORY=example/test
export PATH="$PWD:$PATH"
printf '#!/bin/sh\ncat reviews.json\n' > gh
chmod +x gh
failures=0
check() {
    local expected=$1 revision=$2
    if ruby "$script" "$base" "$revision" 2>error.log; then actual=pass; else actual=fail; fi
    if [[ $actual != "$expected" ]]; then
        echo "Expected $expected for $3, got $actual" >&2
        cat error.log >&2
        failures=$((failures + 1))
    fi
}

test_event='{"pull_request":{"title":"Test","body":"Change: feature\nTest: model/example_test.odin - check the limit"}}'
printf '%s\n' "$test_event" > event.json
check pass HEAD "guarded assertion"
cat > event.json <<'JSON'
{"pull_request":{"number":1,"user":{"id":1},"title":"Test","body":"Change: refactor\nException: existing coverage - limit_check"}}
JSON
echo "[[{\"commit_id\":\"$head\",\"user\":{\"id\":2},\"author_association\":\"OWNER\",\"state\":\"APPROVED\"}]]" > reviews.json
check pass "$head" "approved SHA"
check pass FETCH_HEAD "approved fetch ref"
sed 's/limit == 2/true/' model/example_test.odin > replacement
mv replacement model/example_test.odin
git commit -qam later
check fail HEAD "stale approval"
printf '%s\n' "$test_event" > event.json
check fail HEAD "constant true guard"
test "$failures" = 0
