# Data model

Ecto schemas as persisted today. Sharing is by email via the `shared_with` string
array on canvases and templates; the `*_events` tables are the append-only
operation logs used to rebuild state.

**Terminology.** The domain words and the code identifiers differ:

| Domain | Table | Schema | Surface |
|---|---|---|---|
| Workspace (what you open, share and version) | `unstr_canvases` | `Psc.Canvas.Workspace` | `/canvas`, `PscWeb.WorkspaceLive` |
| Canvas (a board of a workspace) | inside `unstr_canvases.cells` | `Psc.Canvas.Canvases` | the canvas bar |
| Template (reusable structure) | `canvas_layouts` | `Psc.Canvas.Layout` | `/templates`, `PscWeb.CanvasLayoutLive` |
| Note (collaborative Markdown in a workspace) | `notes` | `Psc.Notes.Note` | `/canvas/:id?tab=notes`, `PscWeb.WorkspaceLive` |
| Problem–Solution Canvas (fixed 12 cells) | `canvases` | `Psc.Canvas.Canvas` | `/psc-canvas`, `PscWeb.CanvasLive` |

The `unstr_` prefix and the `canvas_layouts` name are historical; the vocabulary above
is what docs, the UI and module names use (ADR-045).

```mermaid
erDiagram
    users ||--o{ users_tokens : "token holder"
    users ||--o{ notes : "authored"
    users ||--o{ note_events : "authored"
    users ||--o{ canvases : "author"
    users ||--o{ unstr_canvases : "author"
    users ||--o{ unstr_canvas_events : "authored"
    users ||--o{ canvas_layouts : "author"
    canvas_layouts ||--o{ canvas_layouts : "forked from"
    unstr_canvases ||--o{ notes : "owns"
    notes ||--o{ note_events : "event log"
    unstr_canvases ||--o{ unstr_canvas_events : "event log"
    unstr_canvases ||--o{ unstr_canvas_pivots : "pivots"
    unstr_canvas_pivots ||--o{ unstr_canvas_pivots : "parent of"

    users {
        bigint id PK
        string email UK
        string hashed_password
        datetime confirmed_at
        string role "member | admin"
    }
    users_tokens {
        bigint id PK
        binary token UK
        string context
        string sent_to
        datetime authenticated_at
        bigint user_id FK
    }
    notes {
        binary_id id PK
        string title
        text content
        int snapshot_seq
        binary_id canvas_id FK
        bigint created_by_id FK
    }
    note_events {
        binary_id id PK
        map operation
        int seq
        binary_id note_id FK
        bigint user_id FK
    }
    canvases {
        uuid id PK
        string name
        text description
        string_array shared_with
        map problem
        map leverage
        map solution_cluster
        map horizon
        map outer_environment
        map inner_environment
        map evolvability_cluster
        map potential
        map manifestations
        map capabilities
        map merit_cluster
        map mission
        int author_id FK
    }
    unstr_canvases {
        uuid id PK
        string name
        string description
        string_array shared_with
        string notes_mode
        map cells
        int snapshot_seq
        uuid head_pivot_id FK "current version"
        int author_id FK
    }
    unstr_canvas_pivots {
        uuid id PK
        uuid unstr_canvas_id FK
        uuid parent_id FK "nullable, tree"
        int author_id FK
        string name "null while draft"
        text rationale
        string kind "pivot | draft"
        map cells "full snapshot"
    }
    unstr_canvas_events {
        uuid id PK
        map operation
        int seq
        uuid unstr_canvas_id FK
        int user_id FK
    }
    canvas_layouts {
        uuid id PK
        string name UK
        string description
        map layout_map
        string_array shared_with
        boolean public
        int use_count
        int fork_count
        uuid forked_from_id FK
        boolean built_in
        string slug UK "unique when present"
        int author_id FK
    }
```

Notes on the two canvas representations:

- The `unstr_canvases.cells` map holds the canvas's structure and content flat: `rows`,
  `columns` and `layout` (the matrix of cell keys) beside every cell's data at its own
  key. Its default is the **empty structure** — a canvas with no rows and no columns,
  built in place with structure editing (ADR-033); the built-in 12-cell PSC grid is a
  seeded built-in template (`slug: "psc"`, ADR-034), not a schema default.

- `canvases` is the fixed 12-cell Problem–Solution Canvas; each cell is its own
  `embeds_one` schema (JSONB column) validated per cell.
- `unstr_canvases` is the configurable canvas: rows, columns, the 2D `layout`, and
  all cell data live inside the single `cells` map, validated against that layout.
- A structure map also carries a `"layout_mode"`: absent or `"table"` is the matrix
  above, `"bento"` is flat cards with a `placement` in grid units and `bento_columns`,
  and `"image"` is flat cells with a `placement` in percent of a `backdrop` picture.
  See [spec/bento.md](spec/bento.md) and [spec/image-canvas.md](spec/image-canvas.md).
- A structure map is the **first canvas** of its workspace or template; further canvases
  (each a board in any mode) live under the reserved `$canvases` key (`$sheets` in maps
  written before the rename), with their order and names. See
  [spec/canvases.md](spec/canvases.md) (ADR-045).
- `canvas_layouts.layout_map` is the template definition (`rows`, `columns`,
  `layout`, `cells`) validated for grid completeness and unique field keys per
  cell. A bento or image template is flat instead, with the same mode key.
- `snapshot_seq` on `notes`/`unstr_canvases` marks how far the saved
  `content`/`cells` has been folded; the `*_events` tables only ever hold rows
  above it, because folds delete what they covered and `Psc.EventsSweeper`
  reclaims any stale rows left behind.

## Agent connections

The canvas agent never reads provider credentials from `users` any more. Each
user saves up to ten **connections** in `agent_connections`:

| Column | Meaning |
|---|---|
| `name` | Display label, unique per user (`My OpenAI connection`) |
| `provider` | Allowlisted adapter id (`openai`, `anthropic`, `google`, …) |
| `model_id` | Model id without the provider prefix |
| `api_key` / `key_hint` | Write-only credential, plus `…ab12` for display |
| `base_url` | Optional endpoint for self-hosted servers and gateways |
| `models` / `models_fetched_at` | Last model list fetched from the provider, for autocomplete |
| `last_used_at` | Orders the picker and the fallback |

`users.default_agent_connection_id` names the default. A chat remembers the
connection it ran on (`agent_sessions.connection_id`), and each assistant
message records the `provider:model` that produced it (`agent_messages.model`).
Deleting a connection nilifies both references; the next most recently used
connection becomes the default. The interface only ever receives
`Psc.Agent.Connection.summary/2`, which has no `api_key` key, and the key field
is rendered with an empty `value` in the settings form.

An admin can issue a key for any account from `/admin/api-keys`
(`Psc.Admin.ApiKeyLive`): the row is still owned by that account, so the owner
rotates or deletes it in their own settings. The admin table reads
`Psc.Agent.Connections.admin_summaries/0`, which is `summary/2` plus the owner
and likewise carries no key.

## Agent customization

A template or canvas carries its agent setup in `agent_config` (JSONB):

| Key | Meaning |
|---|---|
| `prompt` | Additional system prompt, layered under the fixed PSC policy |
| `roles` | Named personas (`key`, `name`, `instructions`) |
| `default_role` | Role key used when a chat does not pick one |
| `tools` | Allowlist of tool names; `null` means every read-only tool, `[]` none |

`agent_files` holds the reference documents (`path`, `name`, `description`, `content`,
`byte_size`, `position`), scoped to exactly one template or canvas. `path` is the
identity and preserves a directory upload's tree (`docs/spec/bento.md`); `name` is the
basename. Uploads keep relative paths, are staged behind a removable
README-style preview, and skip hidden/build folders and binaries; the caps are
24 files, 128 KiB each and 768 KiB total. Instantiation and forking copy the
config and the files; editing a template never changes an existing canvas. `unstr_canvases.source_template_id` and
`agent_config_source_hash` record the source and let the Info tab detect drift
and offer **Reset to template**. `agent_sessions.role` and
`agent_sessions.profile` pin the composed prompt, tool allowlist and file
manifest at the first message. The agent is always enabled for a canvas; there is
no per-canvas on/off switch.

## Related diagrams

- [architecture.md](architecture.md) — system-wide layering
- [notes_collaboration_flow.md](notes_collaboration_flow.md) — how the event tables are written and pruned
- [canvas_collaboration_flow.md](canvas_collaboration_flow.md) — how `cells` is updated
