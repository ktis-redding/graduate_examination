# メンバー管理の検索（DB アクセス）：名前・メールアドレスの部分一致、登録順
class MemberSearch
  attr_reader :query

  def initialize(query)
    @query = query.to_s.strip
  end

  def results
    @results ||= begin
      scope = User.all
      if query.present?
        pattern = "%#{User.sanitize_sql_like(query)}%"
        scope = scope.where("name ILIKE :pattern OR email ILIKE :pattern", pattern: pattern)
      end
      scope.order(:id).load
    end
  end

  # 登録メンバーの総数。検索していなければ一覧の件数と同じなので COUNT を発行しない
  def total_count
    @total_count ||= query.present? ? User.count : results.size
  end
end
