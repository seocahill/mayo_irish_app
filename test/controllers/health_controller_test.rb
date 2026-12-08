require "test_helper"

class HealthControllerTest < ActionDispatch::IntegrationTest
  test "answers ok when the database reads and its directory is writable, without signing in" do
    get "/up"

    assert_response :ok
    assert_equal "ok", response.body
    assert_empty response.cookies
  end

  test "answers 503 database when the database can't be read" do
    replacing(User, :limit, ->(*) { raise ActiveRecord::StatementInvalid, "database disk image is malformed" }) do
      get "/up"
    end

    assert_response :service_unavailable
    assert_equal "database", response.body
  end

  test "answers 503 storage when the database directory can't be written to" do
    directory = File.dirname(File.expand_path(ActiveRecord::Base.connection_db_config.database, Rails.root))
    writable = File.method(:writable?)
    replacing(File, :writable?, ->(path) { path.to_s != directory && writable.call(path) }) do
      get "/up"
    end

    assert_response :service_unavailable
    assert_equal "storage", response.body
  end

  private
    # Swap klass.method for the block's duration.
    def replacing(klass, method, implementation)
      original = klass.method(method)
      klass.define_singleton_method(method, &implementation)
      yield
    ensure
      klass.singleton_class.send(:remove_method, method)
      klass.define_singleton_method(method, original) unless klass.respond_to?(method)
    end
end
