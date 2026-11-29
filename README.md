# 会議TODO

定例会議で出た残件タスクを、参加者ごとのTODOとして管理するWebアプリです。

## 本サービスの概要（700文字以内）

定例会議の議題に出た残件タスクに対する参加者各自のTODOを明確化、 フォローアップの推進・達成度を可視化するサービスです。
TODOに日付・担当者情報を書き込み、達成/未達成に振り分ける機能を持ちます。

会議ごとに参加者を登録し、TODOには担当者（その会議の参加者）と期限を設定します。
TODOは「未達成」「達成」のタブに分かれ、未達成は期限の近い順に並び、期限を過ぎたものは「（期限超過）」と赤字で表示されます。
会議は会議名や会議IDで検索でき、存在しない会議IDを指定すると「会議が見つかりません」画面を表示します。

## 画面遷移図

Figma：<https://www.figma.com/design/0rAhJVQi3k8kJVNLQrumxj/%E5%8D%92%E6%A5%AD%E5%88%B6%E4%BD%9C-%E4%BC%9A%E8%AD%B0%E7%AE%A1%E7%90%86%E3%82%A2%E3%83%97%E3%83%AA?node-id=0-1&t=RW3x58wUpaU2QeC6-1>

### 画面一覧

| 画面 | URL | 内容 |
|---|---|---|
| ログイン | `/session/new` | メールアドレスとパスワードでログイン（未ログインの場合はすべての画面からここへ移動） |
| 会議一覧 | `/`（`/meetings`） | 会議のカード一覧（最終更新が新しい順）。会議名・会議IDで検索 |
| 会議の作成・編集 | `/meetings/new`、`/meetings/:id/edit` | 会議名・開催日・概要 |
| 会議画面（TODO） | `/meetings/:id` | 未達成／達成タブ、TODOの検索・担当者での絞り込み、達成の切り替え、参加者の一覧 |
| TODOの追加・編集 | `/meetings/:id/todos/new`、`/meetings/:id/todos/:id/edit` | 内容・担当者（会議の参加者から選択）・期限 |
| 参加者の追加 | `/meetings/:id/participations/new` | まだ参加していないメンバーから選択 |
| メンバー管理 | `/users` | メンバーの一覧・検索・追加・編集・削除 |
| パスワード変更 | `/password/edit` | 現在のパスワードを確認して変更 |
| 会議が見つかりません | — | 存在しない会議ID（URL・検索）で表示（HTTP 404） |

## 機能一覧

### メンバー

- [✓] メンバー登録機能
- [✓] メンバー名登録機能
- [✓] メンバー名変更機能
- [✓] メンバー名削除機能（メンバーごと削除。会議に参加中のメンバーは削除不可）
- [✓] メールアドレス登録機能（前後の空白を除き、小文字にそろえて保存。重複不可）
- [✓] メールアドレス変更機能
- [✓] メールアドレス削除機能（メンバーごと削除。メールアドレスは必須項目のため単独では削除しない）

### ログイン

- [✓] ログイン機能
- [✓] ログインパスワード設定機能（管理者のみ。一般メンバーはパスワードなし＝ログイン不可）
- [✓] ログインパスワード変更機能
- [ ] ログインパスワード削除機能（未実装）

### 会議

- [✓] 会議内容一覧表示機能
- [✓] 会議内容登録機能
- [✓] 会議内容変更機能
- [✓] 会議内容削除機能（参加者・TODOも一緒に削除）
- [✓] 会議ID付与機能
- [✓] 会議ID検索機能
- [✓] 会議IDエラー表示
- [✓] 参加者の追加・削除（参加者を外すと、その会議での担当TODOも削除）

### TODO

- [✓] TODO内容表示機能
- [✓] TODO内容登録機能
- [✓] TODO内容変更機能
- [✓] TODO内容削除機能
- [✓] TODO未達成表示機能
- [✓] TODO未達成上部表示機能（未達成は期限の近い順、期限なしは最後）
- [✓] TODO達成変更機能（達成 ⇔ 未達成を切り替え、達成日時を記録）
- [✓] TODO日付連動機能（期限を過ぎた未達成TODOは「（期限超過）」と赤字で表示）
- [✓] TODO内容検索機能（内容の部分一致・担当者で絞り込み）

### メールアドレス・パスワード変更確認項目

- [✓] メールアドレス
- [✓] パスワード

## 使用技術

| 分類 | 技術 |
|---|---|
| バックエンド | Ruby 4.0 / Ruby on Rails 8.1 |
| フロントエンド | ERB、Hotwire（Turbo・Stimulus）、importmap、Propshaft |
| データベース | PostgreSQL 19 |
| 認証 | `has_secure_password`（bcrypt）＋ セッション |
| テスト | Minitest（Rails）、Vitest ＋ Testing Library（JavaScript）、Zod（入力チェックのスキーマ） |
| Lint・静的解析 | RuboCop、ESLint、Prettier、Brakeman、bundler-audit |
| 開発環境 | Docker Compose（web / db / js） |
| CI | GitHub Actions |

## ER図

リンク先：<https://gyazo.com/collections/b641ca2075c6e5f460f4af3184d2d22f>

```mermaid
erDiagram
  users ||--o{ participations : "会議に参加する"
  meetings ||--o{ participations : "参加者を持つ"
  meetings ||--o{ todos : "TODOを持つ"
  users ||--o{ todos : "担当する"
  participations ||--o{ todos : "担当者は会議の参加者"

  users {
    bigint id PK
    string name "表示名（必須・50文字以内）"
    string email UK "ログイン用メールアドレス（必須・小文字）"
    string password_digest "管理者のみ（一般メンバーは NULL）"
    datetime created_at
    datetime updated_at
  }
  meetings {
    bigint id PK "会議ID"
    string title "会議名（必須・100文字以内）"
    text description "概要"
    date held_on "開催日（必須）"
    datetime created_at
    datetime updated_at "会議一覧の並び順に使用"
  }
  participations {
    bigint id PK
    bigint meeting_id FK
    bigint user_id FK
    datetime created_at
    datetime updated_at
  }
  todos {
    bigint id PK
    bigint meeting_id FK
    bigint user_id FK "担当者"
    string title "内容（必須・200文字以内）"
    date due_on "期限"
    datetime completed_at "達成日時（NULL＝未達成）"
    datetime created_at
    datetime updated_at
  }
```

会議とメンバーは多対多の関係のため、中間テーブル `participations` で結んでいます。

### テーブル詳細

#### users（メンバー）

- name : string / メンバーの表示名（必須、50文字以内）
- email : string / ログイン用メールアドレス（必須、ユニーク制約、前後の空白を除いて小文字で保存）
- password_digest : string / パスワードのハッシュ（ログインする管理者のみ。一般メンバーは NULL）

#### meetings（会議）

- title : string / 会議名（必須、100文字以内）
- description : text / 会議の概要（任意）
- held_on : date / 開催日（必須）
- id は「会議ID」として画面に表示・検索に使用

#### participations（会議の参加者）

- meeting_id : bigint / 会議（外部キー）
- user_id : bigint / メンバー（外部キー）
- (meeting_id, user_id) にユニーク制約（同じメンバーを同じ会議に2回参加させない）

#### todos（TODO）

- meeting_id : bigint / 会議（外部キー）
- user_id : bigint / 担当者（外部キー）
- title : string / TODOの内容（必須、200文字以内）
- due_on : date / 期限（任意）
- completed_at : datetime / 達成日時（NULL なら未達成）

### DB の制約・トリガー

アプリの検証と同じルールを DB 側でも保証し、Rails を通さない SQL でも不正なデータが入らないようにしています（`db/migrate/20261128090005_add_database_constraints_and_triggers.rb`）。

| 種類 | 内容 |
|---|---|
| CHECK 制約 | 名前・会議名・TODOの内容は空白のみ不可（全角空白も空白扱い）、文字数上限、メール形式 |
| 外部キー | TODOの担当者はその会議の参加者に限る（`todos(meeting_id, user_id)` → `participations` の複合外部キー） |
| 外部キー（削除時） | 会議の削除 → 参加者・TODOも削除 ／ 参加者を外す → その会議での担当TODOも削除 ／ 会議に参加中のメンバーは削除不可 |
| トリガー | `users_normalize_email`：メールアドレスを小文字にそろえて保存 |
| トリガー | `todos_touch_meeting`・`participations_touch_meeting`：TODO・参加者の変更で会議の最終更新日時を更新 |

スキーマはトリガーを保存できるよう `db/structure.sql`（SQL 形式）で管理しています。

### ER図の注意点

- [ ] 最新のER図スクリーンショットがPRに掲載されているか
- [✓] テーブル名は複数形になっているか
- [✓] カラムの型は記載されているか
- [✓] 外部キーは適切か
- [✓] リレーションは正しく描かれているか
- [✓] 多対多の関係になっていないか（中間テーブル participations で解消）
- [✓] STIを使用していないか
- [✓] postsテーブルに post_name のような命名をしていないか

## 開発環境のセットアップ

Rails アプリは `graduation/` にあります。Docker（Docker Compose）が必要です。

```bash
cd graduation
docker compose up -d --build   # 初回は DB の作成・マイグレーション・サンプルデータの投入まで自動で行う
```

ブラウザで <http://localhost:3000> を開き、次の管理者アカウントでログインします（開発環境・本番環境 共通）。

| メールアドレス | パスワード |
|---|---|
| admin@example.com | admin |

ログインできるのはこの管理者だけです（サンプルのメンバーはパスワードを持たないため、ログインできません）。メールアドレスは大文字・小文字を区別せず、前後の空白も無視します。

このアカウントは公開されているため、公開先を誰でも操作できます。必要に応じてパスワード変更画面から変更してください（変更したパスワードは、次のデプロイで元に戻りません）。

### よく使うコマンド

```bash
docker compose exec web bin/rails db:migrate   # マイグレーション
docker compose exec web bin/rails db:seed      # サンプルデータの投入（何度実行しても重複しない）
docker compose exec web bin/rails console      # Rails コンソール
docker compose build web                       # Gemfile・Dockerfile.dev を変更したとき
```

## テスト・Lint

| 対象 | コマンド | 内容 |
|---|---|---|
| Rails のテスト | `docker compose exec web bin/rails test` | 画面・登録／更新／削除・未ログインの拒否・主要な流れ（ログイン → 会議作成 → 参加者追加 → TODO追加 → 達成）・DB の制約とトリガー・N+1 の検出（問い合わせ回数） |
| JavaScript のテスト | `docker compose run --rm js npm test` | 入力チェック（Zod スキーマ）、期限切れの判定・並び順・日付の表示形式 |
| カバレッジ | `docker compose run --rm js npm run test:coverage` | Vitest のカバレッジ（`coverage/` に HTML レポート） |
| Ruby の Lint | `docker compose exec web bin/rubocop` | RuboCop |
| JavaScript の Lint | `docker compose run --rm js npm run lint` | ESLint ＋ Prettier（`npm run lint:fix` で自動修正） |

`js` サービスはテスト・Lint 用で、`docker compose up` では起動しません。初回は `docker compose run --rm js npm install` を実行してください。

## CI（GitHub Actions）

PR を出すたび（と `main` への push）に `.github/workflows/ci.yml` が次のジョブを並行して実行します。

| ジョブ | 内容 |
|---|---|
| Lint (Ruby) | RuboCop（指摘は PR の差分に注釈として表示） |
| Lint (JavaScript) | ESLint ＋ Prettier |
| Test (Rails) | PostgreSQL 19 を起動して Rails のテスト |
| Test (JavaScript) | Vitest。カバレッジをジョブのサマリーに表で表示し、HTML レポートを Artifacts に保存 |
| Security scan | Brakeman・bundler-audit・importmap audit |

## デプロイ（Render）

リポジトリ直下の `render.yaml`（Blueprint）で、Web サービスと PostgreSQL 18 をまとめて作成します。

1. Render のダッシュボードで **New → Blueprint** を選び、このリポジトリとデプロイするブランチを選ぶ
2. 内容を確認して作成する
3. デプロイが終わったら、表示された URL（`https://〜.onrender.com`）を開き、`admin@example.com` ／ `admin` でログインする

- 起動時に `bin/render-start` が `db:prepare`（DB の作成・スキーマの読み込み）と `db:seed`（管理者の作成）を実行してからサーバーを起動します
- 管理者 `admin@example.com` ／ `admin` は `db:seed` が作ります。以前の管理者（`admin@example`、または Render で `ADMIN_EMAIL` に入力した管理者）が残っている場合は、このメールアドレスとパスワードに変更して引き継ぎます
- 画面で変更したパスワードは、次のデプロイで `admin` に戻りません
- サンプルデータ（会議・メンバー・TODO）は `SEED_SAMPLE_DATA=true` のときだけ作ります
- `SECRET_KEY_BASE` は Render が生成するため、`config/master.key` を登録する必要はありません
- 本番の DB は1つだけのため、キャッシュ・ジョブ・Action Cable はメモリ上で処理します（このアプリでは未使用）

## 設計

コントローラー・モデルが大きくならないよう、役割ごとに分けています。

| 層 | 場所 | 役割 |
|---|---|---|
| コントローラー | `app/controllers` | 権限確認（ログイン）・入力の受け取り・保存の呼び出しだけを行う |
| モデル | `app/models` | 関連・検証・保存 |
| 業務ルール | `app/rules/todo_rules.rb` | 期限切れの判定、タブ、並び順 |
| DB アクセス | `app/queries` | 一覧の検索・絞り込み・関連データのまとめての取得（`MeetingSearch`・`MemberSearch`・`TodoBoard`・`ParticipantsQuery`） |
| フォーム | `app/forms/password_change.rb` | パスワード変更の検証と保存 |
| 表示 | `app/helpers`・`app/views` | 見た目だけを担当。会議画面はタブ・絞り込み・TODO の表・参加者などの partial に分割 |

一覧ページは行数に関係なく決まった回数の問い合わせで表示します（N+1 問題の防止。`test/integration/query_count_test.rb` で保証）。

期限切れの判定・並び順・入力チェックのルールは、Ruby（`app/rules`・`app/models`）と JavaScript（`app/javascript/lib`）の両方にあります。ルールを変更するときは両方をそろえてください。
