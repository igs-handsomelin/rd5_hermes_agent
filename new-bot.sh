#!/usr/bin/env bash
# ============================================================================
# new-bot.sh <name> — 從 template 生成一組新的 Hermes bot instance。
#   產生 instances/<name>/{docker-compose.yml, .env.example, README.md}
#   並把 .env.example 複製成 .env 等你填。完全不碰其他組。
# ============================================================================
set -euo pipefail

NAME="${1:?usage: ./new-bot.sh <instance-name>   (e.g. ./new-bot.sh gl_billing_bot)}"
case "$NAME" in
  *[!a-zA-Z0-9_]*) echo "✗ 名稱只允許英數與底線:$NAME"; exit 1 ;;
esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DST="$ROOT/instances/$NAME"
[ -e "$DST" ] && { echo "✗ instances/$NAME 已存在"; exit 1; }

mkdir -p "$DST"
for f in docker-compose.yml .env.example README.md; do
  sed "s/__INSTANCE__/$NAME/g" "$ROOT/template/$f" > "$DST/$f"
done
cp "$DST/.env.example" "$DST/.env"

# 每個 agent 的知識各自獨立 repo;先把該組目錄骨架建好(自訂 skills 放這)
KROOT="${HERMES_KNOWLEDGE_ROOT:-$(cd "$ROOT/.." && pwd)/knowledge}"
KSK="$KROOT/$NAME/skills"
mkdir -p "$KSK"
[ -f "$KSK/README.md" ] || printf '%s\n' \
  '# 自訂 skills 放這裡:一個 skill 一個資料夾(含 SKILL.md / DESCRIPTION.md)。' \
  '# push-knowledge.sh 會裝進容器 /opt/data/skills/。bundled 的不放這。' > "$KSK/README.md"

cat <<EOF
✓ 已建立 instances/$NAME

下一步:
  1) 編輯祕密:    instances/$NAME/.env   (填 HERMES_API_KEY、TELEGRAM_BOT_TOKEN、你的 user/group ID)
  2) 一鍵上線:    ./lib/up.sh $NAME
  3) 看 log:       cd instances/$NAME && docker compose logs -f

注意:.env 已被 .gitignore 排除,不會進 git。每個 bot 請用不同的 Telegram token。
EOF
