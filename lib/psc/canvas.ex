defmodule Psc.Canvas do
  @moduledoc """
  The Canvas context for managing strategic planning canvases.
  Supports collaborative editing with cell-level operations.
  """

  import Ecto.Query, warn: false
  require Logger
  alias Psc.Repo
  alias Psc.Canvas.Workspace
  alias Psc.Canvas.WorkspacePivot
  alias Psc.Canvas.EditStats
  alias Psc.Canvas.Layout
  alias Psc.Canvas.NotesMode
  alias Psc.Canvas.Structure
  alias Psc.Agent.Config, as: AgentConfig
  alias Psc.Agent.Files, as: AgentFiles

  # The built-in Problem–Solution Canvas: the 12-cell grid (Perceive / Form /
  # Consolidate / Learn × Rationale / Strategy / Tactics) that used to be the
  # schema's silent default. It is an explicit choice now — the picker's PSC
  # card — so a canvas without a template can be truly blank.
  @psc_cells %{
    "columns" => [
      %{"id" => "perceive", "label" => "Perceive"},
      %{"id" => "form", "label" => "Form"},
      %{"id" => "consolidate", "label" => "Consolidate"},
      %{"id" => "learn", "label" => "Learn"}
    ],
    "rows" => [
      %{"id" => "rationale", "label" => "Rationale"},
      %{"id" => "strategy", "label" => "Strategy"},
      %{"id" => "tactics", "label" => "Tactics"}
    ],
    "layout" => [
      ["problem", "leverage", "solution_cluster", "horizon"],
      ["outer_environment", "inner_environment", "evolvability_cluster", "potential"],
      ["manifestations", "capabilities", "merit_cluster", "mission"]
    ],
    "problem" => %{
      "row" => "rationale",
      "column" => "perceive",
      "content" => ""
    },
    "leverage" => %{
      "row" => "rationale",
      "column" => "form",
      "technology" => "",
      "components" => "",
      "information" => "",
      "human_resources" => ""
    },
    "solution_cluster" => %{
      "row" => "rationale",
      "column" => "consolidate",
      "content" => ""
    },
    "horizon" => %{
      "row" => "rationale",
      "column" => "learn",
      "content" => ""
    },
    "outer_environment" => %{
      "row" => "strategy",
      "column" => "perceive",
      "external_services" => "",
      "external_implements" => "",
      "external_repositories" => "",
      "external_people" => ""
    },
    "inner_environment" => %{
      "row" => "strategy",
      "column" => "form",
      "content" => ""
    },
    "evolvability_cluster" => %{
      "row" => "strategy",
      "column" => "consolidate",
      "evolvability" => "",
      "diffusibility" => "",
      "adoptability" => ""
    },
    "potential" => %{
      "row" => "strategy",
      "column" => "learn",
      "content" => ""
    },
    "manifestations" => %{
      "row" => "tactics",
      "column" => "perceive",
      "content" => ""
    },
    "capabilities" => %{
      "row" => "tactics",
      "column" => "form",
      "content" => ""
    },
    "merit_cluster" => %{
      "row" => "tactics",
      "column" => "consolidate",
      "merit" => "",
      "value" => "",
      "reservation" => "",
      "rebuttal" => ""
    },
    "mission" => %{
      "row" => "tactics",
      "column" => "learn",
      "content" => ""
    }
  }

  @doc """
  The built-in Problem–Solution Canvas structure, for the picker's PSC card.
  """
  def psc_cells, do: @psc_cells

  @doc """
  The empty structure: a canvas with no rows and no columns yet, built in
  place with structure editing.
  """
  def blank_cells, do: %Workspace{}.cells

  @doc """
  The board a new canvas starts with (`Psc.Canvas.Canvases`): an empty table to
  build in place, or a bento or image board with one card, which is the least
  a free-form board needs to be valid.
  """
  def empty_canvas_board(:table), do: blank_cells()

  def empty_canvas_board(:bento) do
    %{"layout_mode" => "bento", "bento_columns" => 12}
    |> Structure.add_card("card1", %{"x" => 0, "y" => 0, "w" => 6, "h" => 2}, "Card 1")
  end

  def empty_canvas_board(:image) do
    %{
      "layout_mode" => "image",
      "backdrop" => %{"url" => image_backdrop_url(), "fit" => "contain"}
    }
    |> Structure.add_card(
      "card1",
      %{"x" => 8, "y" => 12, "w" => 26, "h" => 18},
      "Card 1",
      nil,
      "card"
    )
  end

  @doc """
  Returns the display title for a cell field.

  A template cell may carry a `"titles"` map keyed by field name; an entry
  whose value is empty means the section is intentionally untitled. Without an
  entry the field key is the title, except for the conventional `"content"`
  body field, which is untitled so it can use the whole cell height.
  """
  def field_title(cell_data, field) do
    case Map.fetch(cell_data["titles"] || %{}, field) do
      {:ok, title} -> title |> to_string() |> String.trim()
      :error -> if field == "content", do: "", else: field
    end
  end

  ## Unstructured Canvas Functions

  @doc """
  List saved canvas layouts.
  """
  def list_canvas_layouts do
    Layout
    |> order_by([l], desc: l.inserted_at)
    |> Repo.all()
  end

  @doc """
  Get a single canvas layout by id.
  """
  def get_canvas_layout(id) do
    Repo.get(Layout, id)
  end

  @doc """
  Create a canvas layout.
  """
  def create_canvas_layout(attrs \\ %{}) do
    %Layout{}
    |> Layout.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Update a canvas layout.
  """
  def update_canvas_layout(layout, attrs) do
    layout
    |> Layout.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Delete a canvas layout.
  """
  def delete_canvas_layout(layout) do
    Repo.delete(layout)
  end

  # ─── Template functions ───

  @doc """
  List all templates a user can access: their own, those shared with them, and
  the built-in templates every user may start from.
  """
  def list_templates(user) do
    from(l in Layout,
      where:
        l.built_in == true or l.author_id == ^user.id or
          fragment("? = ANY(?)", ^user.email, l.shared_with),
      order_by: [desc: l.built_in, desc: l.updated_at]
    )
    |> preload(:author)
    |> Repo.all()
  end

  @doc """
  Get a built-in template by its stable slug.
  """
  def get_template_by_slug(slug) when is_binary(slug) do
    Repo.get_by(Layout, slug: slug, built_in: true)
  end

  @doc """
  Get a template with author preloaded.
  """
  def get_template_with_author(id) do
    Layout
    |> preload(:author)
    |> Repo.get(id)
  end

  @doc """
  Create a template authored by the given user.
  """
  def create_template(user_id, attrs \\ %{}) do
    %Layout{author_id: user_id}
    |> Layout.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Update a template.
  """
  def update_template(template, attrs) do
    template
    |> Layout.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Delete a template.

  Built-in templates are refused: other users start from them, and the seed
  would recreate a missing one on the next boot anyway.
  """
  def delete_template(%Layout{built_in: true}), do: {:error, :built_in}
  def delete_template(template), do: Repo.delete(template)

  # ─── Built-in templates ───

  # Seeded on boot and on every `mix ecto.setup`. They belong to nobody and are
  # readable by everyone; the admin surface can publish or rename them, and the
  # seed only creates the ones that are missing, so an edit survives a restart.
  @builtin_templates [
    %{
      slug: "psc",
      name: "Problem–Solution Canvas",
      description:
        "The classic 12-cell framework: Perceive, Form, Consolidate and Learn " <>
          "across Rationale, Strategy and Tactics."
    },
    %{
      slug: "scratchpad",
      name: "Scratchpad",
      description: "One page and a single note, for free-form thinking."
    },
    %{
      slug: "bento",
      name: "Bento Board",
      description:
        "Free-form cards on a 12-column board: a big picture, supporting " <>
          "evidence, a decision and the open questions."
    },
    %{
      slug: "image",
      name: "Image Board",
      description:
        "Float notes and labels over a backdrop picture: pin the brief, the " <>
          "risks and the next step to the places they belong."
    },
    %{
      slug: "psc_bmc",
      name: "Problem–Solution & Business Model Canvas",
      description:
        "Two canvases side by side: the Problem–Solution Canvas and the Business " <>
          "Model Canvas, with an agent that knows both and connects them."
    }
  ]

  @doc """
  The built-in templates the instance ships with.
  """
  def builtin_templates, do: Enum.map(@builtin_templates, & &1.slug)

  @doc """
  Create any missing built-in template. Idempotent by slug.

  Existing rows are left untouched: an administrator may have renamed or
  unpublished one, and a reboot must not undo that. Returns
  `{created, already_present}`.
  """
  def seed_builtin_templates do
    Enum.reduce(@builtin_templates, {0, 0}, fn definition, {created, present} ->
      case Repo.get_by(Layout, slug: definition.slug) do
        nil ->
          attrs = %{
            name: definition.name,
            description: definition.description,
            layout_map: builtin_layout_map(definition.slug),
            agent_config: builtin_agent_config(definition.slug),
            public: true
          }

          %Layout{}
          |> Layout.changeset(attrs)
          # Both fields are system-set and stay out of `Layout.changeset/2`.
          |> Ecto.Changeset.change(built_in: true, slug: definition.slug)
          |> Repo.insert()
          |> case do
            {:ok, template} ->
              # Reference files are rows of their own, seeded with the template.
              with {:error, reason} <-
                     AgentFiles.replace(:template, template.id, builtin_files(definition.slug)) do
                Logger.warning(
                  "could not seed the files of #{definition.slug}: #{inspect(reason)}"
                )
              end

              {created + 1, present}

            {:error, changeset} ->
              Logger.warning(
                "could not seed the built-in template #{definition.slug}: #{inspect(changeset.errors)}"
              )

              {created, present}
          end

        _existing ->
          {created, present + 1}
      end
    end)
  end

  defp builtin_layout_map("psc"), do: psc_layout_map()
  defp builtin_layout_map("scratchpad"), do: scratchpad_layout_map()
  defp builtin_layout_map("bento"), do: bento_layout_map()
  defp builtin_layout_map("image"), do: image_layout_map()
  defp builtin_layout_map("psc_bmc"), do: Psc.Canvas.BuiltinPscBmc.layout_map()

  # Only the combined template ships an agent setup and reference files.
  defp builtin_agent_config("psc_bmc"), do: Psc.Canvas.BuiltinPscBmc.agent_config()
  defp builtin_agent_config(_slug), do: %{}

  defp builtin_files("psc_bmc"), do: Psc.Canvas.BuiltinPscBmc.files()
  defp builtin_files(_slug), do: []

  @doc """
  The Problem–Solution Canvas as a template definition.

  Derived from `psc_cells/0`, so the built-in template and the picker's
  structure cannot drift apart.
  """
  def psc_layout_map do
    cells =
      @psc_cells
      |> Map.drop(["rows", "columns", "layout"])
      |> Map.new(fn {key, data} ->
        fields =
          data
          |> Map.keys()
          |> Enum.reject(&(&1 in ["row", "column"]))
          |> Enum.sort()

        {key,
         %{
           "label" => humanize_key(key),
           "fields" => fields,
           "defaults" => Map.new(fields, fn field -> {field, ""} end)
         }}
      end)

    %{
      "rows" => @psc_cells["rows"],
      "columns" => @psc_cells["columns"],
      "layout" => @psc_cells["layout"],
      "cells" => cells,
      "notes_mode" => "multi"
    }
  end

  @doc """
  A one-page template that opens its canvas in single-note mode.
  """
  def scratchpad_layout_map do
    %{
      "rows" => [%{"id" => "r1", "label" => "Scratchpad"}],
      "columns" => [%{"id" => "c1", "label" => "Notes"}],
      "layout" => [["r1_c1"]],
      "cells" => %{
        "r1_c1" => %{
          "label" => "Scratchpad",
          "fields" => ["content"],
          "defaults" => %{"content" => ""}
        }
      },
      "notes_mode" => "single"
    }
  end

  @doc """
  The built-in bento template: four cards on a 12-column board.

  A bento template is stored in the same flat shape as a bento canvas - one
  entry per card, with a `"placement"` - so validation, instantiation and the
  editor share one representation.
  """
  def bento_layout_map do
    card = fn label, fields, x, y, w, h, accent ->
      %{
        "label" => label,
        "fields" => fields,
        "defaults" => Map.new(fields, &{&1, ""}),
        "placement" => %{"x" => x, "y" => y, "w" => w, "h" => h},
        "accent" => accent
      }
    end

    %{
      "layout_mode" => "bento",
      "bento_columns" => 12,
      "bento_rows" => 5,
      "big_picture" => card.("Big picture", ["content"], 0, 0, 8, 3, "sky"),
      "evidence" => card.("Evidence", ["content"], 8, 0, 4, 3, "emerald"),
      "decision" => card.("Decision", ["content"], 0, 3, 6, 2, "violet"),
      "open_questions" => card.("Open questions", ["content"], 6, 3, 6, 2, "amber"),
      "notes_mode" => "multi"
    }
  end

  @doc """
  The backdrop a new image board starts with.

  A light blueprint grid with three marked zones, so a template can be
  designed (and a canvas used) before the user brings their own picture. It is
  a static asset, which keeps the template row small and the URL readable in
  the stored `layout_map`.
  """
  def image_backdrop_url, do: "/images/image-board-blueprint.svg"

  @doc """
  The built-in image board: a backdrop picture with floating cards and a text
  label.

  An image template is flat like a bento one - one entry per cell, with a
  `placement` in percent of the backdrop - so validation, instantiation and
  both editors share one representation.
  """
  def image_layout_map do
    cell = fn label, fields, defaults, placement, kind, accent ->
      %{
        "label" => label,
        "fields" => fields,
        "defaults" => Map.new(fields, &{&1, Map.get(defaults, &1, "")}),
        "placement" => placement,
        "kind" => kind
      }
      |> Map.put("accent", accent)
    end

    %{
      "layout_mode" => "image",
      "backdrop" => %{
        "url" => image_backdrop_url(),
        "fit" => "contain",
        "alt" => "Blueprint grid with three marked zones"
      },
      "brief" =>
        cell.(
          "Brief",
          ["content"],
          %{"content" => ""},
          %{"x" => 4, "y" => 8, "w" => 28, "h" => 18},
          "card",
          "sky"
        ),
      "risk" =>
        cell.(
          "Risk",
          ["content"],
          %{"content" => ""},
          %{"x" => 68, "y" => 8, "w" => 28, "h" => 16},
          "card",
          "amber"
        ),
      "next_step" =>
        cell.(
          "Next step",
          ["content"],
          %{"content" => "Next step"},
          %{"x" => 34, "y" => 78, "w" => 32, "h" => 8},
          "text",
          nil
        ),
      "notes_mode" => "multi"
    }
  end

  defp humanize_key(key) do
    key
    |> String.split("_")
    |> Enum.map_join(" ", &String.capitalize/1)
  end

  @doc """
  Share a template with a user by email (idempotent).
  """
  def share_template_with(template, email) do
    shared_with = template.shared_with || []
    new_shared_with = Enum.uniq([email | shared_with])
    update_template(template, %{"shared_with" => new_shared_with})
  end

  @doc """
  Remove a user's access to a template.
  """
  def unshare_template(template, email) do
    shared_with = template.shared_with || []
    new_shared_with = List.delete(shared_with, email)
    update_template(template, %{"shared_with" => new_shared_with})
  end

  @doc """
  Check if a user can access a template (author or shared).
  """
  def can_access_template?(template, user_email) do
    author = template.author

    cond do
      template.built_in -> true
      author && author.email == user_email -> true
      user_email in (template.shared_with || []) -> true
      true -> false
    end
  end

  ## Catalog functions

  @catalog_limit 200

  @doc """
  List the public templates, ranked by how many times they have been used.

  `query` narrows the ranking with a case-insensitive match on the name and the
  description. The result is capped: the catalog is a ranking, not an index.
  """
  def list_public_templates(query \\ nil) do
    Layout
    |> where([l], l.public == true)
    |> maybe_search(query)
    |> order_by([l], desc: l.use_count, desc: l.updated_at)
    |> limit(^@catalog_limit)
    |> preload(:author)
    |> Repo.all()
  end

  defp maybe_search(queryable, nil), do: queryable

  defp maybe_search(queryable, query) when is_binary(query) do
    pattern = "%#{escape_like(query)}%"

    where(queryable, [l], ilike(l.name, ^pattern) or ilike(l.description, ^pattern))
  end

  # ILIKE treats % and _ as wildcards, so a user searching for one should find
  # the templates that contain it rather than every template.
  defp escape_like(value) do
    value
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end

  @doc """
  The most templates the catalog ranks.

  The catalog is a ranking, not an index, so a page never renders the whole
  table.
  """
  def catalog_limit, do: @catalog_limit

  @doc """
  Get a public template with its author, or nil.

  The fetch behind the catalog's modal and both of its actions: a template that
  is not public is not found here, so the catalog cannot be used to reach a
  private one.
  """
  def get_public_template(id) do
    Layout
    |> where([l], l.public == true)
    |> preload(:author)
    |> Repo.get(id)
  end

  @doc """
  Mark a template public, so it is listed in the catalog.
  """
  def publish_template(template), do: update_template(template, %{"public" => true})

  @doc """
  Mark a template private again.

  Canvases and forks already made are copies and keep working; the template
  just leaves the catalog.
  """
  def unpublish_template(template), do: update_template(template, %{"public" => false})

  @doc """
  Fork a template: a copy the caller owns, independent of its source (ADR-009).

  The copy carries the source's name, description and definition, and records
  the lineage. The source's fork count goes up by one in the same transaction,
  so a fork is never made without being counted.
  """
  # Template names are unique, so forking the same source twice needs two
  # names: the first fork is "Name (fork)", the ones after it number
  # themselves.
  @fork_attempts 5

  def fork_template(template, user_id) do
    Enum.reduce_while(1..@fork_attempts, {:error, :name_taken}, fn attempt, acc ->
      case fork_once(template, user_id, attempt) do
        {:ok, fork} ->
          {:halt, {:ok, fork}}

        {:error, %Ecto.Changeset{} = changeset} ->
          if name_taken?(changeset), do: {:cont, acc}, else: {:halt, {:error, changeset}}

        {:error, reason} ->
          {:halt, {:error, reason}}
      end
    end)
  end

  # Template names are unique, so forking the same source twice needs two
  # names: the first fork is "Name (fork)", the ones after it number
  # themselves. Each attempt is its own transaction, because a name that is
  # already taken aborts the transaction it was tried in — retrying inside one
  # transaction would only meet "transaction is aborted" for the rest of it.
  defp fork_once(template, user_id, attempt) do
    Repo.transaction(fn ->
      with {:ok, fork} <- create_template(user_id, fork_attrs(template, attempt)),
           {:ok, fork} <- record_lineage(fork, template.id),
           {:ok, _template} <- bump_count(template, :fork_count) do
        AgentFiles.copy_to_template(template.id, fork.id)
        fork
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  defp fork_attrs(template, attempt) do
    %{
      "name" => fork_name(template.name, attempt),
      "description" => template.description || "",
      "layout_map" => template.layout_map || %{},
      "agent_config" => template.agent_config || %{}
    }
  end

  defp fork_name(name, 1), do: "#{name} (fork)"
  defp fork_name(name, attempt), do: "#{name} (fork #{attempt})"

  defp record_lineage(fork, source_id) do
    fork
    |> Ecto.Changeset.change(forked_from_id: source_id)
    |> Repo.update()
  end

  defp name_taken?(%Ecto.Changeset{} = changeset) do
    case Keyword.fetch(changeset.errors, :name) do
      {:ok, {_message, constraints}} when is_list(constraints) ->
        Keyword.get(constraints, :constraint) == :unique

      _ ->
        false
    end
  end

  # A counter moves with a single `inc`, never a read-modify-write: two
  # simultaneous uses would otherwise lose one.
  defp bump_count(template, counter) do
    query = from(l in Layout, where: l.id == ^template.id)
    {count, _} = Repo.update_all(query, inc: [{counter, 1}])

    if count == 1, do: {:ok, template}, else: {:error, :not_found}
  end

  @doc """
  Instantiate a canvas from a template.

  Transforms the template's layout_map (cells nested under "cells" with
  label/fields/defaults metadata) into the canvas cells shape
  (flat cell keys with row/column metadata and field values), per the
  editor spec.

  The template's notes are copied too: a note is part of the template's
  definition, so a canvas made from it starts with the same notes. The copy
  is independent — editing a note in the canvas never touches the template
  (ADR-009).

  `overrides` lets the caller supply a user-chosen name/description; anything
  not given falls back to the template's own values.

  The canvas, its notes and the template's `use_count` are written in one
  transaction: a canvas is never created without its use being counted, and a
  count is never bumped without a canvas. Every instantiation counts, from the
  library as well as the catalog.
  """
  def instantiate_template(template, user_id, overrides \\ %{}) do
    lm = template.layout_map || %{}

    # Every canvas of the template becomes a canvas of the workspace, in order and
    # with its name (`Psc.Canvas.Canvases`).
    cells = Psc.Canvas.Canvases.map_boards(lm, &instantiate_board/1)

    attrs =
      %{
        "name" => template.name,
        "description" => template.description || "",
        "cells" => cells,
        # The note mode is a property of the template, not of the canvas.
        "notes_mode" => NotesMode.normalize(lm["notes_mode"]),
        # The agent's setup is a copy, like the cells and the notes.
        "agent_config" => AgentConfig.normalize(template.agent_config)
      }
      |> Map.merge(Map.reject(overrides || %{}, fn {_k, v} -> is_nil(v) or v == "" end))

    Repo.transaction(fn ->
      with {:ok, canvas} <-
             create_workspace(user_id, attrs, %{
               rationale: "Created from \"#{template.name}\"."
             }),
           {:ok, canvas} <- record_agent_source(canvas, template),
           {:ok, _template} <- bump_count(template, :use_count) do
        Psc.Notes.seed_notes(canvas, lm["notes"] || [])
        AgentFiles.copy_to_canvas(template.id, canvas.id)
        canvas
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  # One board of a template as a canvas board: the cells with their defaults,
  # and the fulcrums, which are a copy too.
  defp instantiate_board(lm) do
    cells =
      case Structure.mode(lm) do
        :bento ->
          instantiate_bento_cells(lm)

        :image ->
          instantiate_image_cells(lm)

        :table ->
          rows = lm["rows"] || []
          columns = lm["columns"] || []
          layout = lm["layout"] || []
          template_cells = lm["cells"] || %{}

          %{"rows" => rows, "columns" => columns, "layout" => layout}
          |> put_instantiated_cells(template_cells, layout, rows, columns)
      end

    Map.merge(cells, Psc.Canvas.Fulcrums.template_attrs(lm))
  end

  defp record_agent_source(canvas, template) do
    canvas
    |> Ecto.Changeset.change(
      source_template_id: template.id,
      agent_config_source_hash: AgentConfig.hash(template.agent_config)
    )
    |> Repo.update()
  end

  defp put_instantiated_cells(cells, template_cells, layout, rows, columns) do
    layout
    |> Enum.with_index()
    |> Enum.reduce(cells, fn {row_keys, ri}, acc ->
      row_keys
      |> Enum.with_index()
      |> Enum.reduce(acc, fn
        {nil, _ci}, a ->
          a

        {key, ci}, a ->
          meta = template_cells[key] || %{}
          row_id = Enum.at(rows, ri, %{"id" => "r#{ri}"})["id"]
          column_id = Enum.at(columns, ci, %{"id" => "c#{ci}"})["id"]
          fields = template_fields(meta)

          data =
            fields
            |> Map.new(fn field -> {field, Map.get(meta["defaults"] || %{}, field, "")} end)
            |> Map.merge(%{
              "row" => row_id,
              "column" => column_id,
              "label" => meta["label"] || key,
              "field_order" => fields
            })
            |> maybe_put_titles(meta["titles"])
            |> maybe_put_hint(meta)

          Map.put(a, key, data)
      end)
    end)
  end

  # A cell's hint (its tooltip) is copied like its label.
  defp maybe_put_hint(data, meta) do
    case Structure.hint(meta) do
      nil -> data
      hint -> Structure.put_hint(data, hint)
    end
  end

  defp maybe_put_titles(data, titles) when titles in [nil, %{}], do: data
  defp maybe_put_titles(data, titles), do: Map.put(data, "titles", titles)

  # A template's field list becomes the canvas cell's value keys and its
  # render order. Reserved names are definition metadata, never values; a
  # template saved before they were rejected must not turn one into a field.
  defp template_fields(meta) do
    case Enum.reject(meta["fields"] || ["content"], &(&1 in Structure.reserved_cell_keys())) do
      [] -> ["content"]
      fields -> fields
    end
  end

  # A bento template already has the canvas shape: flat cards with a
  # placement. Only the fields change from a definition to a value.
  defp instantiate_bento_cells(lm) do
    cards =
      lm
      |> Structure.cells()
      |> Map.new(fn {key, meta} ->
        fields = template_fields(meta)

        data =
          fields
          |> Map.new(fn field -> {field, Map.get(meta["defaults"] || %{}, field, "")} end)
          |> Map.merge(%{
            "label" => meta["label"] || key,
            "placement" => meta["placement"],
            "field_order" => fields
          })
          |> maybe_put_titles(meta["titles"])
          |> maybe_put_hint(meta)
          |> maybe_put_accent(meta["accent"])

        {key, data}
      end)

    cards
    |> Map.put("layout_mode", "bento")
    |> Map.put("bento_columns", Structure.columns(lm))
    |> Map.put("bento_rows", Structure.rows(lm))
  end

  defp maybe_put_accent(data, accent) when accent in [nil, ""], do: data
  defp maybe_put_accent(data, accent), do: Map.put(data, "accent", accent)

  # An image template is flat like a bento one. The canvas copies the
  # backdrop and every cell's percentage placement, kind and accent, and turns
  # each field's default into the cell's starting value.
  defp instantiate_image_cells(lm) do
    cells =
      lm
      |> Structure.cells()
      |> Enum.filter(fn {_key, meta} -> is_map(meta) end)
      |> Map.new(fn {key, meta} ->
        fields = template_fields(meta)

        data =
          fields
          |> Map.new(fn field -> {field, Map.get(meta["defaults"] || %{}, field, "")} end)
          |> Map.merge(%{
            "label" => meta["label"] || key,
            "placement" => meta["placement"],
            "kind" => Structure.kind(meta),
            "field_order" => fields
          })
          |> maybe_put_titles(meta["titles"])
          |> maybe_put_hint(meta)
          |> maybe_put_accent(meta["accent"])

        {key, data}
      end)

    cells
    |> Map.put("layout_mode", "image")
    |> maybe_put_backdrop(Structure.backdrop_map(lm))
  end

  defp maybe_put_backdrop(cells, backdrop) when backdrop == %{}, do: cells
  defp maybe_put_backdrop(cells, backdrop), do: Map.put(cells, "backdrop", backdrop)

  @doc """
  List all workspaces authored by a user.
  """
  def list_user_workspaces(user_id) do
    from(c in Workspace, where: c.author_id == ^user_id, order_by: [desc: c.updated_at])
    |> preload(:author)
    |> Repo.all()
  end

  @doc """
  List all workspaces shared with a user by email.
  """
  def list_shared_workspaces(user_email) do
    from(c in Workspace,
      where: fragment("? = ANY(?)", ^user_email, c.shared_with),
      order_by: [desc: c.updated_at]
    )
    |> preload(:author)
    |> Repo.all()
  end

  @doc """
  Get a single workspace by id.
  """
  def get_workspace(id) do
    Repo.get(Workspace, id)
  end

  @doc """
  Get an workspace with author preloaded.
  """
  def get_workspace_with_author(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} ->
        Workspace
        |> preload(:author)
        |> Repo.get(uuid)

      :error ->
        nil
    end
  end

  @doc """
  Create a new workspace.

  The `cells` come from the caller: the picker's blank card passes
  `blank_cells/0`, its PSC card passes `psc_cells/0`, and instantiating a
  template builds them from the template. With no `cells` in the attrs the
  schema's empty-structure default applies.
  """
  def create_workspace(user_id, attrs \\ %{}, root \\ %{}) do
    # Ensure params use string keys (avoid mixing atom and string keys)
    all_attrs =
      attrs
      |> Map.put("author_id", user_id)

    # Every canvas starts at a named root version, so the first edit already
    # has a version to branch from (ADR-043). `root` overrides its name and
    # reason (instantiation and forks say where the canvas came from).
    root =
      Map.merge(%{name: "Initial version", rationale: "The canvas as it was created."}, root)

    Repo.transaction(fn ->
      with {:ok, canvas} <- %Workspace{} |> Workspace.changeset(all_attrs) |> Repo.insert(),
           {:ok, pivot} <-
             %WorkspacePivot{
               workspace_id: canvas.id,
               author_id: user_id,
               cells: canvas.cells
             }
             |> WorkspacePivot.changeset(root)
             |> Repo.insert(),
           {:ok, canvas} <-
             canvas |> Ecto.Changeset.change(head_pivot_id: pivot.id) |> Repo.update() do
        canvas
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  @doc """
  Update an workspace.
  """
  def update_workspace(canvas, attrs) do
    canvas
    |> Workspace.changeset(attrs)
    |> Repo.update(stale_error_field: :base)
  end

  ## Canvas agent setup

  @doc """
  Saves a canvas's agent config and its reference files together.

  The config is normalized by the schema; the files are replaced as a set. A
  broadcast lets other open tabs refresh their copy without a reload.
  """
  def update_agent_config(%Workspace{} = canvas, config, drafts) do
    changeset =
      canvas
      |> Workspace.changeset(%{"agent_config" => config})

    Repo.transaction(fn ->
      with {:ok, canvas} <- Repo.update(changeset, stale_error_field: :base),
           {:ok, :ok} <- AgentFiles.replace(:canvas, canvas.id, drafts) do
        broadcast_agent_config(canvas.id)
        canvas
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  @doc """
  Replaces a canvas's agent config and files with the current template's.

  Only available while the source template exists. The canvas keeps its own
  copy either way; this is an explicit one-way refresh, not a link.
  """
  def reset_agent_config(%Workspace{} = canvas) do
    with template_id when is_binary(template_id) <- canvas.source_template_id,
         %Layout{} = template <- get_canvas_layout(template_id) do
      config = AgentConfig.normalize(template.agent_config)
      drafts = AgentFiles.drafts(:template, template.id)

      Repo.transaction(fn ->
        with {:ok, canvas} <-
               canvas
               |> Ecto.Changeset.change(
                 agent_config: config,
                 agent_config_source_hash: AgentConfig.hash(config)
               )
               |> Repo.update(),
             {:ok, :ok} <- AgentFiles.replace(:canvas, canvas.id, drafts) do
          broadcast_agent_config(canvas.id)
          canvas
        else
          {:error, reason} -> Repo.rollback(reason)
        end
      end)
    else
      _other -> {:error, :no_template}
    end
  end

  @doc "The template this canvas was made from, if it still exists."
  def agent_source_template(%Workspace{source_template_id: nil}), do: nil

  def agent_source_template(%Workspace{source_template_id: id}),
    do: get_canvas_layout(id)

  @doc "Whether the template's agent setup has moved on since this canvas copied it."
  def agent_config_drift?(%Workspace{} = canvas, template \\ nil) do
    template = template || agent_source_template(canvas)

    case template do
      %Layout{} = template ->
        canvas.agent_config_source_hash != AgentConfig.hash(template.agent_config)

      _other ->
        false
    end
  end

  @doc """
  Creates or updates a template and replaces its agent files in one transaction.

  The designer saves everything with one button, so a half-saved template would
  leave the prompt and the files disagreeing.
  """
  def save_template_with_agent(nil, user_id, attrs, drafts) do
    Repo.transaction(fn ->
      with {:ok, template} <- create_template(user_id, attrs),
           {:ok, :ok} <- AgentFiles.replace(:template, template.id, drafts) do
        template
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  def save_template_with_agent(%Layout{} = template, _user_id, attrs, drafts) do
    Repo.transaction(fn ->
      with {:ok, template} <- update_template(template, attrs),
           {:ok, :ok} <- AgentFiles.replace(:template, template.id, drafts) do
        template
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  defp broadcast_agent_config(canvas_id) do
    Phoenix.PubSub.broadcast(
      Psc.PubSub,
      pubsub_topic_workspace(canvas_id),
      {:agent_config_updated, canvas_id}
    )
  end

  @doc """
  Delete an workspace.
  """
  def delete_workspace(canvas) do
    Repo.delete(canvas)
  end

  @doc """
  Share an workspace with a user by email.
  """
  def share_workspace_with(canvas, email) do
    new_shared_with =
      (canvas.shared_with || [])
      |> Enum.uniq()
      |> then(&(&1 ++ [email]))
      |> Enum.uniq()

    canvas
    |> Workspace.changeset(%{shared_with: new_shared_with})
    |> Repo.update()
  end

  @doc """
  Remove a user's access to an workspace.
  """
  def unshare_workspace(canvas, email) do
    new_shared_with =
      canvas.shared_with
      |> Enum.reject(&(&1 == email))

    canvas
    |> Workspace.changeset(%{shared_with: new_shared_with})
    |> Repo.update()
  end

  @doc """
  Check if a user can access an workspace (author or shared with them).
  """
  def can_access_workspace?(canvas, user_email) do
    canvas = Repo.preload(canvas, :author)
    canvas.author.email == user_email || Enum.any?(canvas.shared_with, &(&1 == user_email))
  end

  # Get the next seq number for the given workspace.
  #
  # Floored at snapshot_seq: events at or below the snapshot are pruned
  # (see save_workspace_content_to_db/2), so max(seq) alone restarts at 1
  # after pruning and would place new events below the snapshot point,
  # where get_workspace_content/1 never replays them.
  defp next_workspace_sequence(canvas_id) do
    max_event_seq =
      Repo.one(
        from(e in Psc.Canvas.WorkspaceEvent,
          where: e.workspace_id == ^canvas_id,
          select: max(e.seq)
        )
      ) || 0

    snapshot_seq =
      Repo.one(from(c in Workspace, where: c.id == ^canvas_id, select: c.snapshot_seq)) || 0

    max(max_event_seq, snapshot_seq) + 1
  end

  def pubsub_topic_workspace(canvas_id), do: "workspace:#{canvas_id}"

  def get_workspace_content(canvas_id) do
    canvas = Repo.get!(Workspace, canvas_id)
    cells = canvas.cells || %{}
    snapshot_seq = canvas.snapshot_seq || 0

    events =
      from(e in Psc.Canvas.WorkspaceEvent,
        where: e.workspace_id == ^canvas_id and e.seq > ^snapshot_seq,
        order_by: [asc: e.seq]
      )
      |> Repo.all()

    Enum.reduce(events, cells, &Psc.Canvas.WorkspaceCRDT.apply_operation/2)
  end

  def apply_workspace_operation(canvas_id, user_id, operation) do
    seq = next_workspace_sequence(canvas_id)

    event_attrs = %{
      operation: operation,
      seq: seq,
      workspace_id: canvas_id,
      user_id: user_id
    }

    case Repo.insert(
           Psc.Canvas.WorkspaceEvent.changeset(%Psc.Canvas.WorkspaceEvent{}, event_attrs)
         ) do
      {:ok, _event} ->
        Phoenix.PubSub.broadcast(
          Psc.PubSub,
          pubsub_topic_workspace(canvas_id),
          {:operation, user_id, operation, seq}
        )

        {:ok, seq}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  @doc """
  Apply operation and broadcast with a per-client id.
  """
  def apply_workspace_operation(canvas_id, user_id, client_id, operation) do
    seq = next_workspace_sequence(canvas_id)

    event_attrs = %{
      operation: operation,
      seq: seq,
      workspace_id: canvas_id,
      user_id: user_id
    }

    case Repo.insert(
           Psc.Canvas.WorkspaceEvent.changeset(%Psc.Canvas.WorkspaceEvent{}, event_attrs)
         ) do
      {:ok, _event} ->
        Phoenix.PubSub.broadcast(
          Psc.PubSub,
          pubsub_topic_workspace(canvas_id),
          {:operation, user_id, client_id, operation, seq}
        )

        {:ok, seq}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def save_workspace_content_to_db(canvas_id, cells) do
    case get_workspace(canvas_id) do
      nil ->
        {:error, :not_found}

      canvas ->
        # Floored at the stored snapshot_seq for the same reason as
        # next_workspace_sequence/1: events at or below it are already pruned,
        # so a save with no pending events sees max(seq) = nil and would otherwise
        # write 0 back over the marker.
        max_seq =
          max(
            Repo.one(
              from(e in Psc.Canvas.WorkspaceEvent,
                where: e.workspace_id == ^canvas_id,
                select: max(e.seq)
              )
            ) || 0,
            canvas.snapshot_seq || 0
          )

        # The per-cell edit times and the edit statistics are folded from the
        # same events this save is about to prune. They live outside `cells` so
        # the CRDT state and the templates keep their shape; the Analysis tab
        # reads them.
        events = pending_events(canvas)

        changeset =
          canvas
          |> Workspace.changeset(%{cells: cells, snapshot_seq: max_seq})
          |> Ecto.Changeset.put_change(:touch_map, merged_touch_map(canvas, events))
          |> Ecto.Changeset.put_change(
            :edit_stats,
            EditStats.fold(canvas.edit_stats, canvas.cells, events)
          )

        # The snapshot, the touch map and the prune commit together: a failed
        # update must never drop events the saved snapshot does not represent.
        Repo.transaction(fn ->
          case Repo.update(changeset, stale_error_field: :base) do
            {:ok, canvas} ->
              Repo.delete_all(
                from(e in Psc.Canvas.WorkspaceEvent,
                  where: e.workspace_id == ^canvas_id and e.seq <= ^max_seq
                )
              )

              canvas

            {:error, changeset} ->
              Repo.rollback(changeset)
          end
        end)
    end
  end

  @doc """
  The canvas's edit statistics, including edits that are not saved yet.

  The stored map covers everything up to `snapshot_seq`; the pending tail is
  folded on the fly, the same way the next save will fold it.
  """
  def workspace_edit_stats(%Workspace{} = canvas) do
    EditStats.fold(canvas.edit_stats, canvas.cells, pending_events(canvas))
  end

  # The events after the snapshot, in order, as `{operation, user_id, inserted_at}`.
  defp pending_events(canvas) do
    from(e in Psc.Canvas.WorkspaceEvent,
      where: e.workspace_id == ^canvas.id and e.seq > ^(canvas.snapshot_seq || 0),
      order_by: [asc: e.seq],
      select: {e.operation, e.user_id, e.inserted_at}
    )
    |> Repo.all()
  end

  defp merged_touch_map(canvas, events) do
    touches =
      Enum.reduce(events, %{}, fn {operation, _user_id, at}, acc ->
        case operation do
          %{"type" => "update_cell", "cell_key" => key} when is_binary(key) ->
            stamp = iso8601(at)

            key =
              Psc.Canvas.Canvases.scoped_key(Psc.Canvas.Canvases.operation_canvas(operation), key)

            Map.update(acc, key, stamp, &max(stamp, &1))

          _other ->
            acc
        end
      end)

    Map.merge(canvas.touch_map || %{}, touches)
  end

  defp iso8601(%DateTime{} = at), do: DateTime.to_iso8601(at)

  defp iso8601(%NaiveDateTime{} = at) do
    at
    |> DateTime.from_naive!("Etc/UTC")
    |> DateTime.to_iso8601()
  end

  @doc """
  Delete canvas events already folded into the saved `cells`.

  The counterpart to `Documents.sweep_folded_events/0` for canvases: pruning
  only happens on save, so canvases abandoned before their first save keep
  their event tail forever. Returns the number of deleted rows.
  """
  def sweep_folded_events do
    {deleted, _} =
      Repo.delete_all(
        from(e in Psc.Canvas.WorkspaceEvent,
          join: c in Workspace,
          on: c.id == e.workspace_id,
          where: e.seq <= c.snapshot_seq
        )
      )

    deleted
  end

  ## Pivots (versions)
  #
  # The canvas is the working copy; its versions form a tree (ADR-043). The
  # canvas points at the version it holds (`head_pivot_id`). Editing a named
  # version starts a draft under it, which collects the edits until someone
  # names it. Loading a version swaps the working copy and moves the pointer,
  # like a git checkout: it never creates a version.

  @doc "The versions of a canvas, oldest first, with their authors."
  def list_pivots(canvas_id) do
    from(p in WorkspacePivot,
      where: p.workspace_id == ^canvas_id,
      order_by: [asc: p.inserted_at],
      preload: :author
    )
    |> Repo.all()
  end

  @doc "The id of the version the canvas currently holds."
  def head_pivot_id(canvas_id) do
    Repo.one(from(c in Workspace, where: c.id == ^canvas_id, select: c.head_pivot_id))
  end

  @doc "The version the canvas currently holds, or nil."
  def head_pivot(canvas_id) do
    Repo.one(
      from(p in WorkspacePivot,
        join: c in Workspace,
        on: c.head_pivot_id == p.id,
        where: c.id == ^canvas_id
      )
    )
  end

  @doc "A changeset for the form that names a version."
  def change_pivot(pivot \\ %WorkspacePivot{}, attrs \\ %{}) do
    WorkspacePivot.changeset(pivot, attrs)
  end

  @doc """
  Edits that change a version. Renaming the canvas is not versioned, and a
  `replace_cells` is a load, not an edit.
  """
  def versioned_operation?(%{"type" => type})
      when type in [
             "update_name",
             "update_description",
             "replace_cells",
             "set_active_fulcrums",
             "set_fulcrum_mode"
           ],
      do: false

  def versioned_operation?(_operation), do: true

  @doc """
  Called on an edit. When the canvas holds a named version, starts a draft
  under it and returns `{:ok, {:created, draft}}`; when it already holds a
  draft, `{:ok, :exists}`. The canvas row is locked, so two editors typing at
  once start one draft.
  """
  def start_draft(canvas_id, user_id) do
    Repo.transaction(fn ->
      canvas = lock_canvas!(canvas_id)
      head = canvas.head_pivot_id && Repo.get(WorkspacePivot, canvas.head_pivot_id)

      if head && WorkspacePivot.draft?(head) do
        :exists
      else
        draft =
          Repo.insert!(%WorkspacePivot{
            workspace_id: canvas_id,
            author_id: user_id,
            parent_id: head && head.id,
            kind: "draft",
            cells: get_workspace_content(canvas_id)
          })

        canvas |> Ecto.Changeset.change(head_pivot_id: draft.id) |> Repo.update!()
        {:created, draft}
      end
    end)
    |> tap(fn
      {:ok, {:created, _draft}} -> broadcast_pivots(canvas_id)
      _other -> :ok
    end)
  end

  @doc """
  Names a draft. The draft the canvas holds takes the current content as its
  snapshot; an earlier draft keeps the one it was left with.
  """
  def name_pivot(canvas_id, pivot_id, attrs) when is_binary(pivot_id) do
    case Repo.get_by(WorkspacePivot, id: pivot_id, workspace_id: canvas_id) do
      nil -> {:error, :not_found}
      pivot -> name_pivot(canvas_id, pivot, attrs)
    end
  end

  def name_pivot(
        canvas_id,
        %WorkspacePivot{workspace_id: canvas_id, kind: "draft"} = pivot,
        attrs
      ) do
    cells =
      if head_pivot_id(canvas_id) == pivot.id,
        do: get_workspace_content(canvas_id),
        else: pivot.cells

    pivot
    |> WorkspacePivot.changeset(attrs)
    |> Ecto.Changeset.put_change(:kind, "pivot")
    |> Ecto.Changeset.put_change(:cells, cells)
    |> Repo.update()
    |> tap(fn
      {:ok, _pivot} -> broadcast_pivots(canvas_id)
      _error -> :ok
    end)
  end

  def name_pivot(_canvas_id, _pivot, _attrs), do: {:error, :not_a_draft}

  @doc """
  Loads a version into the canvas. Freezes the draft being left (so nothing is
  lost), moves the pointer, and returns the `replace_cells` operation for the
  caller to apply, so every open editor converges through the event path.
  """
  def load_pivot(canvas_id, %WorkspacePivot{workspace_id: canvas_id} = pivot) do
    Repo.transaction(fn ->
      canvas = lock_canvas!(canvas_id)

      if canvas.head_pivot_id != pivot.id do
        freeze_head_draft(canvas)
        canvas |> Ecto.Changeset.change(head_pivot_id: pivot.id) |> Repo.update!()
      end

      %{"type" => "replace_cells", "cells" => pivot.cells}
    end)
    |> tap(fn _result -> broadcast_pivots(canvas_id) end)
  end

  def load_pivot(_canvas_id, _pivot), do: {:error, :not_found}

  @doc """
  Creates a new canvas, owned by `user_id`, from a version.

  Without history (the default) the fork starts with one root version that
  names where it came from. With `keep_history: true` it gets a copy of the
  version's lineage, root to version, and holds the copied version.
  """
  def fork_pivot(canvas, pivot, user_id, opts \\ [])

  def fork_pivot(
        %Workspace{id: canvas_id} = canvas,
        %WorkspacePivot{workspace_id: canvas_id} = pivot,
        user_id,
        opts
      ) do
    head_id = head_pivot_id(canvas_id)
    source = version_cells(canvas_id, pivot, head_id)
    name = Map.get(source, "$name") || canvas.name

    attrs = %{
      "name" => "#{name} (fork)",
      "description" => Map.get(source, "$description") || canvas.description,
      "cells" => Map.drop(source, ["$name", "$description"]),
      "notes_mode" => canvas.notes_mode,
      "agent_config" => canvas.agent_config
    }

    if Keyword.get(opts, :keep_history, false) do
      fork_with_history(canvas_id, pivot, head_id, user_id, attrs)
    else
      version = pivot.name || "Unnamed changes"

      create_workspace(user_id, attrs, %{
        name: version,
        rationale: "Forked from \"#{name}\" at \"#{version}\"."
      })
    end
  end

  def fork_pivot(_canvas, _pivot, _user_id, _opts), do: {:error, :not_found}

  # The fork's root takes the original root's name, reason and snapshot; the
  # rest of the lineage is copied under it, authors and kinds included.
  defp fork_with_history(canvas_id, pivot, head_id, user_id, attrs) do
    [first | rest] = lineage(pivot)

    Repo.transaction(fn ->
      {:ok, fork} =
        create_workspace(user_id, attrs, %{
          name: first.name || "Initial version",
          rationale: first.rationale || "The canvas as it was created."
        })

      root =
        WorkspacePivot
        |> Repo.get!(fork.head_pivot_id)
        |> Ecto.Changeset.change(
          author_id: first.author_id,
          cells: version_cells(canvas_id, first, head_id)
        )
        |> Repo.update!()

      copied =
        Enum.reduce(rest, root, fn version, parent ->
          Repo.insert!(%WorkspacePivot{
            workspace_id: fork.id,
            parent_id: parent.id,
            author_id: version.author_id,
            name: version.name,
            rationale: version.rationale,
            kind: version.kind,
            cells: version_cells(canvas_id, version, head_id)
          })
        end)

      fork |> Ecto.Changeset.change(head_pivot_id: copied.id) |> Repo.update!()
    end)
  end

  @doc """
  Creates a canvas, owned by `user_id`, from an imported export
  (`Psc.Export.Import`).

  Without `versions` it starts at one "Imported" root version. With them
  (oldest first, parents before children, as maps with `:id`, `:parent_id`,
  `:name`, `:rationale`, `:kind`, `:cells` and `:inserted_at`) the history is
  rebuilt under new ids: the first version becomes the root, a version whose
  parent is unknown hangs off the root, every version is authored by the
  importer, and the canvas holds the version that was `head_id`.
  """
  def import_workspace(user_id, attrs, versions \\ [], head_id \\ nil)

  def import_workspace(user_id, attrs, [], _head_id) do
    create_workspace(user_id, attrs, %{
      name: "Imported",
      rationale: "Imported from a Markdown export."
    })
  end

  def import_workspace(user_id, attrs, [first | rest], head_id) do
    Repo.transaction(fn ->
      with {:ok, canvas} <-
             create_workspace(user_id, attrs, %{
               name: first.name || "Initial version",
               rationale: first.rationale || "The canvas as it was created."
             }) do
        root =
          WorkspacePivot
          |> Repo.get!(canvas.head_pivot_id)
          |> Ecto.Changeset.change(
            Enum.reject(
              [kind: first.kind, cells: first.cells, inserted_at: first.inserted_at],
              fn {_key, value} -> is_nil(value) end
            )
          )
          |> Repo.update!()

        ids =
          Enum.reduce(rest, %{first.id => root.id}, fn version, ids ->
            pivot =
              Repo.insert!(%WorkspacePivot{
                workspace_id: canvas.id,
                parent_id: Map.get(ids, version.parent_id, root.id),
                author_id: user_id,
                name: version.name,
                rationale: version.rationale,
                kind: version.kind,
                cells: version.cells,
                inserted_at: version.inserted_at
              })

            Map.put(ids, version.id, pivot.id)
          end)

        canvas
        |> Ecto.Changeset.change(head_pivot_id: Map.get(ids, head_id, root.id))
        |> Repo.update!()
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  # A version and its ancestors, root first.
  defp lineage(%WorkspacePivot{parent_id: nil} = pivot), do: [pivot]

  defp lineage(pivot) do
    case Repo.get(WorkspacePivot, pivot.parent_id) do
      nil -> [pivot]
      parent -> lineage(parent) ++ [pivot]
    end
  end

  # The version the canvas holds is the live content; any other is its snapshot.
  defp version_cells(canvas_id, %WorkspacePivot{id: id}, id),
    do: get_workspace_content(canvas_id)

  defp version_cells(_canvas_id, pivot, _head_id), do: pivot.cells

  @doc """
  Forks in place: starts a draft directly under a version, in this canvas,
  and loads it. The draft being left keeps its content. Returns the draft and
  the `replace_cells` operation for the caller to apply, as `load_pivot/2`.
  """
  def fork_in_place(canvas_id, %WorkspacePivot{workspace_id: canvas_id} = pivot, user_id) do
    Repo.transaction(fn ->
      canvas = lock_canvas!(canvas_id)
      cells = version_cells(canvas_id, pivot, canvas.head_pivot_id)
      freeze_head_draft(canvas)

      draft =
        Repo.insert!(%WorkspacePivot{
          workspace_id: canvas_id,
          author_id: user_id,
          parent_id: pivot.id,
          kind: "draft",
          cells: cells
        })

      canvas |> Ecto.Changeset.change(head_pivot_id: draft.id) |> Repo.update!()
      {draft, %{"type" => "replace_cells", "cells" => cells}}
    end)
    |> tap(fn _result -> broadcast_pivots(canvas_id) end)
  end

  def fork_in_place(_canvas_id, _pivot, _user_id), do: {:error, :not_found}

  defp lock_canvas!(canvas_id) do
    from(c in Workspace, where: c.id == ^canvas_id, lock: "FOR UPDATE") |> Repo.one!()
  end

  # The draft being left keeps the content it had, so it can be loaded again.
  defp freeze_head_draft(%Workspace{head_pivot_id: nil}), do: :ok

  defp freeze_head_draft(canvas) do
    case Repo.get(WorkspacePivot, canvas.head_pivot_id) do
      %WorkspacePivot{kind: "draft"} = draft ->
        draft
        |> Ecto.Changeset.change(cells: get_workspace_content(canvas.id))
        |> Repo.update!()

      _named ->
        :ok
    end
  end

  # Other open editors refresh their History tab and their idea of the head.
  defp broadcast_pivots(canvas_id) do
    Phoenix.PubSub.broadcast(Psc.PubSub, pubsub_topic_workspace(canvas_id), {:pivots_changed})
  end
end
