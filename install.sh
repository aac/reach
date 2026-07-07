#!/bin/sh
# reach installer — CLI-only fallback for installing the reach skill bundle.
#
# Usage:
#   ./install.sh                    # auto-detect harness
#   ./install.sh --target claude    # install for Claude Code
#   ./install.sh --target codex     # install for Codex
#
# What it does:
#   1. Detects the target harness (claude or codex), or accepts --target flag.
#   2. Clones or fetches the reach repo into ~/reach.
#   3. Symlinks skills/reach/ into ~/.claude/skills/reach or ~/.codex/skills/reach.
#   4. Verifies the symlink and prints confirmation.
#
# Idempotent — safe to re-run. Existing symlinks are validated and replaced
# only if they point to the wrong location.
#
# Env overrides:
#   REACH_REPO_URL   Git clone URL (default: https://github.com/aac/reach)
#   REACH_CLONE_DIR  Where to clone the repo (default: ~/reach)

set -eu

REPO_URL="${REACH_REPO_URL:-https://github.com/aac/reach}"
CLONE_DIR="${REACH_CLONE_DIR:-${HOME}/reach}"

# ---- helpers ----------------------------------------------------------------

say()  { printf '%s\n' "$*"; }
warn() { printf 'warn: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# ---- argument parsing -------------------------------------------------------

TARGET=""
while [ $# -gt 0 ]; do
  case "$1" in
    --target)
      [ $# -ge 2 ] || die "--target requires a value (claude or codex)"
      TARGET="$2"
      shift 2
      ;;
    --target=*)
      TARGET="${1#--target=}"
      shift
      ;;
    -h|--help)
      say "Usage: $0 [--target claude|codex]"
      say ""
      say "Installs the reach skill bundle by cloning the repo and creating"
      say "a symlink into the target harness's skills directory."
      say ""
      say "Options:"
      say "  --target claude|codex   Skip auto-detection and install for the given harness."
      say "  -h, --help              Show this help."
      say ""
      say "Environment:"
      say "  REACH_REPO_URL   Git clone URL (default: $REPO_URL)"
      say "  REACH_CLONE_DIR  Clone location (default: $CLONE_DIR)"
      exit 0
      ;;
    *)
      die "unknown argument: $1 (try --help)"
      ;;
  esac
done

# ---- harness detection ------------------------------------------------------

detect_harness() {
  # Check for Claude Code first, then Codex.
  if [ -d "${HOME}/.claude" ]; then
    echo "claude"
  elif [ -d "${HOME}/.codex" ]; then
    echo "codex"
  else
    echo ""
  fi
}

if [ -z "$TARGET" ]; then
  TARGET="$(detect_harness)"
  if [ -z "$TARGET" ]; then
    die "could not detect harness (no ~/.claude or ~/.codex found). Use --target claude or --target codex."
  fi
  say "detected harness: ${TARGET}"
else
  case "$TARGET" in
    claude|codex) ;;
    *) die "invalid target: ${TARGET} (must be claude or codex)" ;;
  esac
  say "target harness: ${TARGET}"
fi

# ---- determine paths --------------------------------------------------------

SKILLS_DIR="${HOME}/.${TARGET}/skills"
SYMLINK_PATH="${SKILLS_DIR}/reach"
SOURCE_PATH="${CLONE_DIR}/skills/reach"

# ---- clone or fetch ---------------------------------------------------------

have git || die "git is required but not found on PATH"

if [ -d "${CLONE_DIR}/.git" ]; then
  say "repo already cloned at ${CLONE_DIR}; fetching latest..."
  git -C "$CLONE_DIR" fetch --quiet origin 2>/dev/null || warn "fetch failed (offline?); using existing checkout"
  # Pull only if on a branch tracking a remote.
  current_branch="$(git -C "$CLONE_DIR" symbolic-ref --short HEAD 2>/dev/null || true)"
  if [ -n "$current_branch" ]; then
    tracking="$(git -C "$CLONE_DIR" config "branch.${current_branch}.remote" 2>/dev/null || true)"
    if [ -n "$tracking" ]; then
      git -C "$CLONE_DIR" pull --quiet --ff-only 2>/dev/null || warn "pull failed; using existing checkout"
    fi
  fi
elif [ -d "$CLONE_DIR" ]; then
  # Directory exists but isn't a git repo — might be this script run from the repo itself.
  if [ -d "${CLONE_DIR}/skills/reach" ]; then
    say "found reach skill bundle at ${CLONE_DIR} (not a git clone; skipping fetch)"
  else
    die "${CLONE_DIR} exists but does not contain skills/reach and is not a git repo"
  fi
else
  say "cloning ${REPO_URL} into ${CLONE_DIR}..."
  mkdir -p "$(dirname "$CLONE_DIR")"
  git clone --quiet "$REPO_URL" "$CLONE_DIR"
  say "cloned."
fi

# Verify the skill bundle exists in the clone.
if [ ! -d "$SOURCE_PATH" ]; then
  die "skill bundle not found at ${SOURCE_PATH} — repo may be incomplete"
fi

if [ ! -f "${SOURCE_PATH}/SKILL.md" ]; then
  die "SKILL.md not found in ${SOURCE_PATH} — repo may be incomplete"
fi

# ---- create symlink ---------------------------------------------------------

mkdir -p "$SKILLS_DIR"

if [ -L "$SYMLINK_PATH" ]; then
  existing="$(readlink "$SYMLINK_PATH")"
  if [ "$existing" = "$SOURCE_PATH" ]; then
    say "symlink already correct: ${SYMLINK_PATH} -> ${SOURCE_PATH}"
  else
    say "updating symlink: ${SYMLINK_PATH}"
    say "  was: ${existing}"
    say "  now: ${SOURCE_PATH}"
    rm "$SYMLINK_PATH"
    ln -s "$SOURCE_PATH" "$SYMLINK_PATH"
  fi
elif [ -e "$SYMLINK_PATH" ]; then
  die "${SYMLINK_PATH} exists and is not a symlink; not overwriting"
else
  ln -s "$SOURCE_PATH" "$SYMLINK_PATH"
  say "created symlink: ${SYMLINK_PATH} -> ${SOURCE_PATH}"
fi

# ---- verify -----------------------------------------------------------------

if [ ! -L "$SYMLINK_PATH" ]; then
  die "verification failed: ${SYMLINK_PATH} is not a symlink"
fi

if [ ! -f "${SYMLINK_PATH}/SKILL.md" ]; then
  die "verification failed: SKILL.md not accessible through symlink"
fi

say ""
say "reach skill installed for ${TARGET}."
say "  skill path: ${SYMLINK_PATH} -> ${SOURCE_PATH}"
say ""
say "Start a new session (or /clear) so the skill is picked up."
