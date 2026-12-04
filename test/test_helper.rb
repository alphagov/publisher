ENV["RAILS_ENV"] = "test"
# Must go at top of file
require "simplecov"
SimpleCov.start

require File.expand_path("../config/environment", __dir__)

require "rails/test_help"
require "minitest/autorun"
require "mocha/minitest"
require "webmock/minitest"
require "gds_api/test_helpers/publishing_api"
require "selenium_error_patch"
require "support/tag_test_helpers"
require "support/tab_test_helpers"
require "support/holidays_test_helpers"
require "support/action_processor_helpers"
require "support/factories"
require "support/fact_check_manager_api_helpers"
require "support/host_content_update_test_helpers"
require "support/local_services"
require "support/presenter_test_helpers"
require "support/signon_api_helpers"

require "govuk_schemas/assert_matchers"
require "govuk_sidekiq/testing"

# Sidekiq logs "connecting to Redis" at INFO when it lazily builds its client pool
# (on the first perform_async in each process), even though inline mode never connects.
Sidekiq.default_configuration.logger.level = Logger::WARN

WebMock.disable_net_connect!(allow_localhost: true)
Rails.application.load_tasks if Rake::Task.tasks.empty?
Rake::Task["db:test:prepare"].invoke

class ActiveSupport::TestCase
  # Setup all fixtures in test/fixtures/*.(yml|csv) for all tests in alphabetical order.
  #
  # Note: You'll currently still have to declare fixtures explicitly in integration tests
  # -- they do not yet inherit this setting
  # fixtures :all

  # Add more helper methods to be used by all tests here...

  include Minitest::Assertions
  include WebMock::API
  include GovukSchemas::AssertMatchers

  parallelize(workers: :number_of_processors)

  parallelize_setup do |worker|
    SimpleCov.command_name "#{SimpleCov.command_name}-#{worker}"
  end

  parallelize_teardown do |_worker|
    SimpleCov.result
  end

  setup do
    Sidekiq::Testing.inline!
    stub_any_publishing_api_call
    FactoryBot.rewind_sequences

    @test_strategy = Flipflop::FeatureSet.current.test!
    @test_strategy.switch!(:fact_check_manager_api, false)
    @test_strategy.switch!(:show_link_to_content_block_manager, false)
    @test_strategy.switch!(:feature_for_tests, true)
  end

  def without_metadata_denormalisation(*klasses, &_block)
    klasses.each { |klass| klass.any_instance.stubs(:denormalise_metadata).returns(true) }
    result = yield
    klasses.each { |klass| klass.any_instance.unstub(:denormalise_metadata) }
    result
  end

  def stub_register_published_content
    stub_register_with_publishing_api
  end

  def stub_register_with_publishing_api
    WebMock.stub_request(:put, %r{publishing-api.dev.gov.uk/v2/content/.*})
    WebMock.stub_request(:post, %r{publishing-api.dev.gov.uk/v2/content/.*/publish})
  end

  teardown do
    WebMock.reset!
    Sidekiq::Worker.clear_all
    Sidekiq::Testing.inline!
    stub_any_publishing_api_call
  end

  def login_as(user)
    request.env["warden"] = stub(authenticate!: true, authenticated?: true, user:)
  end

  def login_as_govuk_editor
    @user = FactoryBot.create(:user, :govuk_editor, name: "Stub User", organisation_slug: "government-digital-service")
    login_as(@user)
  end

  def login_as_welsh_editor
    @user = FactoryBot.create(:user, :welsh_editor, name: "Stub User")
    login_as(@user)
  end

  def login_as_homepage_editor
    @user = FactoryBot.create(:user, :homepage_editor, name: "Stub User")
    login_as(@user)
  end

  # Users that we need for internal tasks but should not be publicly visible
  def create_internal_users
    [FactoryBot.create(:user, name: "Content Modelling E2E User", permissions: %w[signin govuk_editor]),
     FactoryBot.create(:user, name: "Signon API Client (permission and suspension updater)", permissions: %w[signin govuk_editor]),
     FactoryBot.create(:user, name: "Smokey (test user)", permissions: %w[signin govuk_editor])]
  end

  alias_method :login_as_stub_user, :login_as_govuk_editor

  include GdsApi::TestHelpers::PublishingApi
  include TagTestHelpers
  include TabTestHelpers
  include HolidaysTestHelpers
  include FactCheckManagerApiHelpers
  include ActionProcessorHelpers
  extend PresenterTestHelpers
  include SignonApiHelpers
  include HostContentUpdateHelpers
  include FactoryBot::Syntax::Methods

  Shoulda::Matchers.configure do |config|
    config.integrate do |with|
      with.test_framework :minitest
      with.library :rails
    end
  end
end
