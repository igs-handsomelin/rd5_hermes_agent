# __INSTANCE__

一組隔離的 Hermes Agent 實例。用途:_(填寫)_

## 檔案
- `docker-compose.yml` — 容器定義(image 共用,volume `__INSTANCE___data` 私有)
- `.env.example` — 參數範本(committed)
- `.env` — 真實祕密(**gitignored**,自己填)

## 啟動
```bash
cp .env.example .env      # 填入 token / key / ids
../../lib/up.sh __INSTANCE__
```

## 常用
```bash
docker compose logs -f                       # 看 log
../../lib/configure.sh __INSTANCE__          # 重新套用 .env 設定
docker compose restart                       # 套用設定後重啟 gateway
docker compose down                          # 停(資料留 volume)
docker compose down -v                       # 連資料清掉(不可逆)
```
