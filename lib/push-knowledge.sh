#!/usr/bin/env bash
# ============================================================================
# push-knowledge.sh <instance> — 把 host 版控的知識庫還原進容器(換機/重建時)。
#   來源:instances/<instance>/knowledge/  →  /opt/data/
#   還原後修正擁有者為 hermes:hermes。memories/cron 不覆蓋既有的(用 merge)。
# ============================================================================
set -euo pipefail

INSTANCE="${1:?usage: push-knowledge.sh <instance-name>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KROOT="${HERMES_KNOWLEDGE_ROOT:-$(cd "$ROOT/.." && pwd)/knowledge}"
KDIR="$KROOT/$INSTANCE"
CN="$INSTANCE"
docker inspect "$CN" >/dev/null 2>&1 || { echo "✗ 容器 $CN 未啟動"; exit 1; }
[ -d "$KDIR" ] || { echo "ℹ️  沒有 knowledge/,跳過"; exit 0; }
[ -n "$(ls -A "$KDIR" 2>/dev/null)" ] || { echo "ℹ️  knowledge/ 是空的,跳過"; exit 0; }

# SOUL.md / memories / cron:tar 進 /opt/data(skills 併入既有 skills/)
( cd "$KDIR" && tar -cf - $( [ -e SOUL.md ] && echo SOUL.md; [ -d memories ] && echo memories; [ -d cron ] && echo cron ) 2>/dev/null ) \
  | docker exec -i -u root "$CN" sh -lc 'tar -C /opt/data -xf - 2>/dev/null' || true

if [ -d "$KDIR/skills" ] && [ -n "$(ls -A "$KDIR/skills" 2>/dev/null)" ]; then
  ( cd "$KDIR/skills" && tar -cf - . 2>/dev/null ) \
    | docker exec -i -u root "$CN" sh -lc 'mkdir -p /opt/data/skills && tar -C /opt/data/skills -xf - 2>/dev/null' || true
fi

# 修正擁有者 + memories 權限
docker exec -u root "$CN" sh -lc '
  for p in SOUL.md memories cron skills; do
    [ -e "/opt/data/$p" ] && chown -R hermes:hermes "/opt/data/$p"
  done
  [ -d /opt/data/memories ] && chmod 700 /opt/data/memories
' || true

echo "✓ [$INSTANCE] 知識庫已還原進容器。gateway 模式記得 docker compose restart。"
