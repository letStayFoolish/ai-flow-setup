#!/usr/bin/env bash
# Make this checkout the single source of every skill, agent and doc on this machine:
# each one becomes a symlink into catalog/. Anything it replaces, plus retired entries,
# moves to a timestamped backup dir instead of being deleted.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
CLAUDE_HOME="$HOME/.claude"
SKILL_ROOTS=("$CLAUDE_HOME/skills" "$HOME/.agents/skills")
BACKUP="$CLAUDE_HOME/backups/link-local-$(date +%Y%m%d-%H%M%S)"

RETIRED_SKILLS=(diff-brief feature-deep-dive handoff review-primer review-to-learn wait-what walkthrough walkthrough-tune wayfinder)
RETIRED_FILES=(
  "$CLAUDE_HOME/agents/spec-writer.md"
  "$CLAUDE_HOME/agents/ticket-splitter.md"
  "$CLAUDE_HOME/agents/pr-writer.md"
  "$CLAUDE_HOME/bin/factory-line"
  "$CLAUDE_HOME/skills/UPSTREAM-LICENSE-mattpocock-skills.txt"
  "$HOME/.agents/.skill-lock.json"
)

physical_path() {
  local dir
  dir="$(dirname "$1")"
  [[ -d "$dir" ]] || { echo "$1"; return; }
  echo "$(cd "$dir" && pwd -P)/$(basename "$1")"
}

move_to_backup() {
  local path="$1"
  [[ -e "$path" || -L "$path" ]] || return 0
  [[ "$(physical_path "$path")" == "$REPO"/* ]] && return 0
  local dest="$BACKUP${path#"$HOME"}"
  mkdir -p "$(dirname "$dest")"
  mv "$path" "$dest"
  echo "  moved  ${path/#$HOME/~}"
}

link() {
  local source="$1" target="$2"
  [[ -L "$target" && "$(readlink "$target")" == "$source" ]] && return 0
  [[ "$(physical_path "$target")" == "$source" ]] && return 0
  move_to_backup "$target"
  mkdir -p "$(dirname "$target")"
  ln -s "$source" "$target"
  echo "  linked ${target/#$HOME/~}"
}

skill_dirs() {
  find "$REPO/catalog/global/skills" "$REPO/catalog/project/skills" -name SKILL.md -exec dirname {} \;
}

echo "Retiring"
for root in "${SKILL_ROOTS[@]}"; do
  for name in "${RETIRED_SKILLS[@]}"; do move_to_backup "$root/$name"; done
done
for file in "${RETIRED_FILES[@]}"; do move_to_backup "$file"; done

echo "Linking skills"
while read -r dir; do
  for root in "${SKILL_ROOTS[@]}"; do link "$dir" "$root/$(basename "$dir")"; done
done < <(skill_dirs)

echo "Linking agents and docs"
for kind in agents docs; do
  for file in "$REPO/catalog/global/$kind"/*.md; do link "$file" "$CLAUDE_HOME/$kind/$(basename "$file")"; done
done

echo "Dangling links"
find "${SKILL_ROOTS[@]}" "$CLAUDE_HOME/agents" "$CLAUDE_HOME/docs" -maxdepth 1 -type l ! -exec test -e {} \; -print | sed 's/^/  /'

[[ -d "$BACKUP" ]] && echo "Replaced files are in ${BACKUP/#$HOME/~} — delete it once everything works."
echo "Done."
