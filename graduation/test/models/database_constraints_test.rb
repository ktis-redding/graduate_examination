require "test_helper"

# DB（PostgreSQL）の制約・トリガーのテスト。
# Rails のバリデーションやコールバックを通さず SQL を直接実行し、DB だけでルールが守られることを確認する。
# 仕様は db/migrate/20261128090005_add_database_constraints_and_triggers.rb を参照。
class DatabaseConstraintsTest < ActiveSupport::TestCase
  setup do
    @meeting = meetings(:teirei)   # 参加者: 田中・佐藤
    @other   = meetings(:review)   # 参加者: 田中
    @tanaka  = users(:tanaka)
    @sato    = users(:sato)
    @suzuki  = users(:suzuki)      # どの会議にも参加していない
  end

  # --- NOT NULL ---

  test "必須カラムに NULL は入らない" do
    assert_db_rejects ActiveRecord::NotNullViolation, insert_user(name: nil, email: "x@example.com")
    assert_db_rejects ActiveRecord::NotNullViolation, insert_user(name: "x", email: nil)
    assert_db_rejects ActiveRecord::NotNullViolation, insert_meeting(title: nil)
    assert_db_rejects ActiveRecord::NotNullViolation, insert_meeting(held_on: nil)
    assert_db_rejects ActiveRecord::NotNullViolation, insert_todo(title: nil)
    assert_db_rejects ActiveRecord::NotNullViolation, insert_todo(user_id: nil)
    assert_db_rejects ActiveRecord::NotNullViolation, insert_participation(meeting_id: nil)
  end

  test "任意カラム（概要・期限・達成日時・パスワード）は NULL でよい" do
    assert_db_accepts insert_meeting(description: nil)
    assert_db_accepts insert_todo(due_on: nil, completed_at: nil)
    assert_db_accepts insert_user(password_digest: nil)
  end

  # --- CHECK: 空白のみ不可 ---

  test "名前・会議名・TODOの内容は、空文字・空白のみ・全角空白のみを拒否する" do
    [ "", "   ", "　　", " \t\n　" ].each do |blank|
      assert_db_rejects ActiveRecord::CheckViolation, insert_user(name: blank), "users.name = #{blank.inspect}"
      assert_db_rejects ActiveRecord::CheckViolation, insert_meeting(title: blank), "meetings.title = #{blank.inspect}"
      assert_db_rejects ActiveRecord::CheckViolation, insert_todo(title: blank), "todos.title = #{blank.inspect}"
    end
  end

  test "前後に空白があっても中身があれば受け付ける" do
    assert_db_accepts insert_user(name: "　田中　")
    assert_db_accepts insert_meeting(title: " 定例 ")
  end

  # --- CHECK: 文字数上限（文字数で数える。絵文字も1文字） ---

  test "文字数の上限ちょうどは受け付け、1文字でも超えると拒否する" do
    { users: [ :name, 50 ], meetings: [ :title, 100 ], todos: [ :title, 200 ] }.each do |table, (column, max)|
      insert = method("insert_#{table.to_s.singularize}")

      assert_db_accepts insert.call(column => "あ" * max)
      assert_db_accepts insert.call(column => "👍" * max) # バイト数ではなく文字数
      assert_db_rejects ActiveRecord::CheckViolation, insert.call(column => "あ" * (max + 1)), "#{table}.#{column}"
    end
  end

  # --- CHECK: メール形式 ---

  test "メールアドレスは @ を1つ含み、空白を含まない形式だけを受け付ける" do
    %w[someone@example.com a+b@sub.example.co.jp user@localhost].each do |email|
      assert_db_accepts insert_user(email: email)
    end
    [ "admin", "admin@", "@example.com", "ad min@example.com", "admin@@example.com" ].each do |email|
      assert_db_rejects ActiveRecord::CheckViolation, insert_user(email: email), email
    end
  end

  # --- トリガー: メールアドレスの正規化 ---

  test "メールアドレスは前後の空白を除いて小文字で保存される（INSERT）" do
    id = select_value(insert_user(email: "  Sho.Takahashi@Example.COM  ") + " RETURNING id")

    assert_equal "sho.takahashi@example.com", select_value("SELECT email FROM users WHERE id = #{id}")
  end

  test "メールアドレスの変更時も小文字で保存される（UPDATE）" do
    execute "UPDATE users SET email = 'Aoi.SUZUKI@Example.com' WHERE id = #{@suzuki.id}"

    assert_equal "aoi.suzuki@example.com", @suzuki.reload.email
  end

  test "小文字化してから一意性を判定する（大文字小文字違いの重複を拒否）" do
    assert_db_rejects ActiveRecord::RecordNotUnique, insert_user(email: "MISAKI.TANAKA@EXAMPLE.COM")
    assert_db_rejects ActiveRecord::RecordNotUnique, insert_user(email: " misaki.tanaka@example.com ")
  end

  # --- 一意制約 ---

  test "同じメンバーを同じ会議に2回参加させられない" do
    assert_db_rejects ActiveRecord::RecordNotUnique, insert_participation(meeting_id: @meeting.id, user_id: @tanaka.id)
    assert_db_accepts insert_participation(meeting_id: @meeting.id, user_id: @suzuki.id)
  end

  # --- 外部キー: TODOの担当者は会議の参加者 ---

  test "会議の参加者でないメンバーを担当者にしたTODOは拒否する" do
    error = assert_db_rejects ActiveRecord::InvalidForeignKey, insert_todo(user_id: @suzuki.id)
    assert_match "fk_todos_assignee_participates", error.message

    # 別の会議（review）には佐藤さんは参加していない
    assert_db_rejects ActiveRecord::InvalidForeignKey, insert_todo(meeting_id: @other.id, user_id: @sato.id)
  end

  test "TODOの担当者を、参加者でないメンバーに変更することもできない" do
    todo = todos(:teirei_tanaka_open)

    assert_db_rejects ActiveRecord::InvalidForeignKey, "UPDATE todos SET user_id = #{@suzuki.id} WHERE id = #{todo.id}"
    assert_db_accepts "UPDATE todos SET user_id = #{@sato.id} WHERE id = #{todo.id}"
  end

  test "存在しない会議・メンバーは参照できない" do
    assert_db_rejects ActiveRecord::InvalidForeignKey, insert_participation(meeting_id: 0)
    assert_db_rejects ActiveRecord::InvalidForeignKey, insert_participation(user_id: 0)
    assert_db_rejects ActiveRecord::InvalidForeignKey, insert_todo(meeting_id: 0)
  end

  # --- 外部キー: 削除時の動作 ---

  test "会議を削除すると、その会議の参加者とTODOも削除される（他の会議は残る）" do
    execute "DELETE FROM meetings WHERE id = #{@meeting.id}"

    assert_equal 0, count("participations", meeting_id: @meeting.id)
    assert_equal 0, count("todos", meeting_id: @meeting.id)
    assert_equal 1, count("participations", meeting_id: @other.id)
    assert_equal 1, count("todos", meeting_id: @other.id)
  end

  test "参加者を外すと、その会議での担当TODOも削除される（他の会議・他の人のTODOは残る）" do
    execute "DELETE FROM participations WHERE meeting_id = #{@meeting.id} AND user_id = #{@tanaka.id}"

    assert_equal 0, count("todos", meeting_id: @meeting.id, user_id: @tanaka.id)
    assert_equal 1, count("todos", meeting_id: @meeting.id, user_id: @sato.id)
    assert_equal 1, count("todos", meeting_id: @other.id, user_id: @tanaka.id)
  end

  # ON DELETE RESTRICT の違反は PG::RestrictViolation（SQLSTATE 23001）。
  # Rails はこれを InvalidForeignKey（23503）に変換せず StatementInvalid のまま返すため、原因の例外で確認する。
  test "会議に参加中・TODOを担当中のメンバーは削除できない" do
    error = assert_db_rejects ActiveRecord::StatementInvalid, "DELETE FROM users WHERE id = #{@tanaka.id}"
    assert_kind_of PG::RestrictViolation, error.cause
    assert User.exists?(@tanaka.id)

    # TODOを全部消しても、参加者として残っている限り削除できない
    execute "DELETE FROM todos WHERE user_id = #{@tanaka.id}"
    error = assert_db_rejects ActiveRecord::StatementInvalid, "DELETE FROM users WHERE id = #{@tanaka.id}"
    assert_match "participations", error.message
  end

  test "どの会議にも参加していないメンバーは削除できる" do
    assert_db_accepts "DELETE FROM users WHERE id = #{@suzuki.id}"
    assert_not User.exists?(@suzuki.id)
  end

  # --- トリガー: 会議の最終更新日時 ---

  test "TODOの追加・変更・削除で、会議の updated_at が更新される" do
    todo = todos(:teirei_tanaka_open)

    assert_touches_meeting(@meeting) { execute insert_todo }
    assert_touches_meeting(@meeting) { execute "UPDATE todos SET completed_at = now() WHERE id = #{todo.id}" }
    assert_touches_meeting(@meeting) { execute "DELETE FROM todos WHERE id = #{todo.id}" }
  end

  test "参加者の追加・削除で、会議の updated_at が更新される" do
    assert_touches_meeting(@meeting) { execute insert_participation(user_id: @suzuki.id) }
    assert_touches_meeting(@meeting) { execute "DELETE FROM participations WHERE meeting_id = #{@meeting.id} AND user_id = #{@suzuki.id}" }
  end

  test "TODOを別の会議へ移すと、移動元と移動先の両方の会議が更新される" do
    todo = todos(:teirei_tanaka_open) # 田中さんは両方の会議に参加している

    assert_touches_meeting(@meeting) do
      assert_touches_meeting(@other) { execute "UPDATE todos SET meeting_id = #{@other.id} WHERE id = #{todo.id}" }
    end
  end

  test "関係のない会議の updated_at は変わらない" do
    age(@other)

    assert_no_changes -> { @other.reload.updated_at } do
      execute insert_todo
      execute "UPDATE todos SET completed_at = now() WHERE meeting_id = #{@meeting.id}"
    end
  end

  test "会議の削除（参加者・TODOの連鎖削除でトリガーが動く場合）もエラーにならない" do
    assert_db_accepts "DELETE FROM meetings WHERE id = #{@meeting.id}"
  end

  private

  def connection = ActiveRecord::Base.connection
  def execute(sql) = connection.execute(sql)
  def select_value(sql) = connection.select_value(sql)
  def q(value) = connection.quote(value)

  def count(table, **where)
    select_value("SELECT count(*) FROM #{table} WHERE " + where.map { |k, v| "#{k} = #{q(v)}" }.join(" AND "))
  end

  # 失敗するはずの SQL はセーブポイント内で実行する（PostgreSQL はエラーでトランザクション全体が中断されるため）
  def assert_db_rejects(error_class, sql, message = nil)
    assert_raises(error_class, message || sql) do
      connection.transaction(requires_new: true) { execute(sql) }
    end
  end

  def assert_db_accepts(sql)
    assert_nothing_raised do
      connection.transaction(requires_new: true) { execute(sql) }
    end
  end

  def age(meeting)
    meeting.update_column(:updated_at, Time.zone.local(2000, 1, 1))
  end

  def assert_touches_meeting(meeting, &block)
    age(meeting)
    block.call
    assert_operator meeting.reload.updated_at, :>, Time.zone.local(2000, 1, 1), "会議「#{meeting.title}」の updated_at が更新されていない"
  end

  # 以下、未指定の項目は正しい値で埋めた INSERT 文を返す
  def insert_user(name: "テスト ユーザー", email: "test.#{SecureRandom.hex(4)}@example.com", password_digest: nil)
    "INSERT INTO users (name, email, password_digest, created_at, updated_at) " \
      "VALUES (#{q(name)}, #{q(email)}, #{q(password_digest)}, now(), now())"
  end

  def insert_meeting(title: "テスト会議", held_on: Date.current, description: "概要")
    "INSERT INTO meetings (title, held_on, description, created_at, updated_at) " \
      "VALUES (#{q(title)}, #{q(held_on)}, #{q(description)}, now(), now())"
  end

  def insert_participation(meeting_id: @meeting.id, user_id: @suzuki.id)
    "INSERT INTO participations (meeting_id, user_id, created_at, updated_at) VALUES (#{q(meeting_id)}, #{q(user_id)}, now(), now())"
  end

  def insert_todo(meeting_id: @meeting.id, user_id: @tanaka.id, title: "テストTODO", due_on: nil, completed_at: nil)
    "INSERT INTO todos (meeting_id, user_id, title, due_on, completed_at, created_at, updated_at) " \
      "VALUES (#{q(meeting_id)}, #{q(user_id)}, #{q(title)}, #{q(due_on)}, #{q(completed_at)}, now(), now())"
  end
end
