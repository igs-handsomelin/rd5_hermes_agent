#!/usr/bin/env bash
# ============================================================================
# pull-knowledge.sh <instance> — 從容器把「agent 產生的知識」匯出到 host 供版控。
#   匯出:SOUL.md(persona)、memories/、cron/(排程)
#   排除:*.lock、cron/output、sessions、快取
#   注意:自訂 skills 不在這裡 pull —— 它們由你「在 repo 裡撰寫」,
#         放 instances/<name>/knowledge/skills/<skill>/,由 push-knowledge 裝進容器。
# ============================================================================
set -euo pipefail

INSTANCE="${1:?usage: pull-knowledge.sh <instance-name>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# 每個 agent 的知識各自獨立成一個 repo:  ../knowledge/<name>/  (自己的 .git)
KROOT="${HERMES_KNOWLEDGE_ROOT:-$(cd "$ROOT/.." && pwd)/knowledge}"
KDIR="$KROOT/$INSTANCE"
CN="$INSTANCE"
docker inspect "$CN" >/dev/null 2>&1 || { echo "✗ 容器 $CN 未啟動"; exit 1; }

mkdir -p "$KDIR"
rm -rf "$KDIR/memories" "$KDIR/cron" "$KDIR/skills" "$KDIR/SOUL.md" 2>/dev/null || true

# SOUL.md + memories + cron(排除 lock / output)
docker exec -u root "$CN" sh -lc '
  cd /opt/data
  items=""
  [ -f SOUL.md ] && items="$items SOUL.md"
  [ -d memories ] && items="$items memories"
  [ -d cron ] && items="$items cron"
  tar -cf - --exclude="*.lock" --exclude="cron/output" --exclude="cron/*.lock" $items 2>/dev/null
' | tar -C "$KDIR" -xf - 2>/dev/null || true

mkdir -p "$KDIR"
echo "✓ [$INSTANCE] 知識庫已匯出到 $KDIR"
find "$KDIR" -maxdepth 2 -type f 2>/dev/null | sed "s#$KROOT/##" | head -20
echo "→ 記得:cd $KDIR && git add -A && git commit"
