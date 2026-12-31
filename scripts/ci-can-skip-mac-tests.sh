#!/bin/bash
set -uo pipefail

# Says whether a change is unable to affect the app, so CI can skip its two Mac jobs. Mac runners are
# scarce: jobs that never get one are cancelled after 15 minutes and show up as failed checks.
#
#   git diff --name-only --no-renames -z <before> <after> | ./scripts/ci-can-skip-mac-tests.sh
#
# Prints "true" only when every changed file is listed below. Anything unlisted, an empty list, or
# an error means "false", and the tests run. Add a path here only if nothing in ci.yml builds, tests
# or packages it.

can_skip() {
    case "$1" in
        THIRD_PARTY_NOTICES.md) return 1 ;;         # shipped inside the app
        docs/*|scripts/build-site.py) return 0 ;;   # the website
        "Reference Library/"*) return 0 ;;          # reading material; tests use their own fixtures
        DistributionAssets/*|SHA256SUMS.txt) return 0 ;;    # used only when packaging a release
        .github/workflows/ci.yml) return 1 ;;
        .github/workflows/*) return 0 ;;            # ci.yml runs none of the other workflows
        .vscode/*) return 0 ;;
        */*) return 1 ;;
        *.md) return 0 ;;                           # documents at the top level
        *) return 1 ;;
    esac
}

count=0
while IFS= read -r -d '' file; do
    count=$((count + 1))
    if ! can_skip "$file"; then
        echo "Tests are needed: $file" >&2
        echo false
        exit 0
    fi
done

if (( count == 0 )); then
    echo "No list of changed files, so running the tests." >&2
    echo false
else
    echo "None of the $count changed files can affect the app." >&2
    echo true
fi
