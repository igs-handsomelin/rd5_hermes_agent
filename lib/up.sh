#!/usr/bin/env bash
# ============================================================================
# up.sh <instance> — 一鍵把某組 instance 拉起來變長駐 bot:
#   1) docker compose up -d(待命)
#   2) configure.sh 套用 .env(brain + Telegram)
#   3) 切到 gateway run 並重啟
# ============================================================================
set -euo pipefail

INSTANCE="${1:?usage: up.sh <instance-name>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIR="$ROOT/instances/$INSTANCE"
[ -d "$DIR" ] || { echo "✗ 沒有 instances/$INSTANCE"; exit 1; }

echo "→ [$INSTANCE] up -d ..."
( cd "$DIR" && docker compose up -d )

echo "→ [$INSTANCE] 還原知識庫(若有)..."
"$ROOT/lib/push-knowledge.sh" "$INSTANCE"

echo "→ [$INSTANCE] 套用設定 ..."
"$ROOT/lib/configure.sh" "$INSTANCE"

echo "→ [$INSTANCE] 切換為 gateway run ..."
( cd "$DIR" && \
  sed -i 's/command: \["sleep", "infinity"\]/command: ["gateway", "run"]/' docker-compose.yml && \
  docker compose up -d )

echo "✓ [$INSTANCE] 已上線。看 log:  cd instances/$INSTANCE && docker compose logs -f"
