# Discuss a Design

Brief first. Then work with the user on whatever follows.

The design is a design document, a legacy design-profile ticket, or a leftover unmanaged design document.

## Sync

Sync applies only to a legacy design-profile ticket in a tk scope. When `tk pulse mode` is `tk-driven`, run `tk sync` before `tk get`, and again after body edits. Skip on repo-driven and plain-files. If sync needs-attention, stop.

Do not run `tk doctor` unless `tk get` fails.

## Identify

When this task is fetched from `tasks:ticket/discuss` with a path already resolved, skip this section and use that path.

Identify the design from the user's instructions. If they named a kb address or document id, run `kb get <design>`, and `kb meta get <design> status` for its status. If they named a tk ticket id, run `tk get <id>` for a legacy design-profile ticket. If they named a path, use it. A design still held in tk, which `tk design get <id>` finds and `tk get` does not, or whose path is under a tk scope's `design/`: stop, and tell the owner to move it to the design store first. If they asked you to find it, look where they pointed, or run `kb search <terms>`. Otherwise ask.

## Brief

Read the design thoroughly. Look at the code it touches. Check whether the design is already built or redundant: the code already does it, another design or ticket covers it, or the need has gone.

```bash
kb get uhhebe7ssp # p3doc:guides/design/writing
```

Brief against that guide's Document section. This is a brief, not a review. Do not raise findings; soundness is the design review task.

If Goals and Non-Goals, Proposed Design, or Alternatives Considered is empty, the design is not yet designed. Say so plainly at the top of the brief.

Then report:

### Summary

A simple explanation of the solution and its shape.

### Where it stands

The status from `kb meta get <design> status`: `draft`, `accepted`, `decomposed`, or `superseded`. For `decomposed`, the tickets in `kb meta get <design> produces` and whether they are done. A legacy design-profile ticket or an unmanaged document has no design status. Say which.

### Why it is needed

The problem the design solves, checked against the current code. Whether it is still real.

### Current state

Whether the document's Current State still matches the code. Name any drift.

### Already done or redundant

Whether the design is already built, covered elsewhere, or still needed. If already built, say where.

### Open decisions

The Open Questions and any choice the document leaves unsettled, each with the option you would take.

### Recommendation

Whether to keep designing, review it, accept and decompose it, supersede it, drop it, or something else, and why.

## After the brief

Stay with the user. Discuss. Update the file only after they approve the change. Edit a design document through `kb checkout <design>`, and save it with `kb checkin <path>`. Follow the loaded design writing guide. When the shape is still open, run that guide's design session against the design. On a legacy ticket, edit under the H1 and do not hand-edit the fence.

When the discussion settles decisions the document lacks:

```bash
kb get rp8dwn779r # p3doc:tasks/design/cover
```

Do not change the design's status. Accepting is the owner's decision, and decompose records it when the owner accepts there. Leave a legacy design-profile ticket's status unchanged.

When they want a soundness review:

```bash
kb get w7aq56fjse # p3doc:tasks/design/review
```

When the owner accepts and wants tickets:

```bash
kb get tfbphc5kts # p3doc:tasks/design/decompose
```
