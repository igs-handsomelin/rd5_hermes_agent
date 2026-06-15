# gl_client_helper — 一組隔離的 Hermes Agent

這是「在 Docker 裡跑的 Nous Hermes Agent」的另一組實例,名字叫 **gl_client_helper**。
與 `arkslot_sage` 共用同一個 image,但資料完全獨立。

## 架構

```
~/handsomelin/hermes/
├── hermes-agent/          ← 共用原始碼,build 出 image `hermes-agent`(只 build 一次)
├── arkslot_sage/          ← 第一組
└── gl_client_helper/      ← 這一組(本資料夾)
    ├── docker-compose.yml   image: hermes-agent + 私有 volume gl_client_helper_data
    └── README.md
```

- **image 共用、資料各自獨立**:每組一個 named volume,設定/記憶/技能/登入完全隔離,不碰主機、互不破壞。
- 要再開一組:複製本資料夾 → 把 `gl_client_helper` 全部換成新名字(容器名、volume 名)即可。

## 怎麼重建 image(只有改了原始碼或第一次才需要)

```bash
docker compose -f ~/handsomelin/hermes/hermes-agent/docker-compose.yml build
# 產生 image:hermes-agent
```

## 啟動與使用(在本資料夾內)

```bash
docker compose up -d                        # 啟動(預設 sleep infinity,容器常駐待命)
docker compose exec hermes hermes setup     # 設定大腦/provider(互動)
docker compose exec -it hermes hermes       # 跟 Hermes 對話(互動)
docker compose logs -f                      # 看 log
docker compose down                         # 停掉(資料留在 volume)
docker compose down -v                      # 連資料清掉(不可逆)
```

## 從「待命」切換成「正式 bot」

設好 provider + 訊息平台(如 Telegram)後,把 `docker-compose.yml` 的
`command: ["sleep", "infinity"]` 改成 `command: ["gateway", "run"]`,
再 `docker compose up -d`,它就變成長駐的訊息 bot。

## 待辦

- [ ] (若尚未 build)build 共用 image `hermes-agent`
- [ ] 決定大腦:OpenRouter 免費模型 or 本機 Ollama
- [ ] `hermes setup` 設定 provider
- [ ] 定義 gl_client_helper 的用途(SOUL.md persona)
- [ ] (可選)接訊息平台(如 Telegram —— 用「不同」的 bot token,別跟 arkslot_sage 撞)
