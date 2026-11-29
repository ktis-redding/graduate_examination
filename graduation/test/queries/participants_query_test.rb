require "test_helper"

class ParticipantsQueryTest < ActiveSupport::TestCase
  test "participants は会議の参加者を参加した順で返す" do
    meeting = meetings(:teirei)
    expected = meeting.participations.order(:id).map(&:user)

    assert_equal expected, ParticipantsQuery.participants(meeting).to_a
  end

  test "candidates はまだ参加していないメンバーだけを返す（1回の問い合わせ）" do
    meeting = meetings(:teirei)

    candidates = nil
    assert_queries_count(1) { candidates = ParticipantsQuery.candidates(meeting).to_a }
    assert_equal [ users(:admin), users(:suzuki) ].sort_by(&:id), candidates
  end
end
