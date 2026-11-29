ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    # ログインフォームと同じ POST /session でログインする
    def sign_in_as(user, password: "admin")
      post session_path, params: { email: user.email, password: password }
      assert_redirected_to root_path, "ログインに失敗しました（#{user.email}）"
    end

    # ブロック内で DB に実際に送られた SQL を返す（スキーマ確認・トランザクション制御・クエリキャッシュの再利用は除く）。
    # テストではリクエストをまたいでクエリキャッシュが残るため、計測前に消して本番と同じ条件にする。
    def capture_sql(&block)
      ActiveRecord::Base.connection.clear_query_cache
      queries = []
      counter = lambda do |*, payload|
        next if payload[:cached] || payload[:name].in?(%w[SCHEMA TRANSACTION])

        queries << payload[:sql].squish
      end
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
      queries
    end

    # 直前のレスポンスがログイン画面へのリダイレクト（未ログインの拒否）であること
    def assert_requires_login
      assert_redirected_to new_session_path
      assert_equal "ログインしてください。", flash[:alert]
    end
  end
end
