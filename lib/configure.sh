#!/usr/bin/env bash
# ============================================================================
# configure.sh <instance> — 把某組 instance 的 .env 套用進它的容器。
#   - brain(model/provider/base_url/api_key)用官方 `hermes config set`
#   - Telegram 祕密/IDs 寫進容器 /opt/data/.env(hermes 原生會讀)
# 容器需已啟動(docker compose up -d)。套用後通常要 `docker compose restart`。
# ============================================================================
set -euo pipefail

INSTANCE="${1:?usage: configure.sh <instance-name>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENVF="$ROOT/instances/$INSTANCE/.env"
CN="$INSTANCE"   # container_name == instance name

[ -f "$ENVF" ] || { echo "✗ 找不到 $ENVF(先 cp .env.example .env 並填值)"; exit 1; }
docker inspect "$CN" >/dev/null 2>&1 || { echo "✗ 容器 $CN 未啟動,先 docker compose up -d"; exit 1; }

# shellcheck disable=SC1090
set -a; . "$ENVF"; set +a

hx() { docker exec -u hermes -e HERMES_HOME=/opt/data "$CN" \
        sh -lc "PATH=/opt/hermes/bin:/opt/hermes/.venv/bin:\$PATH hermes $*"; }

echo "→ [$INSTANCE] 套用 brain 設定 ..."
hx config set model.default  "${HERMES_MODEL:?}"   >/dev/null
hx config set model.provider "${HERMES_PROVIDER:?}" >/dev/null
hx config set model.base_url "${HERMES_BASE_URL:?}" >/dev/null
hx config set model.api_key  "${HERMES_API_KEY:?}"  >/dev/null
[ -n "${TELEGRAM_UNAUTHORIZED_DM:-}" ] && \
  hx config set telegram.unauthorized_dm_behavior "${TELEGRAM_UNAUTHORIZED_DM}" >/dev/null

echo "→ [$INSTANCE] 寫入 Telegram /opt/data/.env ..."
docker exec -u root -i "$CN" sh -lc \
  'cat > /opt/data/.env && chown hermes:hermes /opt/data/.env && chmod 600 /opt/data/.env' <<EOF
# Managed by fleet/lib/configure.sh — 來源:instances/$INSTANCE/.env
TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN:-}
TELEGRAM_ALLOWED_USERS=${TELEGRAM_ALLOWED_USERS:-}
TELEGRAM_GROUP_ALLOWED_CHATS=${TELEGRAM_GROUP_ALLOWED_CHATS:-}
TELEGRAM_REQUIRE_MENTION=${TELEGRAM_REQUIRE_MENTION:-true}
TELEGRAM_HOME_CHANNEL=${TELEGRAM_HOME_CHANNEL:-}
EOF

echo "✓ [$INSTANCE] 設定完成。若已是 gateway 模式,記得 docker compose restart 套用。"
