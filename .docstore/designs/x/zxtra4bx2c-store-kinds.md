# Store Kinds

## Summary

`docstore` manages stores of any kind of text document, not only markdown. Each store declares its kind in its `config.cue`: a name, a file extension, and how titles are read. A store is a directory in a repository, so one repository can hold documents, tickets, and scripts as separate stores. Every tool built on `docstore` shares one list of stores on a machine, with one clone and one index. Each tool reads and changes only its own kind. Links between documents, and the management of stores, work across every kind.

## Problem

kb is the only tool on `docstore`. tk, oi, and start are to follow, and tickets, scripts, and documents must refer to each other: a ticket names the design it came from, a design names the tickets it produced, a script reads prose. Two things in `docstore` prevent that:

- It assumes one directory, `.docstore/`, one extension, `.md`, and one store in each repository
- It gives each tool its own list of stores, so tk could not see that a design exists

Settling this while kb is the only consumer, on one machine, costs least.

## Goals and Non-Goals

Goals:

- A tool defines its kind, and `docstore` holds no rule that is only true of markdown documents
- One repository can hold several stores
- A store registered once is known to every tool
- A document can link to one of any kind, and any tool can check that the target exists
- A tool never shows, changes, or runs a document of another kind, and says what the document is when given one

Non-Goals:

- Compatibility with stores, state, or binaries from before this change. One machine uses kb
- Several extensions in one store
- Binary documents. A binary file is an attachment
- Moving tk, oi, or start onto `docstore`. Each needs its own design
- Creating the ticket and script stores of p3bot, `p3tk` and `p3scr`. They come later, with those tools
- History and restore of documents

## Current State

- `docformat.StoreDir` is the constant `.docstore`, and `documentExt` is the constant `.md`. `docstore` also tests for `.md` in several places
- `docindex` takes a title from the first level-one markdown heading, with one function called in one place
- A registry entry has a key, a name, an optional alias, a backend, and a repository. `Register` treats a repository that is already registered as the same store, so a repository holds one store
- Each store has its own bare repository, a blobless clone for a hosted one, at a path made from its key
- `DefaultLayout(env, name)` gives a tool its own config, data, and state directories, and an agent root of `~/.agents/p3bot/<name>`. kb passes `kb`. Tools that pass one name share stores, and tools that do not are to each other as separate machines
- The state has one format version for each Layout. An older binary refuses a newer one with `UPGRADE_REQUIRED`
- `DecodeConfig` is closed: an unknown key makes a config invalid. `CheckoutConfig` still opens an invalid config for editing
- Ids are unique across stores, relations hold ids, and back-links are already read from every registered store
- The `p3bot` installer keeps its own `config.cue` in `~/.config/p3bot`

## Proposed Design

### Kind

A store's `config.cue` declares that it is a store, and its kind. Both are required:

```cue
format: "docstore"
name: "p3scr"
kind: {
	name:      "script"
	extension: ""
	title:     "none"
}
```

- `format` always has this value. It is how a store is told from another program's `config.cue`
- `kind.name` is what the tools match on: `document`, `ticket`, `script`
- `kind.extension` is that of every document in the store, with its dot, or empty for none
- `kind.title` is `markdown`, the first level-one heading, or `none`

The kind is data in the store, not only an argument from the tool, because any tool may be the one that indexes a store. kb must be able to index a ticket store exactly as tk would.

A tool passes `docstore` the definition of its own kind: the values above, which are written to a new store, the content of a new document's file, and whether editing copies are executable. The last two matter only to the tool that owns the kind, so they are not saved.

There are no defaults. A tool that leaves out the name is refused, as is a config with no kind.

Once a store has a kind, a config checkin that changes any part of it is refused, since a new extension would leave every document in the store unrecognised. Adding the kind to a config that has none is allowed.

A store is always read by the kind in its own config. A tool is refused a store whose kind has the name of the tool's own and another extension or title rule, because one of the two is wrong and neither can be assumed.

### Store and repository

A store is a repository and a directory at its root. Whoever creates the store chooses the directory, such as `.docstore`, `docs`, or `.tickets`, and must name it: there is no default, and the name says nothing about the kind. Each store has its own `config.cue`, metadata fields, and lock policy.

- A registry entry records the directory. Stores in one repository share one clone
- Registering a repository registers every store in it, whichever tool does it. One command then works from any tool, also as the fix for a missing store
- Stores are found by content, since a directory can have any name. A store is a directory at the root of the repository that holds a `config.cue` with `format: "docstore"`. Deeper directories are not searched, so a store kept as an example or a test fixture is not taken for one
- A `config.cue` that has the `format` value and is otherwise invalid is reported as a broken store. One without the value is not a store, and is passed over
- Registering a repository again adds the stores that are new in it, and corrects the directory of one that was moved, which its name identifies. The others are left as they are
- A sync that finds a store that is not registered says so, and never registers it
- Creating a store in a repository that already holds others adds a directory to it. A directory that already exists is refused
- Store names are unique on a machine, whatever the kind and repository, so an address means one store in every tool. A second store of the same name needs an alias, as now
- Whatever is kept for a store and names only its repository today, such as sync state and the check on a changed lock driver, covers the stores that share the clone

### One list of stores

Every tool uses one Layout, named `docstore`. It is not named `p3bot`, because the installer owns that directory. Each tool keeps its own settings in its own config directory, so kb's stay in `~/.config/kb/config.cue` while the registry moves from there to `~/.config/docstore/registry.cue`. Editing copies are under `~/.agents/p3bot/docstore/`, which an agent permission for `~/.agents/p3bot` already covers.

A shared Layout gives one registry, one index, and one set of checkouts, so a document has at most one live checkout on a machine whichever tool made it.

### What each tool can do

A tool works with one kind, for reading and for changes. Links and store management cross kinds.

| Operation | Stores covered |
| --- | --- |
| List, search, and resolve a path fragment | The tool's own kind |
| Read, create, check out, and every other change | The tool's own kind |
| Run, in oi | The tool's own kind |
| Relations and back-links | Every kind. A linked document is shown by its address, title, and kind, never its text |
| Register, forget, sync, doctor, and the store's config | Every kind |

Given the id or address of another kind, a tool refuses and says what it is, never that it was not found:

```text
Error: tk4m9x2pqa is a ticket, in store p3tk, not a document
  Fix:  run tk get tk4m9x2pqa
```

`docstore` reports the kind, and each tool words the fix. `x` therefore does not know which tool serves a kind.

Two tools can serve one kind. start reads documents, as kb does, and is expected to use the module directly and not run kb.

Store management crosses kinds because a tool must be able to repair what it reports, such as a missing store that another one depends on.

## Alternatives Considered

- A list of stores for each tool. Each could be upgraded alone, and scripts would stay out of `kb search` with no filter. It lost because a tool could not check a relation into another tool's store or tell whether that store is registered, every store would be registered and cloned once for each tool, and two tools could check out one document
- One store for everything, with documents, tickets, and scripts as top-level directories. It needs the least code. It lost because a store has one set of metadata fields, and the `status` of a ticket and of a design take different values
- The shared Layout under the installer's name, `p3bot`, or in a directory below it. All of p3bot would be in one place, but two programs would own one directory, and clearing the installer's files could delete the only copy of a local store
- The kind known only to the tool that passes it, with a title function. It lost because a shared index is built by whichever tool reads first, which could not title another tool's documents
- A fixed table of kinds in `x`. A new kind would need a release of `x` before any tool could use it
- A fixed directory for each kind, or one that the tool sets. Stores could be found by name alone. It lost because the user should decide how their repository is laid out, and one kind could then have only one store in a repository
- Registering only the running tool's kind, or asking for a store's name when there are several. Neither adds a store that was not asked for. The first registers one repository once for each tool, and leaves kb unable to fix a missing ticket store. The second adds a step to every registration
- Reading any kind by id from any tool. An agent could follow a link without changing tools, and could read a ticket on a machine without tk. It lost because each tool shows its own kind better than raw text does, and one rule for reading and changing is simpler than a table of exceptions
- Changing any kind from any tool. It lost because a tool has rules of its own, such as oi ending the approval of a changed script, which another tool would not apply
- One repository for each kind, with no directory setting. It would keep a store equal to a repository, but forces three repositories on every project that wants all three

## Tradeoffs

- A ticket cannot be read on a machine without tk, nor a script without oi. The error says which tool is needed
- Tools are upgraded together. A state format change made by one tool stops an older build of another with `UPGRADE_REQUIRED`. This is a continuing cost, accepted because the `p3bot` installer can update all of them
- Every tool indexes every kind, so a first read after a sync can do work for stores the tool does not list
- Stores in one repository share its access rules, history, and branch. Scripts that agents run are safer in a repository of their own, since anyone who can push a document could otherwise change them
- Stores in one repository contend for one branch, so a write in one can make a write in another try again

## Cross-Cutting Concerns

- Security: a document of one kind is never treated as another. oi must refuse to run anything whose store does not declare the script kind
- Reliability: a damaged registry or index now stops every tool, not one. The index is still rebuilt from the clones

## Risks and Mitigations

- A push made with git directly changes a store's kind, which the checkin refusal cannot stop. The tool that owns the kind then refuses the store, and doctor reports the mismatch when that tool runs it
- A place that assumes one store for each repository is missed, and two stores share state they should not. Tests hold two stores of different kinds in one repository for every operation
- Code outside `docformat` still tests for `.md`. The extension is removed as a constant, so what depends on it does not compile

## Rollout

1. Kinds and the directory setting in `x`
2. Several stores in one repository, and finding and registering all of them
3. The shared Layout, with kb moved to it

The owner adds `format` and `kind` to the one existing store, `p3doc`, by hand after the tickets are built. No ticket covers it. It belongs right before the switch to the new kb: today's kb refuses every write to a store with a key it does not know, and the new one cannot register a store without them. kb's old state is not migrated: end every live checkout first, and register the store again after.

## References

- `doc/docstore`, `doc/docformat`, and `doc/docindex` in `github.com/p3bot/x` at v0.18.0
- `oi-ydtv`, Script Runner and Agent Approval: the origin of `Kind` and of a store as a repository and a directory. It is out of date, and this design replaces what it says about `docstore`, its separate Layout included

## Follow-up

- x: the kind in `config.cue`, and removal of the fixed directory and extension
- x: a store as a repository and a chosen directory, with a shared clone, and finding and registering every store in a repository
- x: one kind for each tool in every read and change, with the error for another kind, and the kind of each linked document
- kb: a required directory argument for `kb store init`, whose name stays
- kb: refuse a document of another kind with a fix that names the tool for it
- kb: pass its kind, use the shared Layout, and correct the paths in its README, `AGENTS.md`, help, and skill
