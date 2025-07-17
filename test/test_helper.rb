require "simplecov"
require "simplecov_json_formatter"
require "webmock/minitest"

SimpleCov.formatter = SimpleCov::Formatter::JSONFormatter
SimpleCov.start
WebMock.disable_net_connect!(allow_localhost: true)

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "minitest/mock"
require "active_storage/engine"
require "ostruct"

Dir[Rails.root.join("test/support/*.rb")].map { |f| require f }

module TestData
  Source = Struct.new(:name, :setup)

  def self.included(klass)
    klass.extend(ClassMethods)
  end

  module ClassMethods
    def test_data_sources
      @sources
    end

    def test_data_source(name, &block)
      @sources ||= []
      @sources << Source.new(name, block)
      define_method(name, block)
    end
  end
end

module ActiveSupport
  class TestCase
    include TestData

    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...

    def self.fake_omniauth_data(user)
      { "provider" => "vfitrack",
        "uid" => user.id,
        "info" => { "username" => user.name },
        "credentials" => { "token" => "l82WNlKSo2TNbUjeiJcgxj5y9woNiv6_yVSycMMeAk8",
                           "expires_at" => 1_738_017_918, "expires" => true },
        "extra" =>
          { "raw_info" =>
              { "access_token" => "l82WNlKSo2TNbUjeiJcgxj5y9woNiv6_yVSycMMeAk8",
                "token_type" => "Bearer",
                "expires_in" => 7199,
                "scope" => "read",
                "created_at" => 1_738_010_719,
                "username" => "User1",
                "userid" => user.id } } }
    end

    def sign_in(user)
      OmniAuth.config.test_mode = true
      OmniAuth.config.add_mock(:vfitrack, self.class.fake_omniauth_data(user))
      Rails.application.env_config["omniauth.auth"] = OmniAuth.config.mock_auth[:vfitrack]
      get vfitrack_login_url
    end
  end
end
