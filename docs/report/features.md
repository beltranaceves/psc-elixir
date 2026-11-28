# Digitalising Visual Inquiry Tools for the Solo Inquirer

Report draft · 9th semester, Aalborg University · Supervisor: Ivan Aaen

This draft outlines the structure of the report. Part I sets out the research framing,
design principles and evaluation approach; the evaluation itself (§11) is not yet written.
Part II describes the platform and Part III shows its features. Statements marked
*(to verify)* rest on secondary summaries and still need checking against the original.

**Contents**

- Part I. [1 Wicked problems](#1-wicked-problems) ·
  [2 Visual inquiry tools](#2-visual-inquiry-tools) ·
  [3 VITs and wicked problems](#3-visual-inquiry-tools-and-wicked-problems) ·
  [4 The social side of VITs](#4-the-social-side-of-visual-inquiry-tools) ·
  [5 Digital VITs](#5-previous-digital-visual-inquiry-tools) ·
  [6 Digitisation and digitalisation](#6-digitisation-and-digitalisation) ·
  [7 Problem](#7-problem-inquiring-alone) · [8 Proposed solution](#8-proposed-solution) ·
  [9 Research approach](#9-research-approach) · [10 Evaluation approach](#10-evaluation-approach) ·
  [11 Evaluation](#11-evaluation)
- Part II. [12 The platform](#12-the-platform)
- Part III. [13 Templates](#13-templates-and-the-catalog) · [14 Editor](#14-the-canvas-editor) ·
  [15 Collaboration](#15-collaboration-and-sharing) · [16 Notes](#16-notes) ·
  [17 History](#17-history-versions-and-pivots) · [18 Analysis](#18-analysis) ·
  [19 Agent](#19-agent) · [20 Accounts](#20-accounts-and-settings) ·
  [21 Administration](#21-administration)
- [References](#references)

---

# Part I: Research framing

## 1. Wicked problems

Rittel and Webber (1973) distinguished the "tame" problems of science and engineering from
the **wicked** problems of social policy and planning. Among the ten properties they list:
a wicked problem has no definitive formulation, because understanding the problem and
conceiving a solution are the same activity; it has no stopping rule; its solutions are
good or bad rather than true or false; it is essentially unique; and the way it is
explained determines how it is resolved.

Buchanan (1992) carried the concept into design. He contrasted *determinate* problems,
whose conditions can be specified and then solved, with *indeterminate* ones, and argued
that design problems are of the second kind: framing the problem is part of the work.

Because a wicked problem cannot be tested for correctness, its framing is settled among
stakeholders, who often hold "contrasting or even opposing viewpoints" (Roschnik et al.,
2024, p. 1). Digital innovation, the domain of the Problem–Solution Canvas, has these
properties: requirements cannot be fixed in advance and the problem shifts as solutions are
tried.

## 2. Visual inquiry tools

Avdiji et al. (2018, 2020) introduced the term **visual inquiry tool (VIT)** for tools
such as the Business Model Canvas (Osterwalder & Pigneur, 2010), which "build on design thinking techniques to allow
management practitioners to jointly inquire into specific strategic management problems"
(Avdiji et al., 2020, abstract). Their design theory is derived from three tools: the
Business Model Canvas, the Value Proposition Canvas and the Team Alignment Map. As
summarised by Roschnik et al. (2024, p. 4), a VIT "essentially consists of a shared
visualisation composed of empty building blocks alongside directions of use". Users
alternate between formulating the problem and exploring solutions, discussing each
building block and recording their answers in it.

Other examples include the Agile Team Canvas (Roschnik et al., 2024), the Search Canvas
(Schoormann et al., 2021) and the Design Principle Canvas (Schoormann et al., 2023). The
Problem–Solution Canvas (PSC), developed by Ivan Aaen from the Essence approach to software
innovation (Aaen, 2008), is a VIT of twelve building blocks: the columns Perceive, Form,
Consolidate and Learn across the rows Rationale, Strategy and Tactics.

## 3. Visual inquiry tools and wicked problems

Roschnik et al. (2024, pp. 3–4) summarise three ways in which VITs help with wicked
problems: they support exploration and sensemaking where there are no straightforward
answers (Dalsgaard, 2017); they give multidisciplinary teams a shared language for
sensemaking, sense-giving and action planning; and they structure the problem while
leaving room for joint inquiry into solutions.

These map onto the properties in §1. A VIT does not impose a formulation of the problem;
its empty building blocks support repeated reformulation, with problem and solution
developed together. It makes the current framing visible and so open to discussion, which
matters when solutions can only be judged, not proven. And it provides structure without
prescribing content, which suits problems that are each unique.

## 4. The social side of visual inquiry tools

A VIT combines an artefact with a social process that the artefact structures. The
following perspectives explain why both are needed.

### 4.1 A socio-technical system

Socio-technical theory treats a work system as interacting technical and social
subsystems that should be designed together (Bostrom & Heinen, 1977). In a VIT, the
technical subsystem is the canvas: a fixed set of labelled blocks and a layout that shows
gaps and relations. The social subsystem is the inquiry: participants discussing,
challenging and revising what the blocks contain. A canvas without discussion produces
little, and discussion without a shared structure tends to drift.

### 4.2 Boundary objects and contrasting perspectives

Star and Griesemer (1989) describe boundary objects as artefacts shared by several social
worlds, interpreted differently in each while keeping a common identity. A canvas block
functions this way: a developer, a user and a manager read the *Problem* block from
different positions but write in the same place. The shared structure makes their
disagreement explicit, and for a wicked problem this disagreement is how a framing gets
tested.

### 4.3 Reflective conversation

Schön (1983) describes design as a "reflective conversation with the situation": the
designer acts, the situation responds in unexpected ways, and the designer reframes. On a
canvas, filling one block can expose a gap or contradiction in another. In a team, the
most direct responses come from other participants' questions and objections.

### 4.4 Sensemaking is social

Weick (1995) lists being social among the properties of sensemaking: interpretation is
shaped by the presence of others, real or imagined *(to verify)*.

### 4.5 Empirical indication

Roschnik et al. (2024) compared the same VIT used on paper by a co-located team, on Miro,
and on their digital platform co.LAB. In the paper format, conversations "went into depth
about each topic" (p. 12); the digital platform better supported coordination. They
conclude that "collaboration is better sustained when users are physically together"
(p. 13).

### 4.6 Summary

The effectiveness of a VIT depends on its social side: the contrasting perspectives,
questions and objections that other participants bring to the shared artefact. The canvas
structures this exchange but does not provide it.

## 5. Previous digital visual inquiry tools

**Digital whiteboards.** VITs such as the Business Model Canvas are commonly used on Miro
or Mural. Roschnik et al. (2024, pp. 2–4) describe this as digitisation of the
sticky-note approach: it enables remote access, but offers little support for
coordination, limits the text per note, cannot represent relations between parts, and
does not allow moving between overview and detail.

**co.LAB.** Roschnik et al. (2024) designed a digital inquiry platform that integrates
systems thinking into VITs. It adds nested cards, relations between cards, switchable
views, roles with task allocation, documentation and progress tracking. In their
evaluation it supported coordination better than paper or Miro, while in-depth
conversation was best supported on paper (§4.5).

**Language models on canvases.** Sensecape (Suh et al., 2023) combines a large language
model with a spatial canvas for exploring and organising information. It shows that
conversational AI and spatial structure can be combined, but it is not a VIT: it has no
predefined conceptual model.

None of these addresses the social side of inquiry when only one person is present.

## 6. Digitisation and digitalisation

The information-systems literature separates two notions (Tilson et al., 2010; Legner et
al., 2017). **Digitisation** is the technical conversion of analogue information into
digital form. **Digitalisation** concerns the socio-technical processes of adopting and
using digital technologies in their wider context. Drawing on Baiyere et al. (2023),
Roschnik et al. (2024, p. 5) note that digitalisation transforms both the material
representation and the social processes involved in using an artefact.

Applied to VITs: a canvas on a digital whiteboard is digitised, since the practice around
it is unchanged. Digitalisation changes the practice. co.LAB digitalises the coordination
around a VIT. This project addresses a different part of the social side: the inquiry
conversation.

## 7. Problem: inquiring alone

VITs are designed for joint use, but are often used by one person, for example a student
framing a thesis, a founder before a team exists, or a team member working between
sessions. Such a user has the canvas but not the social process described in §4. No one
offers a contrasting reading of a block, asks why it says what it says, or notices that
the solution no longer fits the problem after a reframing. On paper or a digital
whiteboard, earlier framings and the reasons for changing them are also lost.

Digitisation does not change this, and existing digitalisation work has focused on
coordination among people who are already present (§5). The problem addressed here is
that **a solo user gets the structure of a VIT without the social process that makes it
effective**.

## 8. Proposed solution

We propose to digitalise VITs with a **conversational agent** that takes part in the
inquiry, a form of agentic or algorithmic co-inquiry in place of the social sensemaking of
a team. The aim is not to replace stakeholders, but to provide some of the affordances of
the social side when none are present:

| Social affordance (§4) | Agentic counterpart |
|---|---|
| Others question what a block says | The agent reads the canvas and asks about specific blocks |
| Contrasting stakeholder perspectives | Configurable roles, e.g. a sceptical user or a cost-focused manager |
| Others notice when content stops fitting | Analysis flags empty, stale, duplicated or off-theme blocks |
| Shared background knowledge | Reference files attached to the canvas |
| Shared memory of decisions | Versions that record why the framing changed |

This follows research that considers AI systems as team members rather than tools
(Seeber et al., 2020). The approach has known limits. Language models tend to agree with
their users (Sharma et al., 2024), so an agent may confirm a framing instead of
challenging it. A simulated stakeholder has no actual stake in the outcome. And the agent
reads the canvas as text, so spatial relations visible to a human may be lost.

**Draft research question.** How can a digitalised visual inquiry tool use canvas-aware
conversational agents to provide the social affordances of visual inquiry to a single
user?

- RQ1. Which social affordances of VITs can such an agent provide, and which can it not?
- RQ2. Which design principles should guide such a tool?

## 9. Research approach

### 9.1 Design Science Research

The project follows Design Science Research (DSR), in which an artefact is built and
evaluated to address a practical problem and to produce design knowledge (Hevner et al.,
2004). The problem is described in a problem space and the artefact in a solution space
(vom Brocke & Maedche, 2019). We describe the problem space with the four components of
Maedche et al. (2019) and state design principles in the form proposed by Gregor et al.
(2020): *for implementer I to achieve aim A for user U in context C, employ mechanisms M
involving enactors E because of rationale R.* Roschnik et al. (2024) use the same two
frameworks, which makes the results comparable.

### 9.2 Problem space

| Component | Description |
|---|---|
| Stakeholders | VIT designers (researchers and practitioners who create canvases such as the PSC); end users (teams and individuals working on a wicked problem) |
| Needs | A structured representation of the problem; contrasting perspectives and challenge, also when working alone; signals when content no longer fits together; a record of how and why the framing changed; collaboration when others are available |
| Goals | End users develop better-reasoned framings and solution hypotheses; designers can create and share VITs that support this |

Requirements. The solution should allow end users to:

- R1. work within a structured conceptual model defined by a VIT designer;
- R2. receive questions, challenges and alternative perspectives based on the current
  canvas, without other participants;
- R3. reframe the problem explicitly and record why;
- R4. be alerted when the content of the canvas no longer fits together;
- R5. collaborate with others in real time when they are available;
- R6. keep control over the content, with AI contributions visible and attributable.

### 9.3 Design principles

The following principles are a first draft, derived from the requirements and §1–§4.

| DP | Aim (for whom) | Mechanisms | Rationale | Req. | Part III |
|---|---|---|---|---|---|
| DP1 Structured conceptual model | Designers give end users a bounded problem space | Configurable templates (table, bento, image); canvases instantiated as copies; public catalog | Building blocks decompose the problem and provide a shared vocabulary (§2, §4.2) | R1 | §13, §14 |
| DP2 Canvas-aware co-inquiry | A solo end user receives questions, challenge and other perspectives | Agent that reads the canvas, notes and reference files through tools (also via MCP); configurable prompt and roles, set by the designer | The social side is missing when working alone (§4, §7) | R2 | §19 |
| DP3 Traceable reframing | End users reformulate the problem without losing earlier framings | Version tree with rationale; preview, load and fork | No definitive formulation; problem and solution co-evolve (§1) | R3 | §17 |
| DP4 Feedback on content | End users notice when the canvas no longer fits together | Analysis of empty, stale, duplicated and off-theme blocks; optional, labelled AI review | The situation should respond (§4.3); alone, no one else notices | R4 | §18 |
| DP5 Human collaboration | Teams inquire together when possible | Real-time editing, presence, sharing, collaborative notes | The agent should supplement, not replace, people (§4.5) | R5 | §15, §16 |
| DP6 Agency and transparency | End users keep authority over the framing | Read-only agent with visible tool calls; opt-in, attributed AI analysis on the user's own provider | Risk of sycophancy and over-reliance (§8) | R6 | §18, §19 |

## 10. Evaluation approach

The evaluation is artificial and non-empirical: an analysis of the implemented artefact
against the design principles and their theoretical basis, without a user study.

DSR evaluations can be classified by timing, ex ante (before the artefact is
instantiated) or ex post (after), and by setting, artificial or naturalistic
(Pries-Heje et al., 2008; Venable et al., 2012). The FEDS framework adds the purpose of
evaluation, formative or summative, and a procedure for choosing a strategy (Venable et
al., 2016). This evaluation is artificial and formative. It examines whether the
principles are coherent, realisable and grounded in theory, and where they fall short.

*Open point.* We intend to describe the evaluation as ex ante. Since the platform is
already implemented, this holds only in the sense that no naturalistic use has taken
place; otherwise it is an ex post, artificial evaluation. This needs to be resolved
against the original definitions.

Planned methods:

1. **Informed argument.** Map each design principle to the mechanisms that implement it
   and the theory that supports it, and record full, partial or missing coverage
   (Hevner et al., 2004; criteria following Prat et al., 2015).
2. **Illustrative scenario.** Walk through one solo session with the PSC and note which
   affordances from §8 are provided at each step (Peffers et al., 2012, *to verify*).
3. **Expository instantiation.** The platform shows that the principles can be
   implemented (Gregor & Jones, 2007).

The claims will concern affordances and theoretical fit, not measured effects on users.
Limitations, such as sycophancy and simulated stakes, are part of the findings. A
naturalistic evaluation with solo users would be the next iteration.

## 11. Evaluation

*To be written.*

<!--
Planned content:
- Traceability matrix: DP1–DP6 × mechanisms × theory, with coverage.
- Illustrative scenario (solo PSC session) using screenshots from Part III.
- Strengths and limitations per principle; answers to RQ1 and RQ2; next iteration.
-->

&nbsp;

---

# Part II: The project

## 12. The platform

The platform is the artefact of the project: a web application for creating and using
VITs, with the PSC as the main case. Users can define templates and share them in a
catalog, instantiate them as canvases and edit these together in real time, record named
versions with a rationale, analyse the content of a canvas, and discuss it with an agent.

The project proposal also planned an engine for capturing interaction telemetry. This was
set aside to make time for the report (§12.4).

### 12.1 Domain model

| Concept | Description | Table |
|---|---|---|
| Template | Reusable structure in one of three layouts (table, bento, image), with note mode, fulcrums and agent setup; can be public | `canvas_layouts` |
| Canvas | Instance of a template; its cells are copied, not linked | `unstr_canvases` |
| Canvas event | One edit operation in an append-only log | `unstr_canvas_events` |
| Version (pivot) | Named snapshot with a rationale, in a tree with a head pointer | `unstr_canvas_pivots` |
| Note | Collaborative Markdown document belonging to a canvas | `notes`, `note_events` |
| Insight report | Cached analysis of a canvas | `canvas_insights` |
| Agent session | Chat about a canvas, with the agent setup it started with | `agent_sessions`, `agent_messages` |

### 12.2 Architecture

The platform is an Elixir/Phoenix 1.8 application. LiveView renders the interface on the
server, PostgreSQL stores the data, and the application is deployed on Gigalixir. All
writes go through context modules; each call carries the caller's scope for authorisation.

```mermaid
flowchart LR
    B["Browser<br/>LiveView client + JS hooks"] <-->|websocket| LV["LiveViews<br/>canvas editor · designer · catalog · admin"]
    LV --> CTX["Contexts<br/>Psc.Canvas · Psc.Notes · Psc.Insights · Psc.Agent · Psc.Accounts"]
    LV <--> PS["Phoenix PubSub + Presence"]
    CTX --> PS
    CTX --> DB[("PostgreSQL")]
    AG["Agent turn<br/>(Jido, per message)"] --> TOOLS["Read-only tools<br/>Psc.Agent.Tools.*"]
    MCP["/mcp endpoint<br/>external agents"] --> TOOLS
    TOOLS --> CTX
    AG -.->|user's own key| LLM["LLM provider"]
```

### 12.3 Design decisions

- **Event log with pruning.** Edits are appended as operations and broadcast to open
  editors. A save folds them into a snapshot and deletes the events it covers.
- **Per-field last-write-wins.** The proposal planned CRDTs. Since an edit replaces a whole
  field value and concurrent edits to the same field are rare, last-write-wins per field
  was sufficient and simpler.
- **Templates are copied.** Instantiation copies cells, notes, fulcrums and agent setup,
  so editing a template never changes existing canvases.
- **Versions form a tree.** Every canvas starts at a root version. Editing a named version
  starts a draft below it; naming the draft records a rationale. Loading an older version
  and editing it creates a branch; a version can also be forked into a new canvas.
- **One structure module.** A single module defines the table, bento and image layouts, so
  collaboration, versioning, analysis and export work the same for all three.
- **Heuristics before AI.** Four offline heuristics always run; an LLM review is optional
  and its findings are labelled.
- **Read-only agent.** The agent's tools can read but not write. The same tools are
  exposed to external agents through `/mcp`. Users supply their own provider key, or an
  administrator issues one.

### 12.4 Milestones

The proposal defined a core MVP (milestones 1–4) and research extensions (5–7). Telemetry
was not pursued; two items from the proposal's future work were built instead.

| # | Milestone | Outcome | Part III |
|---|---|---|---|
| 1 | Template designer | Done: three layouts, fields, notes, fulcrums, agent setup, catalog | [§13](#13-templates-and-the-catalog) |
| 2 | Canvas editor | Done: Markdown cells, in-place structure editing, Markdown export and import | [§14](#14-the-canvas-editor) |
| 3 | Collaboration | Done with last-write-wins instead of CRDTs: sharing, live editing, presence, notes | [§15](#15-collaboration-and-sharing), [§16](#16-notes) |
| 4 | Pivot system | Done except comparison of two versions: version tree, rationale, preview, load, fork | [§17](#17-history-versions-and-pivots) |
| 5 | Insights | Done: overview, four heuristics, optional AI review | [§18](#18-analysis) |
| 6–7 | Telemetry capture and analysis | Not pursued; only per-canvas edit statistics are kept | — |
| — | Non-table canvases (future work) | Done: bento and image layouts | [§14.2](#142-bento-and-image-layouts) |
| — | Agent with MCP access (future work) | Done, read-only: agent tab, roles, reference files, `/mcp` | [§19](#19-agent) |
| — | Not in the proposal | Administration panel, issued agent keys, fulcrums, mobile layout, installable web app | [§21](#21-administration) |

---

# Part III: Features

Screenshots were taken on 2026-11-26 from a local test instance at 1440 × 900. The demo
canvas, *CampusRide*, is a fictional PSC about student carpooling; see
[Reproducing the screenshots](#reproducing-the-screenshots).

## 13. Templates and the catalog

### 13.1 Starting a canvas

![Canvas index with the canvas picker](screenshots/02-canvas-index.png)

A canvas can be started from the catalog, from a blank grid, from one of four built-in
templates (Problem–Solution Canvas, Scratchpad, Bento Board, Image Board) or from the
user's own templates. **Import** recreates a canvas, including its version history, from a
Markdown export.

### 13.2 Template designer

![Template designer](screenshots/15-template-designer.png)

The designer has sections for details (name, description, public visibility), notes
(single or multiple, with starter notes), fulcrums (named sets of cells that can be
highlighted together), the grid (rows, columns, fields, defaults and hints) and the agent
(prompt, roles, reference files and enabled tools; §19).

![Templates index](screenshots/14-templates-index.png)

### 13.3 Catalog

![Public template catalog](screenshots/16-catalog.png)

Public templates can be searched and are shown with a preview, layout, author and usage
counts. The high counts on built-in templates come from automated test runs.

## 14. The canvas editor

### 14.1 Table layout

![PSC editor](screenshots/03-psc-editor.png)

The PSC is a 3 × 4 table. Each cell holds one or more Markdown fields; *Leverage*, for
example, has Technology, Components, Information and Human Resources. The header shows the
active users and save status, and gives access to versioning (Pivot), fulcrums, export,
sharing and structure editing. Tabs switch between Analysis, Notes, Editor, Agent, History
and Info.

### 14.2 Bento and image layouts

![Bento canvas](screenshots/12-bento-canvas.png)

A bento canvas places cards on a grid of 4–16 columns; cards can be moved and resized.

![Image canvas](screenshots/13-image-canvas.png)

An image canvas positions cards and text labels on a background picture, in percentages
so that they scale with the image.

## 15. Collaboration and sharing

![Two users on the same canvas](screenshots/04b-psc-presence-tooltip.png)

When a second user opens the canvas, the presence indicator shows both. Edits are
broadcast as operations and appear in all open editors without reloading.

![Info tab](screenshots/11-info.png)

The Info tab holds the canvas details, the list of people it is shared with, and the
canvas's agent configuration.

## 16. Notes

![Note editor](screenshots/06-note-editor.png)

Each canvas has collaborative Markdown notes with the same access rules as the canvas.
The template determines whether a canvas has one note or several.

## 17. History: versions and pivots

![Version tree](screenshots/07-history-tree.png)

Versions are recorded explicitly with a name and a rationale, and form a tree. In the
example the framing developed from *First framing* to *Environment mapped* and then
branched: *Shuttle alternative* was explored and set aside, and *Pivot: evening labs* is
the current version.

![Selected version](screenshots/08-history-pivot-details.png)

A selected version shows its author, date, rationale and a read-only preview. It can be
loaded into the canvas or forked into a new canvas. Comparing two versions side by side is
not supported.

## 18. Analysis

![Analysis tab](screenshots/09-analysis.png)

The overview shows eight indicators (e.g. oldest cell, most changed cell, edits per
person) and coverage. Edit-based indicators are empty here because the demo content was
inserted directly. The insights list findings from four heuristics: empty, stale,
duplicated and off-topic (relevance) blocks. Here the relevance heuristic flags the
revised *Problem* block. An optional AI review adds labelled findings using the user's own
model provider.

## 19. Agent

![Agent chat](screenshots/10-agent-chat.png)

The agent tab is a chat about the canvas. It shows the tools the agent used, here reading
the canvas. The agent can read templates, canvases, notes and reference files but cannot
modify them; the same tools are available to external agents through `/mcp`. Prompt,
roles and reference files are copied from the template, and each chat keeps the setup it
started with. The transcript shown is seeded demo data; no model was called.

## 20. Accounts and settings

![Login](screenshots/01-login.png)

![Settings](screenshots/17-settings.png)

Users register and sign in with email and password. Settings hold the account details and
the user's agent connections (provider, model and a write-only API key), one of which is
the default.

## 21. Administration

![Admin dashboard](screenshots/18-admin-dashboard.png)

Administrators have a separate panel with instance statistics, recent activity and
management of users and templates. Canvases and notes are read-only there.

![Admin API keys](screenshots/19-admin-api-keys.png)

Administrators can issue a provider key to an existing account, so that the user can use
the agent without their own key. Only the last characters of a key are shown.

![Admin templates](screenshots/20-admin-templates.png)

Built-in templates can be renamed or unpublished, but not deleted.

---

## References

- Aaen, I. (2008). Essence: Facilitating software innovation. *European Journal of
  Information Systems, 17*(5), 543–553. https://doi.org/10.1057/ejis.2008.43
- Avdiji, H. (2018). *Supporting the challenges of cross-boundary teamwork through design
  science research* [PhD thesis]. University of Lausanne.
- Avdiji, H., Elikan, D., Missonier, S., & Pigneur, Y. (2018). Designing tools for
  collectively solving ill-structured problems. *Proceedings of the 51st Hawaii
  International Conference on System Sciences*. https://doi.org/10.24251/HICSS.2018.053
- Avdiji, H., Elikan, D., Missonier, S., & Pigneur, Y. (2020). A design theory for visual
  inquiry tools. *Journal of the Association for Information Systems, 21*(3), 695–734.
  https://doi.org/10.17705/1jais.00617
- Baiyere, A., Grover, V., Lyytinen, K. J., Woerner, S., & Gupta, A. (2023). Digital "x":
  Charting a path for digital-themed research. *Information Systems Research, 34*(2),
  463–486. https://doi.org/10.1287/isre.2022.1186
- Bostrom, R. P., & Heinen, J. S. (1977). MIS problems and failures: A socio-technical
  perspective. Part I: The causes. *MIS Quarterly, 1*(3), 17–32.
  https://doi.org/10.2307/248710
- Buchanan, R. (1992). Wicked problems in design thinking. *Design Issues, 8*(2), 5–21.
  https://doi.org/10.2307/1511637
- Dalsgaard, P. (2017). Instruments of inquiry: Understanding the nature and role of tools
  in design. *International Journal of Design, 11*(1), 21–33.
- Gregor, S., Chandra Kruse, L., & Seidel, S. (2020). Research perspectives: The anatomy
  of a design principle. *Journal of the Association for Information Systems, 21*(6),
  1622–1652. https://doi.org/10.17705/1jais.00649
- Gregor, S., & Jones, D. (2007). The anatomy of a design theory. *Journal of the
  Association for Information Systems, 8*(5), 312–335. https://doi.org/10.17705/1jais.00129
- Hevner, A. R., March, S. T., Park, J., & Ram, S. (2004). Design science in information
  systems research. *MIS Quarterly, 28*(1), 75–105. https://doi.org/10.2307/25148625
- Legner, C., Eymann, T., Hess, T., Matt, C., Böhmann, T., Drews, P., Mädche, A., Urbach,
  N., & Ahlemann, F. (2017). Digitalization: Opportunity and challenge for the business and
  information systems engineering community. *Business & Information Systems Engineering,
  59*(4), 301–308. https://doi.org/10.1007/s12599-017-0484-2
- Maedche, A., Gregor, S., Morana, S., & Feine, J. (2019). Conceptualization of the
  problem space in design science research. In *Extending the Boundaries of Design Science
  Theory and Practice (DESRIST 2019)* (pp. 18–31). Springer.
  https://doi.org/10.1007/978-3-030-19504-5_2
- Osterwalder, A., & Pigneur, Y. (2010). *Business Model Generation*. Wiley.
- Peffers, K., Rothenberger, M., Tuunanen, T., & Vaezi, R. (2012). Design science research
  evaluation. In *Design Science Research in Information Systems: Advances in Theory and
  Practice (DESRIST 2012)* (pp. 398–410). Springer.
  https://doi.org/10.1007/978-3-642-29863-9_29
- Prat, N., Comyn-Wattiau, I., & Akoka, J. (2015). A taxonomy of evaluation methods for
  information systems artifacts. *Journal of Management Information Systems, 32*(3),
  229–267. https://doi.org/10.1080/07421222.2015.1099390
- Pries-Heje, J., Baskerville, R., & Venable, J. R. (2008). Strategies for design science
  research evaluation. *ECIS 2008 Proceedings*, 87.
- Rittel, H. W. J., & Webber, M. M. (1973). Dilemmas in a general theory of planning.
  *Policy Sciences, 4*(2), 155–169. https://doi.org/10.1007/BF01405730
- Roschnik, A., Jaccard, D., Monnier, S., & Missonier, S. (2024). Approaching visual
  inquiry tools through the lens of systems thinking: The proposal of a digital inquiry
  platform. *ICIS 2024 Proceedings*, 7.
  https://aisel.aisnet.org/icis2024/general_is/general_is/7
- Schön, D. A. (1983). *The Reflective Practitioner: How Professionals Think in Action*.
  Basic Books.
- Schoormann, T., Behrens, D., Fellmann, M., & Knackstedt, R. (2021). On your mark, ready,
  search: A framework for structuring literature search strategies in information systems.
  In *Innovation Through Information Systems (WI 2021)* (pp. 558–575). Springer.
- Schoormann, T., Möller, F., Di Maria, M., & Große, N. (2023). Guiding design principle
  projects: A canvas for young design science researchers. *Journal of Information Systems
  Education, 34*(3), 307–325. https://doi.org/10.62273/WKBC7575
- Seeber, I., et al. (2020). Machines as teammates: A research agenda on AI in team
  collaboration. *Information & Management, 57*(2), 103174.
  https://doi.org/10.1016/j.im.2019.103174
- Sharma, M., Tong, M., Korbak, T., et al. (2024). Towards understanding sycophancy in
  language models. *International Conference on Learning Representations (ICLR 2024)*.
  https://arxiv.org/abs/2310.13548
- Star, S. L., & Griesemer, J. R. (1989). Institutional ecology, 'translations' and
  boundary objects: Amateurs and professionals in Berkeley's Museum of Vertebrate Zoology,
  1907–39. *Social Studies of Science, 19*(3), 387–420.
  https://doi.org/10.1177/030631289019003001
- Suh, S., Min, B., Palani, S., & Xia, H. (2023). Sensecape: Enabling multilevel
  exploration and sensemaking with large language models. *Proceedings of the 36th Annual
  ACM Symposium on User Interface Software and Technology (UIST '23)*.
  https://doi.org/10.1145/3586183.3606756
- Tilson, D., Lyytinen, K., & Sørensen, C. (2010). Digital infrastructures: The missing IS
  research agenda. *Information Systems Research, 21*(4), 748–759.
  https://doi.org/10.1287/isre.1100.0318
- Venable, J., Pries-Heje, J., & Baskerville, R. (2012). A comprehensive framework for
  evaluation in design science research. In *DESRIST 2012* (pp. 423–438). Springer.
  https://doi.org/10.1007/978-3-642-29863-9_31
- Venable, J., Pries-Heje, J., & Baskerville, R. (2016). FEDS: A framework for evaluation
  in design science research. *European Journal of Information Systems, 25*(1), 77–89.
  https://doi.org/10.1057/ejis.2014.36
- vom Brocke, J., & Maedche, A. (2019). The DSR grid: Six core dimensions for effectively
  planning and communicating design science research projects. *Electronic Markets,
  29*(3), 379–385. https://doi.org/10.1007/s12525-019-00358-7
- Weick, K. E. (1995). *Sensemaking in Organizations*. Sage.

---

## Reproducing the screenshots

All of this runs against the E2E database, never `psc_dev`.

1. Start the E2E server (port 4001), for example with the `psc-e2e` entry in
   `.claude/launch.json`.
2. Reset the E2E data and seed the demo content:
   ```
   cmd /c "set MIX_ENV=dev&& set PSC_DB_NAME=psc_e2e&& set PSC_PORT=4001&& mix.bat run priv/repo/e2e_seeds.exs && mix.bat run priv/repo/e2e_reset.exs && mix.bat run scripts/report_demo_seed.exs"
   ```
   The last line printed is a JSON object of ids.
3. From `test/e2e`, set `REPORT_IDS` to that JSON and run
   `npx.cmd playwright test -c report.config.ts`. The PNGs are written to
   `docs/report/screenshots/`.
