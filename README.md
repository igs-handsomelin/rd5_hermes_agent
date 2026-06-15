# hermes-fleet — 多組 Hermes Agent 機器人的版控與部署

版控「怎麼長出機器人」的骨架,讓你**隨時架下一個 bot**。共用一個 Docker image,
每組 bot 資料、設定、登入完全隔離。祕密永不進 git。

## 目錄

```
fleet/
├── image.lock                 # 共用 image 的上游 commit(可重現 build)
├── new-bot.sh                 # ./new-bot.sh <name> → 生成新 instance
├── lib/
│   ├── configure.sh           # 把某組 .env 套進容器(brain + Telegram)
│   ├── up.sh                  # up + restore knowledge + configure + 切 gateway,一鍵上線
│   ├── pull-knowledge.sh      # 容器 → repo:匯出 SOUL/memories/cron(agent 產生的)
│   └── push-knowledge.sh      # repo → 容器:還原知識 + 安裝自訂 skills
├── template/                  # 新 instance 的範本(__INSTANCE__ 佔位)
└── instances/
    ├── arkslot_sage/          # 測試 bot(Telegram @GL_slot_sage_bot,已上線)
    └── gl_client_helper/      # client helper(brain 已設,平台待接)
```

## 三層模型(誰進 git)

| 層 | 內容 | 進 git |
|----|------|--------|
| 骨架 | `docker-compose.yml`、`template/`、`lib/`、`new-bot.sh`、`.env.example` | ✅ |
| 祕密 | 各 `instances/*/.env`(bot token、API key、user/group ID) | ❌ gitignored |
| 執行狀態 | named volume(sessions、memories)、`../hermes-agent` 上游碼 | ❌ 不追 |

→ 一個 bot = **git 骨架 + 它的 .env + 共用 image**。三者湊齊即可在任何機器重建;
volume 只是跑出來的狀態,壞了重跑 `lib/configure.sh` 就還原設定。

## 前置:build 共用 image(只第一次 / 改了上游碼)

```bash
cd ../hermes-agent && docker compose build      # 產生 hermes-agent:latest(見 image.lock)
```

## 架一個「新」bot

```bash
./new-bot.sh gl_billing_bot                 # 1) 生成 instances/gl_billing_bot/
vim instances/gl_billing_bot/.env           # 2) 填 token / key / 你的 user ID（每個 bot 用不同 token）
./lib/up.sh gl_billing_bot                  # 3) 一鍵上線(up + configure + gateway)
```

## 還原 / 換機重建現有 bot

```bash
cd ../hermes-agent && docker compose build   # 有 image 後
./lib/up.sh arkslot_sage                      # .env 已在(或從你的祕密保管處還原)→ 重建
```

## 知識庫(每個 agent「各自獨立」一個 repo)

這個 `fleet/` repo **只放外殼,不含任何個人資料**。每組 agent 的知識(persona、記憶、
排程、自訂 skill)各自獨立成一個 **private repo**,放在 sibling 的 `../knowledge/<name>/`:

```
~/handsomelin/hermes/
├── fleet/                    ← 本 repo:外殼(可公開) → rd5_hermes_agent.git
└── knowledge/
    ├── arkslot_sage/         ← 自己的 .git → hermes_memory_slot_sage.git (private)
    │   └── SOUL.md, memories/, cron/, skills/
    └── <其他 agent>/         ← 各自獨立 repo,各自 remote
```

知識的存取由本 repo 的腳本跨目錄處理(預設指向 `../knowledge/<name>`,可用環境變數
`HERMES_KNOWLEDGE_ROOT` 覆寫):

```bash
./lib/pull-knowledge.sh arkslot_sage   # 容器 → ../knowledge/arkslot_sage:撈出 agent 產生的知識
( cd ../knowledge/arkslot_sage && git add -A && git commit -m "snapshot" && git push )
./lib/push-knowledge.sh arkslot_sage   # ../knowledge/arkslot_sage → 容器:還原(up.sh 已自動呼叫)
```

分工:**SOUL/memories/cron 由 agent 產生 → pull 撈出**;**自訂 skills 你在 knowledge repo 裡寫 → push 裝入**。
`bundled` 的 74 個內建 skill 不版控(隨 image 更新,見 image.lock)。

## Telegram 存取規則(寫在各組 .env)

- `TELEGRAM_ALLOWED_USERS` — 私訊只放行這些 user ID
- `TELEGRAM_GROUP_ALLOWED_CHATS` — 這些群組內**任何人**都能互動(整群授權)
- `TELEGRAM_REQUIRE_MENTION=true` — 群組要 tag 才回
- `TELEGRAM_UNAUTHORIZED_DM=ignore` — 其他人私訊直接忽略

## 注意

- 全部 `network_mode: host`。Telegram long-poll 不吃對外埠,多組可並存;
  但若多組都要開 dashboard/webhook 對外埠,需改 bridge + 各自 ports 以免撞埠。
- 不要對「gateway 正在 polling 的 bot」呼叫 Telegram `getUpdates`,會搶輪詢。
