defmodule Psc.CanvasBuiltinTemplatesTest do
  use Psc.DataCase, async: true

  alias Psc.AccountsFixtures
  alias Psc.Canvas

  setup do
    Canvas.seed_builtin_templates()
    :ok
  end

  describe "seed_builtin_templates/0" do
    test "creates the defaults once and is idempotent" do
      # The setup already seeded them.
      assert {0, 5} = Canvas.seed_builtin_templates()

      assert %{built_in: true, slug: "psc", public: true} = Canvas.get_template_by_slug("psc")
      assert %{built_in: true, slug: "scratchpad"} = Canvas.get_template_by_slug("scratchpad")
    end

    test "never overwrites an edited default" do
      psc = Canvas.get_template_by_slug("psc")
      {:ok, _edited} = Canvas.update_template(psc, %{"name" => "Renamed default"})

      assert {0, 5} = Canvas.seed_builtin_templates()
      assert Canvas.get_template_by_slug("psc").name == "Renamed default"
    end

    test "a built-in cannot be deleted" do
      psc = Canvas.get_template_by_slug("psc")

      assert {:error, :built_in} = Canvas.delete_template(psc)
      assert Canvas.get_template_by_slug("psc")
    end

    test "the built-in fields are not castable" do
      user = AccountsFixtures.user_fixture()

      {:ok, template} =
        Canvas.create_template(user.id, %{
          "name" => "User template",
          "layout_map" => Psc.CanvasFixtures.template_layout_map_fixture(),
          "built_in" => true,
          "slug" => "psc"
        })

      refute template.built_in
      assert is_nil(template.slug)
    end
  end

  describe "access" do
    test "every user sees and can use the defaults" do
      user = AccountsFixtures.user_fixture()

      slugs = user |> Canvas.list_templates() |> Enum.map(& &1.slug)
      assert "psc" in slugs
      assert "scratchpad" in slugs
      assert "bento" in slugs
      assert "image" in slugs

      psc = Canvas.get_template_by_slug("psc")
      assert Canvas.can_access_template?(psc, user.email)
      assert Canvas.can_access_template?(psc, "stranger@example.com")
    end

    test "instantiating the PSC default reproduces the 12-cell grid" do
      user = AccountsFixtures.user_fixture()
      psc = Canvas.get_template_by_slug("psc")

      assert {:ok, canvas} = Canvas.instantiate_template(psc, user.id, %{"name" => "Mine"})

      assert length(canvas.cells["rows"]) == 3
      assert length(canvas.cells["columns"]) == 4
      assert Map.has_key?(canvas.cells, "problem")
      assert Map.has_key?(canvas.cells, "mission")
      assert canvas.cells["leverage"]["technology"] == ""
    end

    test "the PSC layout map has a definition for every grid cell" do
      layout_map = Canvas.psc_layout_map()

      keys = layout_map["layout"] |> List.flatten() |> MapSet.new()
      assert MapSet.new(Map.keys(layout_map["cells"])) == keys

      for {_key, cell} <- layout_map["cells"] do
        assert cell["fields"] != []
        assert Map.keys(cell["defaults"]) |> Enum.sort() == Enum.sort(cell["fields"])
      end
    end

    test "the scratchpad default opens its canvas in single-note mode" do
      user = AccountsFixtures.user_fixture()
      scratchpad = Canvas.get_template_by_slug("scratchpad")

      assert {:ok, canvas} =
               Canvas.instantiate_template(scratchpad, user.id, %{"name" => "Notes"})

      assert canvas.notes_mode == "single"
    end

    test "the PSC + BMC default makes a workspace with both canvases and their agent" do
      user = AccountsFixtures.user_fixture()
      template = Canvas.get_template_by_slug("psc_bmc")

      assert %{built_in: true, public: true} = template
      assert {:ok, workspace} = Canvas.instantiate_template(template, user.id)

      cells = workspace.cells

      assert [%{"id" => "main", "name" => "Problem–Solution Canvas"}, %{"id" => "bmc"} = bmc] =
               Psc.Canvas.Canvases.list(cells)

      assert bmc["name"] == "Business Model Canvas"

      # The PSC as used in practice: custom labels, field titles and fulcrums.
      assert cells["solution_cluster"]["label"] == "Solution"
      assert cells["solution_cluster"]["titles"]["content"] == "Prospect"
      assert cells["horizon"]["titles"] == %{"content" => "H1"}

      assert Enum.map(cells["fulcrums"], & &1["name"]) ==
               ["Manifestations", "Capabilities", "Merit", "Mission"]

      board = Psc.Canvas.Canvases.view(cells, "bmc")
      assert Psc.Canvas.Structure.bento?(board)

      assert board |> Psc.Canvas.Structure.cards() |> Enum.map(& &1.key) |> Enum.sort() ==
               ~w(channels cost_structure customer_relationships customer_segments key_activities
                  key_partners key_resources revenue_streams value_propositions)

      assert board["value_propositions"]["content"] == ""

      # The agent knows both canvases, with the BMC's two roles and three files.
      config = workspace.agent_config
      assert config["prompt"] =~ "PROBLEM–SOLUTION CANVAS"
      assert config["prompt"] =~ "BUSINESS MODEL CANVAS"
      assert String.length(config["prompt"]) <= 8_000
      assert Enum.map(config["roles"], & &1["name"]) == ["Interviewer Companion", "Reviewer"]
      assert config["default_role"] == "interviewer"

      assert workspace.id |> Psc.Agent.Files.list_canvas() |> Enum.map(& &1.path) ==
               ~w(docs/bmc_example.md docs/bmc_guide.md docs/psc_guide.md)

      assert [%{title: "Deep Dive"}] = Psc.Notes.list_notes(workspace.id)
      assert workspace.notes_mode == "single"
    end
  end
end
