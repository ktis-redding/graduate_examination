# 会議画面（TODO ボード）に表示するデータの取得（DB アクセス）。
# 参加者・TODO・担当者を、行数に関係なく決まった回数の問い合わせでまとめて読み込む。
#   会議の参加者（1回）＋ 参加者のメンバー（1回）＋ TODO（1回）。担当者は参加者から割り当てるので0回。
class TodoBoard
  attr_reader :meeting, :tab, :query, :user_id

  def initialize(meeting, tab: nil, query: nil, user_id: nil)
    @meeting = meeting
    @tab = TodoRules.tab(tab)
    @query = query.to_s.strip
    @user_id = user_id.presence
  end

  def open_tab?
    tab == "open"
  end

  # 右側の参加者一覧（参加した順）
  def participations
    @participations ||= meeting.participations.includes(:user).order(:id).to_a
  end

  # 担当者の絞り込みの選択肢
  def participants
    @participants ||= participations.map(&:user)
  end

  # 表示するタブの TODO（TodoRules の並び順）
  def todos
    @todos ||= begin
      records = filtered_todos.order(*TodoRules.order_for(tab)).to_a
      # TODO の担当者は必ずこの会議の参加者（DB の複合外部キーで保証）なので、読み込み済みの参加者を割り当てる。
      # 見つからない担当者がいれば、その分だけまとめて1回で取得する。
      ActiveRecord::Associations::Preloader.new(records: records, associations: :user, available_records: participants).call
      records
    end
  end

  private

  def filtered_todos
    scope = meeting.todos
    scope = open_tab? ? scope.where(completed_at: nil) : scope.where.not(completed_at: nil)
    scope = scope.where("title ILIKE ?", "%#{Todo.sanitize_sql_like(query)}%") if query.present?
    scope = scope.where(user_id: user_id) if user_id
    scope
  end
end
