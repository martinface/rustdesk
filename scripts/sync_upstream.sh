#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_REMOTE="upstream"
CUSTOM_BRANCH="custom/main"
MODE="rebase"
CHECK_ONLY=0
TARGET_TAG=""

usage() {
  cat <<'EOF'
Usage:
  ./scripts/sync_upstream.sh --check
  ./scripts/sync_upstream.sh --tag <version> [--mode rebase|merge]

Options:
  --check            Fetch upstream tags and list versions newer than current custom base.
  --tag <version>    Upgrade custom/main onto the given upstream release tag on a temporary branch.
  --mode <mode>      Sync mode: rebase (default) or merge.
  -h, --help         Show this help message.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --tag)
      TARGET_TAG="${2:-}"
      shift 2
      ;;
    --mode)
      MODE="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" != "rebase" && "$MODE" != "merge" ]]; then
  echo "Invalid mode: $MODE (expected 'rebase' or 'merge')" >&2
  exit 1
fi

if ! git remote get-url "$UPSTREAM_REMOTE" >/dev/null 2>&1; then
  echo "Remote '$UPSTREAM_REMOTE' not found." >&2
  exit 1
fi

echo "==> Fetching tags from $UPSTREAM_REMOTE..."
git fetch "$UPSTREAM_REMOTE" --tags --prune

CURRENT_BASE=$(git tag -l "custom-base-*" --sort=-v:refname | head -n 1 || true)
BASE_VERSION="${CURRENT_BASE#custom-base-}"

echo "==> Current custom base tag: ${CURRENT_BASE:-none}"

LATEST_TAGS=$(git tag -l '[0-9]*.[0-9]*.[0-9]*' --sort=v:refname)
if [[ "$CHECK_ONLY" -eq 1 ]]; then
  if [[ -n "$BASE_VERSION" ]]; then
    echo "==> Official tags newer than $BASE_VERSION:"
    NEWER=$(printf '%s\n' "$LATEST_TAGS" | awk -v base="$BASE_VERSION" 'found { print } $0 == base { found=1 }')
    if [[ -z "$NEWER" ]]; then
      echo "    (Up to date!)"
    else
      printf '%s\n' "$NEWER" | sed 's/^/    - /'
    fi
  else
    echo "==> Recent official tags:"
    printf '%s\n' "$LATEST_TAGS" | tail -n 10 | sed 's/^/    - /'
  fi
  exit 0
fi

if [[ -z "$TARGET_TAG" ]]; then
  echo "Error: --tag <version> is required unless --check is passed." >&2
  usage >&2
  exit 1
fi

if ! git rev-parse "refs/tags/$TARGET_TAG" >/dev/null 2>&1; then
  echo "Error: Tag '$TARGET_TAG' does not exist." >&2
  exit 1
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Error: Working tree is not clean. Commit or stash your changes first." >&2
  exit 1
fi

UPGRADE_BRANCH="upgrade/$TARGET_TAG"
if git show-ref --verify --quiet "refs/heads/$UPGRADE_BRANCH"; then
  echo "Error: Branch '$UPGRADE_BRANCH' already exists. Switch to it or delete it first." >&2
  exit 1
fi

echo "==> Creating temporary branch '$UPGRADE_BRANCH' from '$CUSTOM_BRANCH'..."
git checkout -b "$UPGRADE_BRANCH" "$CUSTOM_BRANCH"

echo "==> Running git $MODE $TARGET_TAG..."
if git "$MODE" "$TARGET_TAG"; then
  echo ""
  echo "Success! '$UPGRADE_BRANCH' is now synced with $TARGET_TAG ($MODE)."
  echo "Next steps:"
  echo "  1. git submodule update --init --recursive"
  echo "  2. Run your build / tests to verify"
  echo "  3. git checkout $CUSTOM_BRANCH && git merge --ff-only $UPGRADE_BRANCH"
  echo "  4. git tag -f custom-base-$TARGET_TAG $TARGET_TAG"
  echo "  5. git branch -d $UPGRADE_BRANCH"
  echo "  6. Push to origin when ready (if using rebase, push custom/main with --force-with-lease)"
else
  echo ""
  echo "Conflicts detected during git $MODE $TARGET_TAG."
  echo "Conflicted files:"
  git diff --name-only --diff-filter=U | sed 's/^/  - /'
  echo ""
  if [[ "$MODE" == "rebase" ]]; then
    echo "After resolving conflicts:"
    echo "  git add <files> && git rebase --continue"
    echo "To abort:"
    echo "  git rebase --abort && git checkout $CUSTOM_BRANCH && git branch -D $UPGRADE_BRANCH"
  else
    echo "After resolving conflicts:"
    echo "  git add <files> && git commit"
    echo "To abort:"
    echo "  git merge --abort && git checkout $CUSTOM_BRANCH && git branch -D $UPGRADE_BRANCH"
  fi
  exit 1
fi
