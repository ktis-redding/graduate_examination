# アプリ（app/models）のルールを DB 側でも保証する。Rails を通さない SQL や一括処理でも不正なデータが入らないようにする。
#
# 制約
#   - 必須（空白だけも不可。全角空白 U+3000 も空白扱い）・文字数上限・メール形式の CHECK 制約
#   - 会議を削除すると参加者・TODO も削除（ON DELETE CASCADE）
#   - 会議に参加中／TODO を担当中のメンバーは削除不可（ON DELETE RESTRICT）
#   - TODO の担当者はその会議の参加者に限る（todos(meeting_id, user_id) → participations の複合外部キー）
#     参加者を外すと、その会議での担当 TODO も削除（ON DELETE CASCADE）
# トリガー
#   - users_normalize_email: メールアドレスを前後の空白除去＋小文字化して保存
#   - *_touch_meeting: 参加者・TODO の追加／変更／削除で会議の updated_at を更新（会議一覧の並び順）
class AddDatabaseConstraintsAndTriggers < ActiveRecord::Migration[8.1]
  # 空白以外の文字を1文字以上含む（[[:space:]] はロケール次第で全角空白を含まないので明示する）
  NOT_BLANK = "~ '[^[:space:]\\u3000]'".freeze

  def up
    # --- CHECK 制約 ---
    add_check_constraint :users, "name #{NOT_BLANK}", name: "users_name_not_blank"
    add_check_constraint :users, "char_length(name) <= 50", name: "users_name_length"
    add_check_constraint :users, "email ~ '^[^@[:space:]]+@[^@[:space:]]+$'", name: "users_email_format"
    add_check_constraint :meetings, "title #{NOT_BLANK}", name: "meetings_title_not_blank"
    add_check_constraint :meetings, "char_length(title) <= 100", name: "meetings_title_length"
    add_check_constraint :todos, "title #{NOT_BLANK}", name: "todos_title_not_blank"
    add_check_constraint :todos, "char_length(title) <= 200", name: "todos_title_length"

    # --- 外部キー（削除時の動作を明示） ---
    remove_foreign_key :participations, :meetings
    remove_foreign_key :participations, :users
    remove_foreign_key :todos, :meetings
    remove_foreign_key :todos, :users
    add_foreign_key :participations, :meetings, on_delete: :cascade
    add_foreign_key :participations, :users, on_delete: :restrict
    add_foreign_key :todos, :meetings, on_delete: :cascade
    add_foreign_key :todos, :users, on_delete: :restrict

    # TODO の担当者は会議の参加者でなければならない
    add_index :todos, %i[meeting_id user_id]
    add_foreign_key :todos, :participations, column: %i[meeting_id user_id], primary_key: %i[meeting_id user_id],
                                             on_delete: :cascade, name: "fk_todos_assignee_participates"

    # --- トリガー ---
    execute <<~SQL
      CREATE FUNCTION normalize_user_email() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        NEW.email := lower(btrim(NEW.email));
        RETURN NEW;
      END;
      $$;

      CREATE TRIGGER users_normalize_email
        BEFORE INSERT OR UPDATE OF email ON users
        FOR EACH ROW EXECUTE FUNCTION normalize_user_email();

      CREATE FUNCTION touch_meeting() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        IF TG_OP IN ('UPDATE', 'DELETE') THEN
          UPDATE meetings SET updated_at = now() WHERE id = OLD.meeting_id;
        END IF;
        IF TG_OP IN ('INSERT', 'UPDATE') AND (TG_OP = 'INSERT' OR NEW.meeting_id IS DISTINCT FROM OLD.meeting_id) THEN
          UPDATE meetings SET updated_at = now() WHERE id = NEW.meeting_id;
        END IF;
        RETURN NULL;
      END;
      $$;

      CREATE TRIGGER todos_touch_meeting
        AFTER INSERT OR UPDATE OR DELETE ON todos
        FOR EACH ROW EXECUTE FUNCTION touch_meeting();

      CREATE TRIGGER participations_touch_meeting
        AFTER INSERT OR UPDATE OR DELETE ON participations
        FOR EACH ROW EXECUTE FUNCTION touch_meeting();
    SQL
  end

  def down
    execute <<~SQL
      DROP TRIGGER participations_touch_meeting ON participations;
      DROP TRIGGER todos_touch_meeting ON todos;
      DROP FUNCTION touch_meeting();
      DROP TRIGGER users_normalize_email ON users;
      DROP FUNCTION normalize_user_email();
    SQL

    remove_foreign_key :todos, name: "fk_todos_assignee_participates"
    remove_index :todos, %i[meeting_id user_id]

    remove_foreign_key :todos, :users
    remove_foreign_key :todos, :meetings
    remove_foreign_key :participations, :users
    remove_foreign_key :participations, :meetings
    add_foreign_key :participations, :meetings
    add_foreign_key :participations, :users
    add_foreign_key :todos, :meetings
    add_foreign_key :todos, :users

    %w[users_name_not_blank users_name_length users_email_format].each { |n| remove_check_constraint :users, name: n }
    %w[meetings_title_not_blank meetings_title_length].each { |n| remove_check_constraint :meetings, name: n }
    %w[todos_title_not_blank todos_title_length].each { |n| remove_check_constraint :todos, name: n }
  end
end
