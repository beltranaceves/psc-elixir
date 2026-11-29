defmodule Psc.Canvas.BuiltinPscBmc do
  @moduledoc """
  The built-in "Problem–Solution & Business Model Canvas" template: a workspace
  with two canvases side by side and an agent that knows both.

  - Canvas 1 is the Problem–Solution Canvas as used in practice: the 3 × 4 table
    with custom labels, the Warrant / Backing / Prospect fields of Solution, the
    H1–H3 horizons and four fulcrums.
  - Canvas 2 is a Business Model Canvas: the nine blocks on a 16-column board.
  - The notes are a single scratchpad, "Deep Dive", an evidence tracker per BMC
    block.

  The long texts live in `priv/builtin_templates/psc_bmc/` and are read at
  compile time, so a release carries them without touching the file system.
  """

  @dir Path.expand("../../../priv/builtin_templates/psc_bmc", __DIR__)

  @prompt_path Path.join(@dir, "prompt.md")
  @interviewer_path Path.join(@dir, "roles/interviewer.md")
  @reviewer_path Path.join(@dir, "roles/reviewer.md")
  @note_path Path.join(@dir, "notes/deep_dive.md")

  @file_specs [
    {"docs/psc_guide.md",
     "The Problem–Solution Canvas, cell by cell: fields, field titles and fulcrums."},
    {"docs/bmc_guide.md",
     "The Business Model Canvas method: the nine blocks, the order and the questions to ask."},
    {"docs/bmc_example.md",
     "BUSINESS MODEL CANVAS: ShiftSmart (AI-powered Restaurant Scheduling), a filled example."}
  ]

  for path <- [@prompt_path, @interviewer_path, @reviewer_path, @note_path] do
    @external_resource path
  end

  for {path, _description} <- @file_specs do
    @external_resource Path.join([@dir, "files", path])
  end

  @prompt File.read!(@prompt_path)
  @interviewer File.read!(@interviewer_path)
  @reviewer File.read!(@reviewer_path)
  @note File.read!(@note_path)
  @files (for {path, description} <- @file_specs do
            %{
              "path" => path,
              "description" => description,
              "content" => File.read!(Path.join([@dir, "files", path]))
            }
          end)

  @bmc_id "bmc"

  @doc "The template's `layout_map`: the PSC first, the BMC as a second canvas."
  def layout_map do
    psc_board()
    |> Map.put("notes_mode", "single")
    |> Map.put("notes", [%{"title" => "Deep Dive", "content" => @note}])
    |> Map.put("$canvases", %{
      "order" => ["main", @bmc_id],
      "names" => %{"main" => "Problem–Solution Canvas", @bmc_id => "Business Model Canvas"},
      "data" => %{@bmc_id => bmc_board()}
    })
  end

  @doc "The agent setup a workspace from this template starts with."
  def agent_config do
    %{
      "prompt" => @prompt,
      "roles" => [
        %{
          "key" => "interviewer",
          "name" => "Interviewer Companion",
          "instructions" => @interviewer
        },
        %{"key" => "reviewer", "name" => "Reviewer", "instructions" => @reviewer}
      ],
      "default_role" => "interviewer",
      "tools" => nil
    }
  end

  @doc "The reference files, as `Psc.Agent.Files` drafts."
  def files, do: @files

  defp psc_board do
    cell = fn label, fields, titles ->
      base = %{"label" => label, "fields" => fields, "defaults" => Map.new(fields, &{&1, ""})}
      if titles == %{}, do: base, else: Map.put(base, "titles", titles)
    end

    %{
      "rows" => [
        %{"id" => "rationale", "label" => "Rationale"},
        %{"id" => "strategy", "label" => "Strategy"},
        %{"id" => "tactics", "label" => "Tactics"}
      ],
      "columns" => [
        %{"id" => "perceive", "label" => "Perceive"},
        %{"id" => "form", "label" => "Form"},
        %{"id" => "consolidate", "label" => "Consolidate"},
        %{"id" => "learn", "label" => "Learn"}
      ],
      "layout" => [
        ["problem", "leverage", "solution_cluster", "horizon"],
        ["outer_environment", "inner_environment", "evolvability_cluster", "potential"],
        ["manifestations", "capabilities", "merit_cluster", "mission"]
      ],
      "cells" => %{
        "problem" => cell.("Problem", ["content"], %{}),
        "leverage" =>
          cell.(
            "Leverage",
            ["components", "human_resources", "information", "technology"],
            %{}
          ),
        "solution_cluster" =>
          cell.(
            "Solution",
            ["Solution", "Warrant", "content"],
            %{"Solution" => "Warrant", "Warrant" => "Backing", "content" => "Prospect"}
          ),
        "horizon" => cell.("Horizon", ["content", "H2", "H3"], %{"content" => "H1"}),
        "outer_environment" =>
          cell.(
            "Outer Environment",
            [
              "external_implements",
              "external_people",
              "external_repositories",
              "external_services"
            ],
            %{}
          ),
        "inner_environment" => cell.("Inner Environment", ["content"], %{}),
        "evolvability_cluster" => cell.("Evolvability", ["adoptability", "diffusibility"], %{}),
        "potential" => cell.("Potential", ["content"], %{}),
        "manifestations" => cell.("Manifestations", ["content"], %{}),
        "capabilities" => cell.("Capabilities", ["content"], %{}),
        "merit_cluster" => cell.("Merit", ["rebuttal", "reservation", "value"], %{}),
        "mission" => cell.("Mission", ["content"], %{})
      },
      "fulcrum_mode" => "single",
      "fulcrums" => [
        fulcrum("f1", "Manifestations", "sky", ["problem", "outer_environment"]),
        fulcrum("f2", "Capabilities", "violet", ["leverage", "inner_environment"]),
        fulcrum("f3", "Merit", "emerald", []),
        fulcrum("f4", "Mission", "amber", ["solution_cluster", "evolvability_cluster"])
      ]
    }
  end

  # Every fulcrum ends in the Tactics row.
  defp fulcrum(id, name, color, cells) do
    %{
      "id" => id,
      "name" => name,
      "color" => color,
      "cells" => cells ++ ["manifestations", "capabilities", "merit_cluster", "mission"]
    }
  end

  defp bmc_board do
    card = fn label, hint, x, y, w, h ->
      %{
        "label" => label,
        "hint" => hint,
        "fields" => ["content"],
        "defaults" => %{"content" => ""},
        "placement" => %{"x" => x, "y" => y, "w" => w, "h" => h}
      }
    end

    %{
      "layout_mode" => "bento",
      "bento_columns" => 16,
      "bento_rows" => 10,
      "key_partners" =>
        card.(
          "Key Partners",
          "Who are our key partners and suppliers? Which resources and activities do they provide?",
          0,
          0,
          3,
          4
        ),
      "key_activities" =>
        card.(
          "Key Activities",
          "What must we do every day to deliver the value proposition?",
          3,
          0,
          3,
          2
        ),
      "key_resources" =>
        card.(
          "Key Resources",
          "Which assets (people, technology, IP, funding) do the offer, channels and revenue need?",
          3,
          2,
          3,
          2
        ),
      "value_propositions" =>
        card.(
          "Value Propositions",
          "What problem do we solve, with what offer, and why would they choose us?",
          6,
          0,
          4,
          4
        ),
      "customer_relationships" =>
        card.(
          "Customer Relationships",
          "How do we get, keep and grow each segment: personal, automated or community?",
          10,
          0,
          3,
          2
        ),
      "channels" =>
        card.(
          "Channels",
          "How do our segments want to be reached, and which channels are cost-effective?",
          10,
          2,
          3,
          2
        ),
      "customer_segments" =>
        card.(
          "Customer Segments",
          "Who are we creating value for, and what job are they trying to get done?",
          13,
          0,
          3,
          4
        ),
      "cost_structure" =>
        card.(
          "Cost Structure",
          "What are the most important costs, and which resources and activities drive them?",
          0,
          4,
          8,
          1.5
        ),
      "revenue_streams" =>
        card.(
          "Revenue Streams",
          "For what value are customers willing to pay, how, and how much per stream?",
          8,
          4,
          8,
          1.5
        )
    }
  end
end
