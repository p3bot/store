# Focus

## Summary

Warning: this design is incomplete and is not ready to decompose or build. The shape below is agreed in outline, and the Open Questions must be settled first. The owner has chosen not to build it yet.

A focus is a named, machine-local view of the stores. It is registered for one or more directories on the machine, and holds rules that each narrow one store directory to some of its subdirectories. `kb list` and `kb search`, run in or below a registered directory, leave out what the rules exclude and say so on stderr. `--focus <name>` picks a focus from anywhere, and `--focus none` turns it off for one command. The filter is generic and belongs in `x`, which knows nothing of focuses or the cwd. kb holds the configuration, chooses the focus, and prints the notice.

## Problem

A store shared by many projects holds documents that matter to one of them, such as the designs of each repository. An agent in one repository gets every project's designs in its listings and searches, which costs context and pushes relevant rows off the page: `kb search` prints 10 rows by default.

`tk` solves this for tickets. Run in a directory that belongs to a scope, it shows the tickets of that scope only. kb has no equivalent.

The `p3doc` store is small today, and its `designs/` holds only `kb/` and `x/`, so a focus on those two would exclude nothing yet. Many more documents are expected, which is when the need becomes real.

## Goals and Non-Goals

Goals:

- In a registered directory, a listing or search leaves out the configured noise with no flag
- Shared directories, such as `guides/` and `tasks/`, stay visible without being configured
- In a directory with no focus, every document is covered, as now
- Nothing is hidden silently: an agent can tell that rows were excluded, and how to see them

Non-Goals:

- Access control. A focus is a view, and any document can still be read by its address
- Changing what an address, an id, or a fragment of a path means, or where a write goes
- Sharing a focus between machines through a store
- An environment variable that selects a focus. It would be a third and less visible way for one to apply, and the flag covers the need
- Searching one directory only. That would be a flag of its own, which the filter in `x` could support

## Current State

- `AGENTS.md` of kb says that no store is ever chosen from the cwd. The cwd's git remote only orders the candidates of an ambiguous input
- `kb search` can be limited to stores with `--store`, and not to directories. `docstore.SearchRequest` has the same limit
- `docindex` gathers every match, then cuts a page and binds the cursor to the query, the stores, and their state. kb sees one page and the total
- `p3doc:designs/kb/list` replaces the directory argument of `kb list` with a filter, and `--recursive` with `--tree`. It is decomposed, and its kb part is not built. Focus builds on that behaviour
- kb's `config.cue` holds the settings of the whole machine as single values, set with `kb config set <key> <value>`. It has no lists
- `tk` chooses a scope by `--scope`, then `TK_SCOPE`, then the longest registered directory that holds the cwd

## Proposed Design

### A focus

A focus has a name, the machine directories it applies to, and its rules. This shows the content, not a file format:

```text
focus kb
  directories  ~/Projects/p3bot-org/kb
  within p3doc:designs/  keep kb/, x/
```

- Several directories can share one focus
- `none` is reserved and cannot be the name of a focus
- It is called a focus and not a scope, since agents use both tools and a tk scope is where tickets live

### Rules

A rule names a store directory, `within`, and the subdirectories of it to `keep`.

- A document below another subdirectory of `within` is excluded
- A document directly in `within`, such as `p3doc:designs/overview`, is kept, since it is probably about every project
- Everything outside `within` is unaffected, in that store and in every other

`within` is explicit and never inferred from the parent of a kept directory. Inferred, adding `p3doc:guides/` to a focus would narrow the whole store, and hide `designs/` and `tasks/`.

A new subdirectory of `within` is therefore excluded until it is kept, and a new directory anywhere else is visible at once.

### Choosing the focus

The first of these applies, and two are never combined:

1. `--focus <name>`, or `--focus none` for no focus
2. The focus with the longest registered directory that is the cwd or holds it
3. No focus

- An unknown name is refused, and the error lists the names that exist. Falling back to every document would let a typing mistake pass for a focused result
- `--focus none` succeeds everywhere, also where no focus applies
- The value is a name, never an address. `--focus p3doc:designs/kb/` could mean that directory only, or `designs/` narrowed to it

A git worktree outside the registered directories has no focus by its path, and shows everything. `--focus kb` applies one there.

### Commands

Only `kb list` and `kb search` use a focus and take the flag. Reads by address, id, or fragment, writes, locks, and sync never do.

A listing that names an excluded directory shows it in full, since it was asked for by name. With the focus above:

| Command | Result |
| --- | --- |
| `kb list p3doc:designs/` | `kb/`, `x/`, and the documents directly in `designs/`, with a notice of what was excluded |
| `kb list p3doc:designs/tk/` | Everything in it |
| `kb list p3doc:guides/` | Everything, with no notice |
| `kb search token` | Every match except those in other subdirectories of `designs/`, with a notice |
| `kb search token --focus none` | Every match |
| `kb get p3doc:designs/tk/login` | The document, as now |

### Notice

stderr names the focus, how much it excluded, and how to include it:

```text
focus: kb; 4 matches excluded, use --focus none to include them
```

The count is essential. An agent that finds nothing and does not know that matches were excluded can write a duplicate design, or report that no standard exists.

A kept directory that no longer exists, because it was moved or its last document was deleted, is reported, so that a result is not quietly empty.

### Where it is built

- `x`: a list and a search take the rules as a generic filter and return the number of results excluded. The filter has to run where the page, the total, and the cursor are made. The cursor is bound to the rules, so `--next` under another focus is refused
- kb: the configuration, the choice of focus, the flag, and the notice

The rule in kb's `AGENTS.md` changes to say that the cwd never changes what an address means or where a write goes.

## Alternatives Considered

- A focus as a list of the only directories shown. Shared directories such as `guides/` would vanish unless every focus listed them, and a new one would be missed
- `within` inferred from the parent of each kept directory. It is less to configure, but one top-level entry narrows a whole store
- Filtering in kb. Pages would be short, and totals and cursors wrong, since kb sees only one page
- `--all` to turn a focus off. Beside `--limit`, `--next`, and the flags for depth, it reads as every row or every level
- `--no-focus` to turn a focus off. It is clear, but cannot select a focus, which a worktree or a parent directory needs
- A focus with no name, keyed by its directory. It could not be selected from elsewhere or shared by several directories

## Tradeoffs

- The same command gives different results in different directories. The notice makes this visible, and costs a line of stderr on each narrowed result
- A focus must be maintained. A subdirectory added to `within` is excluded until someone keeps it, and the count is the only sign
- It is set up again on each machine
- It helps only where a store groups documents by project in subdirectories. This design assumes that layout

## Risks and Mitigations

- An agent takes an excluded document for one that does not exist. The notice gives the count and the flag. An agent that ignores stderr can still be misled, and that risk is accepted
- A focus goes out of date as a store is reorganised. Missing kept directories are reported

## Rollout

Build the kb part of `p3doc:designs/kb/list` first, since both change what `kb list` covers. Then release the filter in `x`, and then build focus in kb. With no focus configured, nothing changes.

## Open Questions

These are not settled. Each needs the owner's decision before this design is accepted.

1. Configuration commands. `kb config` saves single values, so a focus probably needs commands of its own, such as `kb focus set`. Their names, arguments, and output are not designed
2. Storage. Whether focuses are in `config.cue` or a file of their own, and what a focus that is not valid does to `kb list` and `kb search`
3. Filters of `kb list`. How a focus applies to a filter with no colon, to a prefix such as `p3doc:des`, and to `--tree`. In particular, whether an excluded match counts when a single match is opened
4. No rows left. When every match of a list filter is excluded, whether that is `NOT_FOUND` with its own message or an empty success with the notice
5. The count. Whether a listing counts excluded rows or excluded documents, and whether a notice is printed when a focus applies and excludes nothing
6. `kb search --store`. Whether naming a store leaves the focus in force, as `kb list <store>:` would
7. Limits of a rule. Whether `within` can be the top of a store, whether `keep` can name a directory more than one level down, and how rules in the same focus that overlap combine
8. Stale references. What happens when the store of a rule is not registered, its alias changes, or a directory seems missing only because the clone is old
9. Machine directories. Whether symlinks are resolved, whether two focuses can claim the same directory, and what happens when the cwd cannot be read
10. Whether the filter in `x` needs a design of its own in `p3doc:designs/x/`, since `x` owns that behaviour

## References

- `p3doc:designs/kb/list`: the filter and `--tree` of `kb list`, which this builds on
- `https://github.com/p3bot/tk`, `internal/resolve`: how tk chooses a scope from a flag, the environment, and the cwd

## Progress

### Remaining

- Settle the Open Questions, and move each answer into the section that owns it
- Design the configuration commands, and the filter of `x`
- Check Current State again, since `x` and kb will have changed
- Remove the warning in the Summary, have the design reviewed, and ask the owner to accept it

### Next action

None until the owner takes the design up again. Then start with Open Questions 1, 3, and 7, which shape the rest.
