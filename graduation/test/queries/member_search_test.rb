require "test_helper"

class MemberSearchTest < ActiveSupport::TestCase
  test "未入力なら全員を登録順で返し、総数は一覧の件数（COUNT しない）" do
    search = MemberSearch.new("")

    assert_equal User.order(:id).to_a, search.results.to_a
    expected = User.count

    total = nil
    assert_no_queries { total = search.total_count }
    assert_equal expected, total
  end

  test "名前・メールアドレスの部分一致で検索する" do
    assert_equal [ users(:sato) ], MemberSearch.new("佐藤").results.to_a
    assert_equal [ users(:sato) ], MemberSearch.new("KENTA").results.to_a
  end

  test "検索中も、総数は登録メンバー全体の人数" do
    search = MemberSearch.new("佐藤")

    assert_equal 1, search.results.size
    assert_equal User.count, search.total_count
  end
end
