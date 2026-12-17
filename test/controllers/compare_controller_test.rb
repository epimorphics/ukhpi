require 'test_helper'

# The compare print view is HTML only. Requests for another format, such as the
# CSV URLs guessed from the print link seen in production (#714), are a client
# error: a 406, made before any API query, and not counted as an internal error.
class CompareControllerTest < ActionDispatch::IntegrationTest
  PRINT_PARAMS = {
    from: '2022-01-01', to: '2025-04-01', in: 'avg', st: 'all', lang: 'en',
    'location[]' => %w[E92000001 W92000004], print: 'true',
  }.freeze

  # Error pages need the exceptions middleware on: see ErrorsControllerTest
  setup do
    env = Rails.application.env_config
    @original_env = env.slice('action_dispatch.show_exceptions', 'action_dispatch.show_detailed_exceptions')
    env['action_dispatch.show_exceptions'] = :all
    env['action_dispatch.show_detailed_exceptions'] = false

    QueryCommand.any_instance.stubs(:results).returns([])
  end

  teardown do
    Rails.application.env_config.merge!(@original_env)
  end

  test 'the print view renders as HTML' do
    QueryCommand.any_instance.stubs(:perform_query)

    get '/compare', params: PRINT_PARAMS

    assert_response :success
  end

  {
    'a .csv extension' => [ '/compare.csv', {}, {} ],
    'a .json extension' => [ '/compare.json', {}, {} ],
    'a format=csv param' => [ '/compare', { format: 'csv' }, {} ],
    'an Accept: application/json header' => [ '/compare', {}, { 'Accept' => 'application/json' } ],
    'an Accept: text/plain header' => [ '/compare', {}, { 'Accept' => 'text/plain' } ],
  }.each do |description, (path, extra_params, headers)|
    test "the print view with #{description} is not acceptable, without querying" do
      QueryCommand.any_instance.expects(:perform_query).never

      assert_no_difference -> { internal_error_count }, 'counted as an internal error' do
        get path, params: PRINT_PARAMS.merge(extra_params), headers: headers
      end

      assert_response :not_acceptable
    end
  end

  private

  def internal_error_count
    Prometheus::Client.registry.get(:internal_application_error).values.values.sum
  end
end
