require "test_helper"

class MeetingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @meeting = meetings(:teirei)
    sign_in_as users(:admin)
  end

  # --- 登録 ---

  test "会議を登録すると会議画面へ移動する" do
    assert_difference "Meeting.count", 1 do
      post meetings_path, params: { meeting: { title: "週次MTG", held_on: "2026-12-01", description: "毎週の確認" } }
    end

    meeting = Meeting.order(:id).last
    assert_redirected_to meeting_path(meeting)
    assert_equal "会議を作成しました。", flash[:notice]
    assert_equal [ "週次MTG", Date.new(2026, 12, 1), "毎週の確認" ], [ meeting.title, meeting.held_on, meeting.description ]
  end

  test "会議名・開催日が空なら登録せず、エラーを表示する" do
    assert_no_difference "Meeting.count" do
      post meetings_path, params: { meeting: { title: "", held_on: "" } }
    end

    assert_response :unprocessable_entity
    assert_select ".errs li", text: "会議名を入力してください"
    assert_select ".errs li", text: "開催日を入力してください"
  end

  test "会議名が101文字以上なら登録しない" do
    assert_no_difference "Meeting.count" do
      post meetings_path, params: { meeting: { title: "あ" * 101, held_on: "2026-12-01" } }
    end
    assert_response :unprocessable_entity
    assert_select ".errs li", text: "会議名は100文字以内で入力してください"
  end

  # --- 更新 ---

  test "会議を更新する" do
    patch meeting_path(@meeting), params: { meeting: { title: "プロダクト定例（改）", held_on: "2026-11-30" } }

    assert_redirected_to meeting_path(@meeting)
    assert_equal "会議を更新しました。", flash[:notice]
    @meeting.reload
    assert_equal "プロダクト定例（改）", @meeting.title
    assert_equal Date.new(2026, 11, 30), @meeting.held_on
  end

  test "不正な値では更新しない" do
    patch meeting_path(@meeting), params: { meeting: { title: "" } }

    assert_response :unprocessable_entity
    assert_equal "プロダクト定例", @meeting.reload.title
  end

  # --- 削除 ---

  test "会議を削除すると、その会議のTODOと参加者も削除される" do
    todo_ids = @meeting.todo_ids
    participation_ids = @meeting.participation_ids

    assert_difference "Meeting.count", -1 do
      delete meeting_path(@meeting)
    end

    assert_redirected_to meetings_path
    assert_response :see_other
    assert_empty Todo.where(id: todo_ids)
    assert_empty Participation.where(id: participation_ids)
    assert Todo.exists?(todos(:review_tanaka_open).id), "他の会議のTODOは残る"
  end

  # --- 表示・検索 ---

  test "会議画面の未達成タブは期限の近い順、期限切れには（期限超過）を表示する" do
    get meeting_path(@meeting)

    assert_response :success
    titles = css_select("tbody tr td b").map(&:text)
    assert_equal [ todos(:teirei_tanaka_overdue).title, todos(:teirei_tanaka_open).title ], titles
    assert_select "tr.od td.late", text: /（期限超過）/, count: 1
  end

  test "会議画面の達成タブには達成済みのTODOだけを表示する" do
    get meeting_path(@meeting, tab: "done")

    assert_equal [ todos(:teirei_sato_done).title ], css_select("tbody tr td b").map(&:text)
  end

  test "存在しない会議IDは404画面" do
    get meeting_path(id: 0)

    assert_response :not_found
    assert_select "h1", "会議が見つかりません"
  end

  test "会議一覧は会議名で検索できる" do
    get meetings_path(q: "デザイン")

    assert_response :success
    assert_select "article.card h3", count: 1, text: "デザインレビュー"
  end

  test "会議IDで検索できる" do
    get meetings_path(q: @meeting.id.to_s)

    assert_select "article.card h3", text: "プロダクト定例"
  end

  test "存在しない会議IDで検索すると404画面に検索したIDを表示する" do
    get meetings_path(q: "999999")

    assert_response :not_found
    assert_select "p b", text: "会議ID「999999」"
  end
end
