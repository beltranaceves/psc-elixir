defmodule PscWeb.LandingLive.Demo do
  @moduledoc """
  Fake content for the landing page's demos: one fictional startup, ShiftSmart
  (AI restaurant scheduling), told through the two canvases of the built-in
  "Problem–Solution & Business Model Canvas" template, and the Analysis tab's
  report on its BMC.

  The shapes mirror `Psc.Canvas.BuiltinPscBmc` (the PSC's rows, columns, cell
  labels and field titles; the BMC's nine blocks and their placements on a
  16-column board) so the landing page shows the product's real canvases. The
  data is static and never touches the database.
  """

  @psc_columns ["Perceive", "Form", "Consolidate", "Learn"]
  @psc_rows ["Rationale", "Strategy", "Tactics"]

  # {key, label, [{field title or nil, value}]}, row by row.
  @psc_cells [
    {"problem", "Problem",
     [
       {nil,
        "Independent restaurant managers lose ~4 h a week building schedules by gut feel; overstaffing eats 10–15% of labor."}
     ]},
    {"leverage", "Leverage",
     [
       {"Components", "Toast / Square POS data"},
       {"Information", "3 years of sales per location"},
       {"Technology", "Demand forecasting model"}
     ]},
    {"solution_cluster", "Solution",
     [
       {"Warrant", "Schedules follow forecast demand, not habit"},
       {"Backing", "Pilot: −12% labor cost in 8 weeks"},
       {"Prospect", "A weekly schedule approved in 10 minutes"}
     ]},
    {"horizon", "Horizon",
     [
       {"H1", "Scheduling time 4 h → 10 min"},
       {"H2", "Labor forecasting for restaurant groups"},
       {"H3", "Shared shift marketplace across venues"}
     ]},
    {"outer_environment", "Outer Environment",
     [
       {"Implements", "POS APIs"},
       {"People", "Owners, hourly staff"},
       {"Services", "Payroll providers"}
     ]},
    {"inner_environment", "Inner Environment",
     [{nil, "Four people: two engineers, two former restaurant operators."}]},
    {"evolvability_cluster", "Evolvability",
     [
       {"Adoptability", "Runs on the POS they already have"},
       {"Diffusibility", "Staff app invites the next manager"}
     ]},
    {"potential", "Potential", [{nil, "40k independent restaurants in our first five cities."}]},
    {"manifestations", "Manifestations",
     [{nil, "Last-minute call-ins; idle staff on rainy Tuesdays."}]},
    {"capabilities", "Capabilities",
     [{nil, "Hourly forecasts per location; shift swaps on mobile."}]},
    {"merit_cluster", "Merit",
     [
       {"Value", "−12% labor cost"},
       {"Reservation", "Managers distrust the AI"},
       {"Rebuttal", "Every shift stays editable"}
     ]},
    {"mission", "Mission", [{nil, "Give every shift the right crew."}]}
  ]

  # {key, label, text, {x, y, w, h}} on a 16 × 5.5 board, as in the template.
  @bmc_cards [
    {"key_partners", "Key Partners", "POS providers (Toast, Square), restaurant associations",
     {0, 0, 3, 4}},
    {"key_activities", "Key Activities", "Improve the scheduling engine", {3, 0, 3, 2}},
    {"key_resources", "Key Resources", "Scheduling engine, hospitality engineers", {3, 2, 3, 2}},
    {"value_propositions", "Value Propositions",
     "Schedules in 10 minutes instead of 4 hours. 12% lower labor cost. Predictable shifts for staff.",
     {6, 0, 4, 4}},
    {"customer_relationships", "Customer Relationships", "14-day guided onboarding",
     {10, 0, 3, 2}},
    {"channels", "Channels", "Inside sales, POS app stores", {10, 2, 3, 2}},
    {"customer_segments", "Customer Segments",
     "Independent owners, overworked general managers, hourly staff", {13, 0, 3, 4}},
    {"cost_structure", "Cost Structure", "Engineering salaries, cloud hosting, sales",
     {0, 4, 8, 1.5}},
    {"revenue_streams", "Revenue Streams", "$79–149 per location per month", {8, 4, 8, 1.5}}
  ]

  @bmc_height 5.5

  # The Analysis tab's overview tiles: {icon, label, value, detail, tone}.
  @overview [
    {"hero-clock", "Oldest cell", "Revenue Streams", "Last edited 41 days ago", :neutral},
    {"hero-fire", "Most changed", "Value Propositions", "23 edits", :neutral},
    {"hero-arrow-trending-up", "Most edits", "Ana", "48 edits", :positive},
    {"hero-plus", "Net most added", "Leo", "+1.2k chars", :positive}
  ]

  # The findings, worded as the detectors word them and in the panel's order
  # (severity, then kind). The AI finding arrives when the demo runs a review.
  # {id, source, severity, kind, title, detail, cell labels}
  @insights [
    {"ai-pricing", :ai, "warning", "contradiction", "Pricing doesn't match the value proposition",
     "Value Propositions promises a 12% labor saving, but Revenue Streams still shows the $79 price from the March test.",
     ["Value Propositions", "Revenue Streams"]},
    {"duplicate", :heuristic, "warning", "duplicate",
     "Possible duplicate: Key Activities and Key Resources", "Both contain: “scheduling engine”.",
     ["Key Activities", "Key Resources"]},
    {"empty", :heuristic, "warning", "empty", "Customer Relationships has no content yet",
     "Every field in this cell is empty.", ["Customer Relationships"]},
    {"stale", :heuristic, "warning", "stale", "Not touched in 41 days",
     "Revenue Streams was last edited on Oct 19, 2026 while the rest of the canvas has moved on.",
     ["Revenue Streams"]},
    {"relevance", :heuristic, "info", "relevance",
     "Channels may drift from the rest of the canvas",
     "Its wording shares little with the other cells. Check that it is framed from the same perspective.",
     ["Channels"]}
  ]

  # Labels pinned to the blueprint backdrop: ShiftSmart's market map.
  # {label, text, {left, top, width} in percent}
  @image_labels [
    {"Pilot", "Independent restaurants, 12 sites", {12, 30, 30}},
    {"Next", "Groups with 3–10 locations", {57, 14, 26}},
    {"Later", "Hotel food and beverage", {58, 64, 26}}
  ]

  # The Notes tab: the workspace's notes, the open one first. The Deep Dive
  # follows the built-in template's evidence tracker, one BMC block of it.
  # {title, snippet}
  @notes [
    {"Deep Dive", "Evidence tracker per BMC block"},
    {"Interview log", "Oct 14 · three managers at Casa Lupe"},
    {"Pricing experiments", "$79 vs $149 per location"},
    {"Partner calls", "Toast app store review"}
  ]

  @note """
  ## 1. Customer Segments

  ### Hypothesis & Evidence Tracker
  * **Unproven:** owners pay per location, not per seat
  * **Validated:** 9 of 12 managers still schedule *on paper*
  * **Confidence:** Medium

  ### Metrics & Next Actions
  * **KPI:** trial-to-paid above 30%
  * **Next:** interview 5 group operators by Friday
  """

  # The tour's two edits: a line Mika adds at the end, and the word Ana
  # rewrites at the same time.
  @note_addition "* **Next:** shadow a Friday dinner shift"
  @note_change {"Medium", "High"}

  def workspace_name, do: "ShiftSmart"
  def psc_name, do: "Problem–Solution Canvas"
  def bmc_name, do: "Business Model Canvas"

  def psc_columns, do: @psc_columns
  def psc_rows, do: @psc_rows

  @doc "The PSC cells, row by row, as maps with `:key`, `:label` and `:fields`."
  def psc_cells do
    for {key, label, fields} <- @psc_cells, do: %{key: key, label: label, fields: fields}
  end

  @doc "The BMC cards with their placement converted to percent of the board."
  def bmc_cards do
    for {key, label, text, {x, y, w, h}} <- @bmc_cards do
      %{
        key: key,
        label: label,
        text: text,
        style:
          "left: #{pct(x, 16)}%; top: #{pct(y, @bmc_height)}%; " <>
            "width: #{pct(w, 16)}%; height: #{pct(h, @bmc_height)}%;"
      }
    end
  end

  @doc "The Analysis tab's overview tiles."
  def overview do
    for {icon, label, value, detail, tone} <- @overview,
        do: %{icon: icon, label: label, value: value, detail: detail, tone: tone}
  end

  @doc "The Analysis tab's findings, the AI one first."
  def insights do
    for {id, source, severity, kind, title, detail, cells} <- @insights do
      %{
        id: id,
        source: source,
        severity: severity,
        kind: kind,
        title: title,
        detail: detail,
        cells: cells
      }
    end
  end

  def image_labels do
    for {label, text, {left, top, width}} <- @image_labels do
      %{label: label, text: text, style: "left: #{left}%; top: #{top}%; width: #{width}%;"}
    end
  end

  def notes do
    for {title, snippet} <- @notes, do: %{title: title, snippet: snippet}
  end

  @doc "The open note, before the teammate's edit."
  def note, do: @note

  @doc "The line the teammate types at the end of the note."
  def note_addition, do: @note_addition

  @doc "The word the other teammate rewrites, `{before, after}`."
  def note_change, do: @note_change

  defp pct(value, total), do: Float.round(value / total * 100, 3)
end
