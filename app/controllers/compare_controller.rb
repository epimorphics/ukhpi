# Controller for the user action of copmaring statistics between two or more
# locations
class CompareController < ApplicationController
  layout 'application'

  def show
    if params.delete(:print)
      render_print
    else
      render_interactive(setup_view_state)
    end
  end

  private

  def setup_view_state
    user_compare_selections = validated(UserCompareSelections.new(params))
    query_results = perform_query(user_compare_selections) unless user_compare_selections.search?

    CompareLocationsPresenter.new(user_compare_selections, query_results)
  end

  def render_interactive(view_state)
    @view_state = view_state
  end

  # The print view is HTML only. Any other format raises UnknownFormat, which Rails
  # answers with a 406, before the view state is built, so no API query is made.
  def render_print
    respond_to do |format|
      format.html do
        render_interactive(setup_view_state)
        render 'compare/print', layout: 'print'
      end
    end
  end

  def perform_query(user_compare_selections)
    query_results = {}
    base_selection = UserSelections.new(
      __safe_params: {
        'from' => user_compare_selections.from_date,
        'to' => user_compare_selections.to_date,
      }
    )

    user_compare_selections.selected_locations.each do |location|
      query_results[location.label] = query_with(base_selection, location)
    end

    query_results
  end

  def query_with(base_selection, location)
    selections = base_selection.with('location', location.uri)
    query_command = QueryCommand.new(selections)
    query_command.perform_query
    query_command.results
  end
end
