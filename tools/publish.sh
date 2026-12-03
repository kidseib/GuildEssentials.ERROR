#!/usr/bin/env bash
# Publish GuildEssentials.ERROR to GitHub: push the branch and tags, then attach the release
# archive. Safe to re-run; every step checks before it acts.
#
# Usage:  GITHUB_TOKEN=... tools/publish.sh [owner/repo]
#
# The token needs Contents: read and write. Creating the repository itself needs
# Administration: write, which many fine-grained tokens do not have - if creation is refused,
# create an empty repository in the browser and run this script again.

set -u

REPO="${1:-kidseib/GuildEssentials.ERROR}"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
ROOT="$(git rev-parse --show-toplevel)"
API="https://api.github.com"

: "${GITHUB_TOKEN:?set GITHUB_TOKEN first}"
cd "$ROOT"

api() { curl -sS -H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json" "$@"; }

echo "==> Repository $REPO"
status=$(curl -sS -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $GITHUB_TOKEN" "$API/repos/$REPO")
if [ "$status" = "404" ]; then
    echo "    not found, trying to create it"
    name="${REPO#*/}"
    body=$(printf '{"name":"%s","description":"Guild companion for WoW Forever: verifies the three essential guild addons, explains optional extras, and shares addon readiness.","private":false,"has_issues":true,"has_wiki":false,"has_projects":false}' "$name")
    created=$(api -X POST "$API/user/repos" -d "$body" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("full_name",""))')
    if [ -z "$created" ]; then
        cat <<EOF

    The token is not allowed to create repositories.

    Do this once, then run the script again:
      1. Open https://github.com/new
      2. Name: ${REPO#*/}   Owner: ${REPO%%/*}
      3. Public, and do NOT add a README, .gitignore or licence.
      4. Run: GITHUB_TOKEN=\$GITHUB_TOKEN tools/publish.sh $REPO

EOF
        exit 2
    fi
    echo "    created $created"
elif [ "$status" != "200" ]; then
    echo "    GitHub answered $status for $REPO; stopping" >&2
    exit 1
fi

echo "==> Tests and build"
./tools/bin/lua tests/run.lua >/dev/null || { echo "    tests failed; not publishing" >&2; exit 1; }
make all >/dev/null || { echo "    build failed; not publishing" >&2; exit 1; }

VERSION=$(sed -n 's/^## Version: *//p' GuildEssentialsERROR/GuildEssentialsERROR.toc)
ZIP="dist/GuildEssentialsERROR-$VERSION.zip"
SUM="$ZIP.sha256"
test -f "$ZIP" || { echo "    missing $ZIP" >&2; exit 1; }
echo "    version $VERSION"

echo "==> Push"
# The token stays in the environment: never written into .git/config.
git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$REPO.git"
git remote set-url origin "https://github.com/$REPO.git"
GIT_TERMINAL_PROMPT=0 git -c credential.helper='!f() { echo "username=x-access-token"; echo "password=$GITHUB_TOKEN"; }; f' \
    push -u origin "$BRANCH" || exit 1
GIT_TERMINAL_PROMPT=0 git -c credential.helper='!f() { echo "username=x-access-token"; echo "password=$GITHUB_TOKEN"; }; f' \
    push origin --tags || exit 1

echo "==> Topics"
api -X PUT "$API/repos/$REPO/topics" \
    -d '{"names":["world-of-warcraft","wow-addon","lua","guild","addon-collection","curseforge"]}' >/dev/null \
    && echo "    topics set" || echo "    topics refused (needs admin); skipping"

echo "==> Release v$VERSION"
if api "$API/repos/$REPO/releases/tags/v$VERSION" | grep -q '"tag_name"'; then
    echo "    release already exists"
else
    NOTES=$(awk -v v="$VERSION" '$0 ~ "^## \\["v"\\]" {flag=1} flag' CHANGELOG.md)
    gh release create "v$VERSION" "$ZIP" "$SUM" \
        --repo "$REPO" --title "GuildEssentials.ERROR $VERSION" \
        --notes "${NOTES:-Release $VERSION}" || exit 1
fi

echo
echo "Repository: https://github.com/$REPO"
echo "Release:    https://github.com/$REPO/releases/tag/v$VERSION"
echo "sha256:     $(cut -d' ' -f1 "$SUM")"
