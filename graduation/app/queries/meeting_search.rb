# 会議一覧の検索（DB アクセス）
#   - 会議名の部分一致。数字だけなら会議IDの完全一致も対象にする
#   - 最終更新が新しい順
class MeetingSearch
  attr_reader :query

  def initialize(query)
    @query = query.to_s.strip
  end

  # 画面で size / any? / each を使っても1回の SELECT で済むよう、読み込み済みで返す
  def results
    @results ||= begin
      scope = Meeting.all
      if query.present?
        scope = scope.where("title ILIKE ?", "%#{Meeting.sanitize_sql_like(query)}%")
        scope = scope.or(Meeting.where(id: query.to_i)) if id_query?
      end
      scope.order(updated_at: :desc, id: :desc).load
    end
  end

  def id_query?
    query.match?(/\A\d+\z/)
  end

  # 会議IDで検索して1件も見つからない（「会議が見つかりません」画面を出す）
  def missing_id?
    id_query? && results.none?
  end
end
