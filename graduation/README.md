# 会議TODO（Rails アプリ）

サービスの概要・ER図・機能一覧・設計は、リポジトリ直下の [README](../README.md) を参照してください。

## Dockerを使った環境準備(イメージのビルド)

```bash
docker compose up -d --build
```

<http://localhost:3000> を開き、`admin@example.com` ／ `admin` でログインします。

## テスト・Lint

```bash
docker compose exec web bin/rails test        # Rails のテスト
docker compose exec web bin/rubocop           # Ruby の Lint
docker compose run --rm js npm install        # 初回のみ
docker compose run --rm js npm test           # JavaScript のテスト
docker compose run --rm js npm run lint       # ESLint + Prettier
```
