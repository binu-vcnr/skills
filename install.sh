#!/usr/bin/env bash
# Links the VCNR skills into a Claude Code config folder (personal skills for every project).
# Usage: ./install.sh [config-dir ...]   (default: $CLAUDE_CONFIG_DIR or ~/.claude)
# Updates: `git pull` is enough, the links follow the repo. Re-run only when new skills are added.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
TARGETS=("$@")
[ ${#TARGETS[@]} -eq 0 ] && TARGETS=("${CLAUDE_CONFIG_DIR:-$HOME/.claude}")

for dir in "${TARGETS[@]}"; do
  echo "Installing into $dir"
  mkdir -p "$dir/skills"
  for skill in "$REPO"/skills/*/; do
    name="$(basename "$skill")"
    dst="$dir/skills/$name"
    if [ -L "$dst" ]; then
      rm "$dst"
    elif [ -e "$dst" ]; then
      # backups go outside skills/, or Claude would load them as duplicate skills
      bak="$dir/.vcnr-skills-backup-$STAMP"
      mkdir -p "$bak"; mv "$dst" "$bak/"
      echo "  backed up $dst -> $bak/"
    fi
    ln -s "$REPO/skills/$name" "$dst"
    echo "  linked $dst"
  done
done
echo "Done. Start a new Claude Code session to load the skills."
