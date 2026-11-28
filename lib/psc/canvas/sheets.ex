defmodule Psc.Canvas.Sheets do
  @moduledoc """
  Several boards in one canvas (or one template).

  A canvas's `cells` map is its first board, exactly as before, so a canvas
  with one sheet is unchanged and everything that reads `cells` keeps reading
  the first board. Further sheets live under the reserved `"$sheets"` key:

      %{
        "order" => ["main", "s1a2b"],
        "names" => %{"main" => "Sheet 1", "s1a2b" => "Research"},
        "data" => %{"s1a2b" => %{...a board: rows/columns/layout or placements...}}
      }

  `"main"` is the id of the first board (the top level of the map). Every
  other sheet's board has the same shape as a top-level one, in any layout
  mode, so `Psc.Canvas.Structure` works on it unchanged.

  Notes, the agent, sharing and versions stay with the canvas: a version
  stores the whole map, sheets included. Some keys belong to the canvas or the
  template rather than to a board (the canvas title, a template's notes); a
  board's *view* carries them in from the top level so the editors can read
  and write them where they always have, and `put_view/4` sends them back.
  """

  @key "$sheets"
  @main "main"
  @max_sheets 12
  @max_name 60

  @doc "The reserved key holding the extra sheets."
  def key, do: @key

  @doc "The id of the first sheet, stored at the top level of the map."
  def main_id, do: @main

  @doc "How many sheets a canvas or template can hold."
  def max_sheets, do: @max_sheets

  @doc "The sheets in order, as `%{\"id\" => id, \"name\" => name}`."
  def list(doc) when is_map(doc) do
    meta = meta(doc)
    Enum.map(meta["order"], &%{"id" => &1, "name" => meta_name(meta, &1)})
  end

  @doc "The sheet ids in order."
  def ids(doc), do: meta(doc)["order"]

  @doc "Whether the map has a sheet with that id."
  def exists?(doc, id), do: id in ids(doc)

  @doc "Whether the map holds more than one sheet."
  def multiple?(doc), do: length(ids(doc)) > 1

  @doc "A sheet's name."
  def name(doc, id) when is_map(doc) and is_binary(id), do: meta_name(meta(doc), id)

  @doc """
  The board of one sheet, with the shared keys of the top level carried in.
  An unknown id falls back to the first sheet.
  """
  def view(doc, id, shared \\ [])

  def view(doc, @main, _shared), do: Map.delete(doc, @key)

  def view(doc, id, shared) do
    case get_in(meta(doc), ["data", id]) do
      %{} = board -> Map.merge(board, Map.take(doc, shared))
      _missing -> view(doc, @main, shared)
    end
  end

  @doc "Writes a sheet's view back into the map (see `view/3`)."
  def put_view(doc, id, view, shared \\ [])

  def put_view(doc, @main, view, _shared) do
    view = Map.delete(view, @key)

    case doc[@key] do
      nil -> view
      sheets -> Map.put(view, @key, sheets)
    end
  end

  def put_view(doc, id, view, shared) do
    if exists?(doc, id) do
      board = Map.drop(view, [@key | shared])

      doc
      |> Map.merge(Map.take(view, shared))
      |> put_meta(fn meta -> put_in(meta, ["data", id], board) end)
    else
      doc
    end
  end

  @doc "Applies `fun` to one sheet's view and writes the result back."
  def update(doc, id, shared, fun) when is_function(fun, 1) do
    if exists?(doc, id),
      do: put_view(doc, id, fun.(view(doc, id, shared)), shared),
      else: doc
  end

  @doc "Every sheet's board, in order, as `{id, board}`."
  def boards(doc) do
    Enum.map(ids(doc), &{&1, view(doc, &1)})
  end

  @doc """
  Rebuilds every board with `fun`, keeping the sheets, their names and order.
  The top level is rebuilt from the first board; `$sheets` is carried over.
  The `shared` keys `fun` adds to the other boards are dropped, since only the
  top level holds them.
  """
  def map_boards(doc, fun, shared \\ []) when is_function(fun, 1) do
    main = fun.(view(doc, @main))

    case doc[@key] do
      %{} ->
        meta = meta(doc)

        data =
          Map.new(Map.delete(meta["data"], @main), fn {id, board} ->
            {id, board |> fun.() |> Map.drop([@key | shared])}
          end)

        Map.put(main, @key, %{meta | "data" => data})

      _none ->
        main
    end
  end

  @doc """
  Adds a sheet after the others. Adding an id that exists, an invalid id or a
  sheet past the limit leaves the map as it is, so replaying the event is safe.
  """
  def add(doc, id, name, board) when is_binary(id) and is_map(board) do
    cond do
      exists?(doc, id) or not valid_id?(id) ->
        doc

      length(ids(doc)) >= @max_sheets ->
        doc

      true ->
        put_meta(doc, fn meta ->
          %{
            meta
            | "order" => meta["order"] ++ [id],
              "names" => Map.put(meta["names"], id, clean_name(name, length(meta["order"]) + 1)),
              "data" => Map.put(meta["data"], id, Map.delete(board, @key))
          }
        end)
    end
  end

  @doc "Renames a sheet. A blank name keeps the old one."
  def rename(doc, id, name) do
    with true <- exists?(doc, id),
         trimmed when trimmed != "" <- name |> to_string() |> String.trim() do
      put_meta(doc, fn meta ->
        %{meta | "names" => Map.put(meta["names"], id, String.slice(trimmed, 0, @max_name))}
      end)
    else
      _ -> doc
    end
  end

  @doc "Removes a sheet and its board. The first sheet cannot be removed."
  def remove(doc, id) do
    if id != @main and exists?(doc, id) do
      put_meta(doc, fn meta ->
        %{
          meta
          | "order" => List.delete(meta["order"], id),
            "names" => Map.delete(meta["names"], id),
            "data" => Map.delete(meta["data"], id)
        }
      end)
    else
      doc
    end
  end

  @doc "Moves a sheet one place left (`-1`) or right (`1`)."
  def move(doc, id, step) when step in [-1, 1] do
    order = ids(doc)
    index = Enum.find_index(order, &(&1 == id))
    target = index && index + step

    if index && target >= 0 && target < length(order) do
      swapped =
        order
        |> List.replace_at(index, Enum.at(order, target))
        |> List.replace_at(target, id)

      put_meta(doc, &%{&1 | "order" => swapped})
    else
      doc
    end
  end

  @doc """
  Validates every board with `fun` (`Structure.validate/1` for a canvas,
  `Structure.validate_template/1` for a template). The first sheet is checked
  as it always was; an error on another sheet names it.
  """
  def validate(doc, fun) when is_function(fun, 1) do
    Enum.reduce_while(boards(doc), :ok, fn {id, board}, :ok ->
      case fun.(board) do
        :ok ->
          {:cont, :ok}

        {:error, field, message} when id == @main ->
          {:halt, {:error, field, message}}

        {:error, field, message} ->
          {:halt, {:error, field, "#{name(doc, id)}: #{message}"}}
      end
    end)
  end

  @doc "A fresh, unique sheet id."
  def new_id do
    "s" <>
      (:crypto.strong_rand_bytes(4) |> Base.url_encode64(padding: false) |> String.downcase())
  end

  @doc "A sheet id is short and URL-safe; `main` is the first sheet's."
  def valid_id?(id), do: is_binary(id) and Regex.match?(~r/^[a-z0-9_-]{1,24}$/, id)

  @doc """
  The key a sheet's cell is known by outside its board (touch map, edit
  statistics): the first sheet keeps its plain keys, so nothing changes for a
  canvas with one sheet.
  """
  def scoped_key(@main, key), do: key
  def scoped_key(nil, key), do: key
  def scoped_key(sheet, key), do: "#{sheet}/#{key}"

  @doc "The default name of the n-th sheet."
  def default_name(n), do: "Sheet #{n}"

  ## Internals

  defp meta(doc) do
    case doc[@key] do
      %{} = raw ->
        order = Enum.filter(List.wrap(raw["order"]), &is_binary/1)
        order = if @main in order, do: order, else: [@main | order]
        data = if is_map(raw["data"]), do: raw["data"], else: %{}
        order = Enum.filter(order, &(&1 == @main or Map.has_key?(data, &1)))

        %{
          "order" => order,
          "names" => if(is_map(raw["names"]), do: raw["names"], else: %{}),
          "data" => data
        }

      _none ->
        %{"order" => [@main], "names" => %{}, "data" => %{}}
    end
  end

  defp put_meta(doc, fun) do
    meta = fun.(meta(doc))

    if meta["order"] == [@main] and meta["names"] |> Map.delete(@main) == %{} and
         meta["names"][@main] in [nil, default_name(1)] do
      Map.delete(doc, @key)
    else
      Map.put(doc, @key, meta)
    end
  end

  defp meta_name(meta, id) do
    case meta["names"][id] do
      name when is_binary(name) and name != "" ->
        name

      # Added sheets always store a name; only the first one can be unnamed,
      # and its name must not change when it is moved.
      _ when id == @main ->
        default_name(1)

      _ ->
        default_name(Enum.find_index(meta["order"], &(&1 == id)) + 1)
    end
  end

  defp clean_name(name, n) do
    case name |> to_string() |> String.trim() do
      "" -> default_name(n)
      trimmed -> String.slice(trimmed, 0, @max_name)
    end
  end
end
