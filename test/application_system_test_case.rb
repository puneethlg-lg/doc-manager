require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  if ENV["DOCKER"]

    Capybara.server_host = "0.0.0.0"
    Capybara.app_host = "http://#{ENV.fetch('HOSTNAME')}:#{Capybara.server_port}"

    WebMock.disable_net_connect!(allow: ["selenium:4444", "0.0.0.0"])

    Capybara.register_driver :selenium_remote_chrome do |app|
      options = Selenium::WebDriver::Chrome::Options.new
      options.add_argument("--headless")
      options.add_argument("--no-sandbox")
      options.add_argument("--disable-dev-shm-usage")
      options.add_argument("--window-size=1400,1400")

      Capybara::Selenium::Driver.new(
        app,
        browser: :remote,
        url: "http://selenium:4444/wd/hub",
        options: options,
      )
    end

    driven_by :selenium_remote_chrome
  else
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]
  end

  def mock_oauth_login(user)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:vfitrack] = self.class.fake_omniauth_data(user)
    visit vfitrack_login_path # triggers the callback and logs in the user
  end
end
