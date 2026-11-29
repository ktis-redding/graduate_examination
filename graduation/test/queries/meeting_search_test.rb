require "test_helper"

class MeetingSearchTest < ActiveSupport::TestCase
  test "未入力なら全件を最終更新の新しい順で返す" do
    meetings(:review).touch
    search = MeetingSearch.new(nil)

    assert_equal [ meetings(:review), meetings(:teirei) ], search.results.to_a
    assert_not search.missing_id?
  end

  test "会議名の部分一致で検索する（大文字小文字・前後の空白は無視）" do
    assert_equal [ meetings(:review) ], MeetingSearch.new(" デザイン ").results.to_a
  end

  test "LIKE の特殊文字（% _）はそのままの文字として扱う" do
    assert_empty MeetingSearch.new("%").results
    assert_empty MeetingSearch.new("_").results
  end

  test "数字だけなら会議IDでも検索する" do
    search = MeetingSearch.new(meetings(:teirei).id.to_s)

    assert search.id_query?
    assert_equal [ meetings(:teirei) ], search.results.to_a
    assert_not search.missing_id?
  end

  test "存在しない会議IDなら missing_id? が true" do
    search = MeetingSearch.new("999999")

    assert_empty search.results
    assert search.missing_id?
  end

  test "数字以外で該当なしは missing_id? にならない（一覧に「該当なし」を出す）" do
    search = MeetingSearch.new("存在しない会議")

    assert_empty search.results
    assert_not search.missing_id?
  end

  test "結果は読み込み済みで、件数・有無の確認で追加の問い合わせをしない" do
    results = MeetingSearch.new(nil).results

    assert results.loaded?
    assert_no_queries do
      results.size
      results.any?
    end
  end
end
