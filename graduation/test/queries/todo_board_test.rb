require "test_helper"

class TodoBoardTest < ActiveSupport::TestCase
  setup do
    @meeting = meetings(:teirei) # 参加者: 田中・佐藤
  end

  test "未達成タブには未達成のTODOだけを期限の近い順で返す" do
    board = TodoBoard.new(@meeting)

    assert board.open_tab?
    assert_equal [ todos(:teirei_tanaka_overdue), todos(:teirei_tanaka_open) ], board.todos
  end

  test "達成タブには達成済みのTODOだけを返す" do
    board = TodoBoard.new(@meeting, tab: "done")

    assert_not board.open_tab?
    assert_equal [ todos(:teirei_sato_done) ], board.todos
  end

  test "不明なタブは未達成タブとして扱う" do
    assert_equal "open", TodoBoard.new(@meeting, tab: "unknown").tab
  end

  test "TODOの内容・担当者で絞り込める" do
    assert_equal [ todos(:teirei_tanaka_overdue) ], TodoBoard.new(@meeting, query: "リリース").todos
    assert_equal [], TodoBoard.new(@meeting, user_id: users(:sato).id.to_s).todos
    assert_equal [ todos(:teirei_sato_done) ], TodoBoard.new(@meeting, tab: "done", user_id: users(:sato).id).todos
  end

  test "他の会議のTODOは含まない" do
    assert_not_includes TodoBoard.new(@meeting).todos, todos(:review_tanaka_open)
  end

  test "参加者は参加した順で、メンバーも読み込み済み" do
    board = TodoBoard.new(@meeting)

    assert_equal [ users(:tanaka), users(:sato) ].sort_by { |u| @meeting.participations.find_by(user: u).id }, board.participants
    assert board.participations.all? { |p| p.association(:user).loaded? }
  end

  test "TODOの担当者は読み込み済みの参加者を使い、追加の問い合わせをしない" do
    board = TodoBoard.new(@meeting)
    board.participants # 参加者を先に読み込む

    todos = nil
    assert_queries_count(1) { todos = board.todos } # TODO の SELECT だけ
    assert_no_queries { todos.each { |t| t.user.name } }
    assert_same board.participants.find { |u| u.id == todos.first.user_id }, todos.first.user
  end
end
