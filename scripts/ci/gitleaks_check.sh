#!/usr/bin/env bash
set -euo pipefail

# Hardened Gitleaks scanner for local and CI use.
# Usage:
#   gitleaks_check.sh                  # full git history + working tree scan
#   gitleaks_check.sh <base> <head>    # commit range scan (<base>..<head>)

BASE_SHA="${1:-}"
HEAD_SHA="${2:-}"
CONFIG_PATH="${GITLEAKS_CONFIG_PATH:-}"

REPO_ROOT="$(git rev-parse --show-toplevel)"
GIT_DIR_ABS="$(git rev-parse --absolute-git-dir)"

TMP_DIR="$(mktemp -d)"
HIDDEN_IGNORE=""

cleanup() {
  if [[ -n "$HIDDEN_IGNORE" && ( -e "$HIDDEN_IGNORE" || -L "$HIDDEN_IGNORE" ) ]]; then
    mv -n -- "$HIDDEN_IGNORE" "$REPO_ROOT/.gitleaksignore" || true
  fi
  rm -rf -- "$TMP_DIR"
}
trap cleanup EXIT

# Neutralize repository .gitleaksignore without following symlinks
if [[ -e "$REPO_ROOT/.gitleaksignore" || -L "$REPO_ROOT/.gitleaksignore" ]]; then
  HIDDEN_IGNORE="$REPO_ROOT/.gitleaksignore.disabled.$$.$RANDOM"
  mv -n -- "$REPO_ROOT/.gitleaksignore" "$HIDDEN_IGNORE"
fi

EMPTY_IGNORE="$TMP_DIR/empty.gitleaksignore"
: > "$EMPTY_IGNORE"

if [[ -z "$CONFIG_PATH" ]]; then
  CONFIG_PATH="$TMP_DIR/gitleaks.toml"
  if [[ -n "$BASE_SHA" ]] && git cat-file -e "${BASE_SHA}:.gitleaks.toml" 2>/dev/null; then
    git show "${BASE_SHA}:.gitleaks.toml" > "$CONFIG_PATH"
  elif [[ -f "$REPO_ROOT/.gitleaks.toml" ]]; then
    cp -- "$REPO_ROOT/.gitleaks.toml" "$CONFIG_PATH"
  else
    printf '[extend]\nuseDefault = true\n' > "$CONFIG_PATH"
  fi
fi

COMMON_ARGS=(
  --no-banner
  --no-color
  --redact=100
  --ignore-gitleaks-allow
  --gitleaks-ignore-path "$EMPTY_IGNORE"
  --config "$CONFIG_PATH"
  --exit-code 1
)

if [[ -n "$BASE_SHA" || -n "$HEAD_SHA" ]]; then
  if [[ ! "$HEAD_SHA" =~ ^[0-9a-f]{40}$ ]]; then
    echo "Invalid HEAD SHA: $HEAD_SHA" >&2
    exit 2
  fi
  if [[ ! "$BASE_SHA" =~ ^[0-9a-f]{40}$ ]]; then
    echo "Invalid BASE SHA: $BASE_SHA" >&2
    exit 2
  fi

  ZERO_SHA="0000000000000000000000000000000000000000"
  if [[ "$BASE_SHA" == "$ZERO_SHA" ]] || ! git cat-file -e "${BASE_SHA}^{commit}" 2>/dev/null; then
    if git rev-parse --verify origin/main >/dev/null 2>&1; then
      RANGE="origin/main..${HEAD_SHA}"
    else
      RANGE="${HEAD_SHA}"
    fi
  else
    RANGE="${BASE_SHA}..${HEAD_SHA}"
  fi

  gitleaks git "${COMMON_ARGS[@]}" \
    --log-opts="--full-history --diff-merges=first-parent --text --no-textconv --no-ext-diff ${RANGE} --" \
    "$GIT_DIR_ABS"
else
  gitleaks git "${COMMON_ARGS[@]}" \
    --log-opts="--all --full-history --text --no-textconv --no-ext-diff --" \
    "$GIT_DIR_ABS"
  gitleaks dir "${COMMON_ARGS[@]}" "$REPO_ROOT"
fi
