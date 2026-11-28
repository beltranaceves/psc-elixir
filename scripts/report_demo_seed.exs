# Seeds demo content for the feature-report screenshots.
#
# Run against the E2E database only (never dev):
#   set MIX_ENV=dev&& set PSC_DB_NAME=psc_e2e&& set PSC_PORT=4001&& mix.bat run scripts/report_demo_seed.exs
#
# Idempotent: deletes the previous demo canvases (matched by name) and the
# demo template before recreating them. Prints the created ids as JSON on the
# last line so the screenshot script can find them.

alias Psc.{Accounts, Agent, Canvas, Notes, Repo}
alias Psc.Canvas.{Layout, UnstrCanvas}
import Ecto.Query

owner = Accounts.get_user_by_email("e2e@example.com") || raise "run priv/repo/e2e_seeds.exs first"
peer = Accounts.get_user_by_email("e2e2@example.com") || raise "run priv/repo/e2e_seeds.exs first"

demo_names = [
  "CampusRide — student carpooling",
  "Q1 discovery board",
  "Campus map walkthrough"
]

Repo.delete_all(from c in UnstrCanvas, where: c.name in ^demo_names)
Repo.delete_all(from l in Layout, where: l.name == "Design Sprint Retrospective")

# --- PSC canvas with a version tree --------------------------------------------

fill = fn cells, values ->
  Enum.reduce(values, cells, fn {cell, fields}, acc ->
    Map.update!(acc, cell, &Map.merge(&1, fields))
  end)
end

v1_values = %{
  "problem" => %{
    "content" =>
      "Students living outside the city spend **60–90 minutes** each way on infrequent buses.\n\n" <>
        "- Missed early lectures\n- Evening labs are hard to reach\n- Parking permits are capped"
  },
  "leverage" => %{
    "technology" => "Smartphones, campus SSO, GPS",
    "components" => "Maps SDK, push notifications",
    "information" => "Timetables, lecture schedules",
    "human_resources" => "Student union volunteers"
  },
  "solution_cluster" => %{
    "content" => "A campus-only ride-matching app that pairs drivers and riders by **timetable**, not by ad-hoc requests."
  },
  "horizon" => %{"content" => "Pilot with one faculty in the spring semester."}
}

v2_values = %{
  "outer_environment" => %{
    "external_services" => "Regional bus operator, Google Maps",
    "external_implements" => "University SSO (SAML)",
    "external_repositories" => "Course timetable API",
    "external_people" => "Commuting students, parking office"
  },
  "inner_environment" => %{
    "content" => "Two developers, one designer; Elixir/Phoenix stack; no budget for paid ads."
  },
  "evolvability_cluster" => %{
    "evolvability" => "Matching rules are configurable per campus.",
    "diffusibility" => "Spreads through course group chats.",
    "adoptability" => "Sign-in with the existing student account."
  },
  "potential" => %{"content" => "Reduce single-occupancy parking demand by 15%."},
  "manifestations" => %{
    "content" => "- Drivers post a weekly schedule\n- Riders get matched suggestions\n- In-app cost sharing"
  },
  "capabilities" => %{"content" => "Real-time matching, trust ratings, calendar sync."},
  "merit_cluster" => %{
    "merit" => "Saves time and money for both sides.",
    "value" => "Fewer parking permits needed.",
    "reservation" => "Safety concerns when riding with strangers.",
    "rebuttal" => "Campus-verified accounts and ride sharing with friends of friends."
  },
  "mission" => %{"content" => "Make getting to campus as easy as living next to it."}
}

pivot_values = %{
  "problem" => %{
    "content" =>
      "Interviews showed the real pain is **evening labs**: buses stop at 19:00 and students skip labs.\n\n" <>
        "Morning commutes are slow but workable."
  },
  "solution_cluster" => %{
    "content" => "Evening-first matching: lab schedules drive the ride offers, with a guaranteed ride home."
  },
  "horizon" => %{"content" => "Run a 4-week pilot with the chemistry and biology labs."}
}

alt_values = %{
  "solution_cluster" => %{
    "content" => "Partner with the bus operator to add a late shuttle funded by the parking office."
  }
}

# Instantiate the built-in PSC template once to get its cells with proper
# labels ("Problem", not "problem"), then drop that throwaway canvas.
{:ok, scratch} =
  Canvas.instantiate_template(Canvas.get_template_by_slug("psc"), owner.id, %{"name" => "scratch"})

base = scratch.cells
{:ok, _} = Canvas.delete_unstr_canvas(scratch)
c1 = fill.(base, v1_values)
c2 = fill.(c1, v2_values)
c3 = fill.(c2, pivot_values)
c_alt = fill.(c2, alt_values)

days_ago = fn n -> DateTime.add(DateTime.utc_now(), -n * 86_400, :second) end

versions = [
  %{
    id: "v1",
    parent_id: nil,
    name: "First framing",
    rationale: "Initial problem statement after the kickoff workshop.",
    kind: "pivot",
    cells: c1,
    inserted_at: days_ago.(21)
  },
  %{
    id: "v2",
    parent_id: "v1",
    name: "Environment mapped",
    rationale: "Filled in strategy and tactics after talking to the parking office.",
    kind: "pivot",
    cells: c2,
    inserted_at: days_ago.(14)
  },
  %{
    id: "v_alt",
    parent_id: "v2",
    name: "Shuttle alternative",
    rationale: "Explored a partnership instead of building an app; parked for budget reasons.",
    kind: "pivot",
    cells: c_alt,
    inserted_at: days_ago.(10)
  },
  %{
    id: "v3",
    parent_id: "v2",
    name: "Pivot: evening labs",
    rationale: "User interviews moved the problem from mornings to evening lab sessions.",
    kind: "pivot",
    cells: c3,
    inserted_at: days_ago.(5)
  }
]

{:ok, psc} =
  Canvas.import_unstr_canvas(
    owner.id,
    %{
      "name" => "CampusRide — student carpooling",
      "description" => "Problem–Solution Canvas for a campus ride-matching service.",
      "cells" => c3,
      "notes_mode" => "multi"
    },
    versions,
    "v3"
  )

{:ok, _} = Canvas.share_unstr_canvas_with(psc, peer.email)

{:ok, _} =
  Notes.create_note(psc.id, owner.id, %{
    title: "Interview findings",
    content:
      "# Interview findings\n\n12 students interviewed in week 3.\n\n" <>
        "| Theme | Mentions |\n|---|---|\n| Evening labs | 9 |\n| Morning buses | 5 |\n| Safety | 4 |\n\n" <>
        "> \"I skip the Thursday lab because the last bus leaves at 19:00.\"\n"
  })

{:ok, _} =
  Notes.create_note(psc.id, peer.id, %{
    title: "Pilot plan",
    content:
      "## Pilot plan\n\n- [x] Recruit 20 drivers from the chemistry lab\n- [ ] Integrate the lab timetable\n- [ ] Weekly feedback survey\n"
  })

# --- Agent chat (transcript only; no model is called) --------------------------

{:ok, session} = Agent.create_session(owner.id, %{canvas_id: psc.id, title: "Is the problem framing coherent?"})

{:ok, _} =
  Agent.append_user_message(
    session,
    "Does the solution still match the problem after the evening-labs pivot?"
  )

session = Repo.reload!(session)
{:ok, reply} = Agent.start_assistant_message(session, model: "openai:gpt-4.1-mini")

{:ok, _} =
  Agent.finish_message(reply, %{
    content:
      "Mostly, yes. The **Problem** and **Solution** cells now both focus on evening labs.\n\n" <>
        "Two cells still describe the earlier morning-commute framing:\n\n" <>
        "1. *Potential* — the 15% parking target was based on morning traffic.\n" <>
        "2. *Manifestations* — weekly driver schedules don't mention lab times.\n\n" <>
        "Consider updating them, or recording why they still hold.",
    tool_calls: [
      %{
        "name" => "get_canvas",
        "arguments" => %{"canvas_id" => psc.id},
        "result" => "12 cells",
        "status" => "ok",
        "duration_ms" => 42
      }
    ]
  })

# --- Bento canvas ------------------------------------------------------------

bento_template = Canvas.get_template_by_slug("bento")

{:ok, bento} =
  Canvas.instantiate_template(bento_template, owner.id, %{"name" => "Q1 discovery board"})

bento_cells =
  fill.(bento.cells, %{
    "big_picture" => %{
      "content" =>
        "## Why students drop evening labs\n\nTransport, not motivation, is the main reason cited in **9 of 12** interviews."
    },
    "evidence" => %{"content" => "- 12 interviews\n- Bus timetable analysis\n- Lab attendance data (2 faculties)"},
    "decision" => %{"content" => "Focus the pilot on evening rides home after labs."},
    "open_questions" => %{"content" => "- Insurance for student drivers?\n- How to handle cancellations?"}
  })

{:ok, bento} = Canvas.update_unstr_canvas(bento, %{"cells" => bento_cells})

# --- Image canvas ------------------------------------------------------------

image_template = Canvas.get_template_by_slug("image")

{:ok, image} =
  Canvas.instantiate_template(image_template, owner.id, %{"name" => "Campus map walkthrough"})

image_cells =
  fill.(image.cells, %{
    "brief" => %{"content" => "Pick-up points near the three lab buildings."},
    "risk" => %{"content" => "Poor lighting at the north car park after 19:00."},
    "next_step" => %{"content" => "Walk the route with campus security"}
  })

{:ok, image} = Canvas.update_unstr_canvas(image, %{"cells" => image_cells})

# --- A user template published to the catalog ---------------------------------

{:ok, template} =
  Canvas.create_template(owner.id, %{
    "name" => "Design Sprint Retrospective",
    "description" => "What went well, what didn't, and what to try next sprint.",
    "layout_map" => %{
      "rows" => [%{"id" => "sprint", "label" => "Sprint"}],
      "columns" => [
        %{"id" => "well", "label" => "Went well"},
        %{"id" => "badly", "label" => "Didn't go well"},
        %{"id" => "try", "label" => "Try next"}
      ],
      "layout" => [["went_well", "went_badly", "try_next"]],
      "cells" => %{
        "went_well" => %{"label" => "Went well", "fields" => ["content"], "defaults" => %{"content" => ""}},
        "went_badly" => %{
          "label" => "Didn't go well",
          "fields" => ["content"],
          "defaults" => %{"content" => ""}
        },
        "try_next" => %{"label" => "Try next", "fields" => ["content"], "defaults" => %{"content" => ""}}
      },
      "notes_mode" => "multi"
    }
  })

{:ok, template} = Canvas.publish_template(template)

IO.puts(
  Jason.encode!(%{
    psc: psc.id,
    bento: bento.id,
    image: image.id,
    template: template.id,
    session: session.id
  })
)
