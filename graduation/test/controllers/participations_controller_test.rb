require "test_helper"

class ParticipationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @meeting = meetings(:teirei)
    sign_in_as users(:admin)
  end

  test "参加者追加の候補には、まだ参加していないメンバーだけが出る" do
    get new_meeting_participation_path(@meeting)

    assert_response :success
    options = css_select("select option").map(&:text)
    assert_includes options, "鈴木 葵"
    assert_not_includes options, "田中 美咲"
    assert_not_includes options, "佐藤 健太"
  end

  test "参加者を追加する" do
    assert_difference -> { @meeting.participations.count }, 1 do
      post meeting_participations_path(@meeting), params: { participation: { user_id: users(:suzuki).id } }
    end

    assert_redirected_to meeting_path(@meeting)
    assert_equal "鈴木 葵さんを参加者に追加しました。", flash[:notice]
    assert_includes @meeting.users.reload, users(:suzuki)
  end

  test "すでに参加しているメンバーは重複して追加しない" do
    assert_no_difference "Participation.count" do
      post meeting_participations_path(@meeting), params: { participation: { user_id: users(:tanaka).id } }
    end
    assert_response :unprocessable_entity
  end

  test "メンバーを選ばずに追加はできない" do
    assert_no_difference "Participation.count" do
      post meeting_participations_path(@meeting), params: { participation: { user_id: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "参加者を外すと、その会議での担当TODOも削除される（他の会議のTODOは残る）" do
    participation = participations(:teirei_tanaka)

    assert_difference -> { @meeting.participations.count } => -1, -> { @meeting.todos.where(user: users(:tanaka)).count } => -2 do
      delete meeting_participation_path(@meeting, participation)
    end

    assert_redirected_to meeting_path(@meeting)
    assert_response :see_other
    assert_equal "田中 美咲さんを参加者から外しました。", flash[:notice]
    assert Todo.exists?(todos(:review_tanaka_open).id), "別の会議の田中さんのTODOは残る"
    assert Todo.exists?(todos(:teirei_sato_done).id), "同じ会議の他の人のTODOは残る"
  end

  test "別の会議の参加者IDを指定しても外せない（404）" do
    assert_no_difference "Participation.count" do
      delete meeting_participation_path(@meeting, participations(:review_tanaka))
    end
    assert_response :not_found
  end

  test "存在しない会議への参加者追加は404画面" do
    post meeting_participations_path(meeting_id: 0), params: { participation: { user_id: users(:suzuki).id } }

    assert_response :not_found
    assert_select "h1", "会議が見つかりません"
  end
end
