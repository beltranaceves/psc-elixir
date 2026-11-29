defmodule PscWeb.WorkspaceLive.BoardIds do
  @moduledoc """
  DOM ids for a board. The editor can show two canvases side by side; the left
  pane keeps the plain ids (they are test hooks) and the right pane renders the
  same components with a prefix, so no id appears twice on the page.
  """

  @doc "The id with the board's prefix, or nil when there is no id."
  def bid(_prefix, id) when id in [nil, false], do: nil
  def bid(prefix, id), do: prefix <> id
end
