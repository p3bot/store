# Trace a Design into Its Tickets

Check that the design's content is present in the tickets it produced. The files are the source. This session or a fresh session both work.

The decompose conversation is not evidence.

## Job

Every part of the design that would change what a ticket does, or what done means, has a home in the ticket set. Write the missing part into the ticket that owns it.

## What must map

Map a design statement when a fresh agent, given only its ticket, would do the wrong work without it:

- A goal, and the Proposed Design behaviour that achieves it
- A constraint from Tradeoffs, Cross-Cutting Concerns, Risks and Mitigations, or Rollout
- An open question that is still open. Map it to a decide or investigate ticket. When the design does not say enough to do that, name the question and do not invent a ticket for it
- An in-scope Follow-up

Problem, Current State, Alternatives Considered, Non-Goals, and References map where a ticket would otherwise contradict them or wander into them.

One ticket may carry many statements. A statement may appear in more than one ticket, each stating the part that ticket needs. A reference to the design is not a mapping.

## Input

Identify the design:

- A kb address or document id in the user's instructions: run `kb get <design>`
- A tk ticket id: run `tk get <id>`. A path is a legacy design-profile ticket
- A design still held in tk, which `tk design get <id>` finds and `tk get` does not, or whose path is under a tk scope's `design/`: stop, and tell the owner to move it to the design store first.
- Any other path: a legacy design-profile ticket or an unmanaged design file. Use it
- Neither, and this session decomposed a design: trace that design
- Otherwise: ask

Read the design. A design document must be `decomposed`, which `kb meta get <design> status` prints. `draft` or `accepted`: stop and point the owner at the decompose task (`kb get tfbphc5kts`). `superseded`: stop and say so. A legacy design-profile ticket or an unmanaged file has no design status.

On a design document, `tk get` each id that `kb meta get <design> produces` prints. An empty `produces` list: stop. Do not invent a breakdown. A legacy design-profile ticket or an unmanaged file has no `produces` list. The owner names the tickets. If they have not, ask.

Read each ticket's status. Edit only a ticket in `draft`, `backlog`, or `todo`. Work has not started on those. An unmanaged ticket file has no status and is editable. For any other ticket, do not edit it:

- `done`, `cancelled`, or another terminal status: name the miss and propose a new ticket under the new-ticket pause below
- Any other status: name the miss in the Report and leave it for the owner

Before the first edit to a ticket, load the ticket writing guide when this session has not loaded it:

```bash
kb get z6dypgmqyz # p3bot:guides/ticket/writing
```

## Passes

Repeat passes until a pass changes nothing important. Important means a fresh agent on that ticket would miss a design constraint or behaviour.

A pass is one run through both lenses, in order:

1. Inventory the design statements that change the work. Point each at the ticket and the place in that ticket that carries it. Write each miss into that ticket
2. Re-read the tickets edited in this pass. Check the inventory against the text just written, and fix the text where it falls short

Each pass ends with one line per change. The next pass treats that list as done.

Extend an editable ticket as part of the pass. Edit only under the H1. Do not hand-edit the fence.

Pause before creating a new ticket. A new ticket changes the breakdown the owner approved. On approval, when `command -v tk` succeeds and they did not ask for an unmanaged path, `tk create` in the scope of the repository the ticket changes. `--scope` is the scope name, not a ticket id. If the scope is not clear, ask. Fill under the H1. On a design document, `kb meta add <design> produces <full-ticket-id>` once that ticket exists. Otherwise use the writing guide's unmanaged File Placement.

The design stays `decomposed`. Do not mark it `draft` or `accepted`. New tickets stay at the status `tk create` gave them. Do not mark them `todo`.

## Report

When the passes stop, report to the owner:

- Tickets edited, with one line per change
- Tickets created, and new tickets proposed but not approved
- Misses in tickets that were not editable, by ticket and status
- Open questions named but not mapped to a ticket
- Design statements with no owning ticket, and why
