# Store Kinds

## Summary

`docstore` manages stores of any kind of text document, not only markdown. Each store declares its kind in its `config.cue`: a name, a file extension, and the syntax of its text. A store is a directory in a repository, so one repository can hold documents, tickets, and scripts as separate stores. Every tool built on `docstore` shares one list of stores on a machine, with one clone of each repository and one index. Each tool reads and changes only its own kind. Links between documents, and the management of stores, work across every kind.

## Problem

kb is the only tool on `docstore`. tk, oi, and start are to follow, and tickets, scripts, and documents must refer to each other: a ticket names the design it came from, a design names the tickets it produced, a script reads prose. Two things in `docstore` prevent that:

- It assumes one directory, `.docstore/`, one extension, `.md`, and one store in each repository
- It gives each tool its own list of stores, so tk could not see that a design exists

Settling this while kb is the only consumer, on one machine, costs least.

## Goals and Non-Goals

Goals:

- A tool defines its kind, and `docstore` applies a markdown rule only to a store that declares markdown
- One hosted repository can hold several stores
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
- Each store has its own bare repository, a blobless clone for a hosted one, at a path made from its key. Its lock file and sync record are the store's too, and forgetting the store deletes the repository here
- Code relies on a clone always holding the blob of `config.cue` at its branch, so a sync fetches that blob before it moves the branch. It fetches only that of its own store
- A lock is the ref `refs/locks/<id>` in the store's repository. It names no store, and a listing of a store's locks returns every lock in the repository
- `DefaultLayout(env, name)` gives a tool its own config, data, and state directories, and an agent root of `~/.agents/p3bot/<name>`. kb passes `kb`. Tools that pass one name share stores, and tools that do not are to each other as separate machines
- The state has one format version for each Layout. An older binary refuses a newer one with `UPGRADE_REQUIRED`
- `DecodeConfig` is closed: an unknown key makes a config invalid. `CheckoutConfig` still opens an invalid config for editing
- Ids are unique across stores, relations hold ids, and back-links are already read from every registered store
- Each tool passes `docstore` its settings. kb saves those for one store, which are read-only, the sync age, and the commit author, in its own `config.cue` under the store's name or alias, and has code to find which of them a change of alias or a forget affects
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
	syntax:    "plain"
}
```

- `format` always has this value. It is how a store is told from another program's `config.cue`
- `kind.name` is what the tools match on: `document`, `ticket`, `script`
- `kind.extension` is that of every document in the store, with its dot, or empty for none
- `kind.syntax` is `markdown` or `plain`, and says what language the text is in. Every rule that depends on the language follows from it. A markdown document's title is its first level-one heading, and a plain one has no title. `document-includes` adds the rules for includes

The kind is data in the store, not only an argument from the tool, because any tool may be the one that indexes a store. kb must be able to index a ticket store exactly as tk would.

A tool passes `docstore` the definition of its own kind: the values above, which are written to a new store, the content of a new document's file, and whether editing copies are executable. The last two matter only to the tool that owns the kind, so they are not saved.

There are no defaults. A tool that leaves out the name is refused, as is a config with no kind.

Once a store has a kind, a config checkin that changes any part of it is refused, since a new extension would leave every document in the store unrecognised. Adding the kind to a config that has none is allowed.

A store is always read by the kind in its own config. A tool is refused a store whose kind has the name of the tool's own and another extension or syntax, because one of the two is wrong and neither can be assumed.

### Store and repository

A store is a repository and a directory at its root. Whoever creates a store in a hosted repository chooses the directory, such as `.docstore`, `docs`, or `.tickets`, and must name it: there is no default, and the name says nothing about the kind. Each store has its own `config.cue`, metadata fields, and lock policy.

- Only a hosted repository can hold several stores. A local store has a repository of its own, as now, and `docstore` names its directory after the store. Forgetting a local store therefore still deletes its documents
- The registry holds repositories, each with its stores inside. Stores in one repository share one clone
- Registering a repository registers every store in it, whichever tool does it. One command then works from any tool, also as the fix for a missing store
- Stores are found by content, since a directory can have any name. A store is a directory at the root of the repository that holds a `config.cue` with `format: "docstore"`. Deeper directories are not searched, so a store kept as an example or a test fixture is not taken for one
- A `config.cue` that has the `format` value and is otherwise invalid is reported as a broken store. One without the value is not a store, and is passed over. One that cannot be parsed does not show whether it has the value, so it is reported as possibly a broken store
- Registering adds every store that can be added, and reports each that cannot, such as a broken one or one whose name is taken, with its fix. The command then ends with an error, as a sync of several stores does, and running it again adds the rest. When none can be added, no entry or clone is left
- An alias given to a registration names the store it is for, as `--alias <store>=<alias>`, and can be repeated. A fork has the same store names as its original, so every store in it can need one
- Registering a repository again adds the stores that are new in it, and corrects the directory of one that was moved, which its name identifies. A store counts as moved only when its recorded directory no longer holds it. The others are left as they are
- The sync command names each store of the repository that is not registered, says that adding it is the user's decision, and never registers it. A read that syncs first says nothing of it, since the store may have been left out on purpose
- Registering a repository again also adds back a store that was forgotten from it
- Creating a store in a repository that already holds others adds a directory to it. A directory that already exists is refused
- Store names are unique on a machine, whatever the kind and repository, so an address means one store in every tool. A second store of the same name needs an alias, as now
- A lock is the ref `refs/locks/<store>/<id>`, with the store's own name, which never changes. A store therefore sees only its own locks, including one on a document still being created, which no index can match to a store
- Two stores in one repository cannot have the same name, since their locks would mix. Creating the second is refused, and when a registration finds two that are new, both are reported as broken
- A config checkin that changes the lock driver is refused while the repository holds any lock, whichever store it belongs to

What is kept on a machine is divided by what it describes, so that nothing about a repository is held twice:

| Belongs to | What |
| --- | --- |
| Repository | Its key, backend, address, and id on the host; the clone; the lock file; the sync record, with this machine's last write |
| Store | Its key, name, alias, directory, and settings; its checkouts; its files copied out for reading; its partition of the index |

- One lock file for each repository replaces the one for each store, and guards the clone and the state of every store in it. The order of locks stays the same: Layout, then repository
- Whatever moves the clone's branch first fetches the `config.cue` of every registered store in the repository, so that the clone always holds them all
- A sync covers the repository, so a read of several of its stores asks the host once. A read syncs when the last sync is older than the sync age set for any store it covers
- Forgetting a store removes only what belongs to it. The clone and the repository's entry go with its last registered store

### One list of stores

Every tool uses one Layout, named `docstore`. It is not named `p3bot`, because the installer owns that directory. Each tool keeps the settings that are its own, or that apply to the whole machine, in its own config directory, so kb's stay in `~/.config/kb/config.cue` while the registry moves from there to `~/.config/docstore/registry.cue`. Editing copies are under `~/.agents/p3bot/docstore/`, which an agent permission for `~/.agents/p3bot` already covers.

A shared Layout gives one registry, one index, and one set of checkouts, so a document has at most one live checkout on a machine whichever tool made it.

The settings of one store on this machine are read-only, the sync age, and the commit author. They are part of the store's registry entry, so every tool obeys them, and they override what a tool sets for the whole machine. They describe the store and not the tool: doctor tests writing to a store of any kind, and any tool can edit a store's config, so a store marked read-only in one tool must be read-only in all.

- They stay with the store when its alias changes, and go when it is forgotten
- A store must be registered before it can have any
- A tool sets them through `docstore`. In kb, `kb config set stores.<name>.<setting> <value>` keeps its form

### What each tool can do

A tool works with one kind, for reading and for changes. Links and store management cross kinds.

| Operation | Stores covered |
| --- | --- |
| List, search, and resolve a path fragment | The tool's own kind |
| Read, create, check out, and every other change | The tool's own kind |
| Run, in oi | The tool's own kind |
| List, show, and force-release locks | The tool's own kind |
| Relations and back-links | Every kind. A linked document is shown by its address, title, and kind, never its text |
| Register, forget, sync, doctor, and the store's config | Every kind |

Given the id or address of another kind, a tool refuses and says what it is, never that it was not found:

```text
Error: tk4m9x2pqa is a ticket, in store p3tk, not a document
  Fix:  run tk get tk4m9x2pqa
```

`docstore` reports the kind, and each tool words the fix. `x` therefore does not know which tool serves a kind.

Two tools can serve one kind. start reads documents, as kb does, and is expected to use the module directly and not run kb.

No tool has an exception for templates or guides. The guides for writing tickets are documents, which an agent reads with kb. If tk later fills a new ticket from a template, its own design decides where templates live, among the places tk can read. `docstore` needs nothing for it, since a tool already supplies the content of a new document's file.

Store management crosses kinds because a tool must be able to repair what it reports, such as a missing store that another one depends on.

Doctor reports an old lock of any kind. The fix for one of another kind names the tool that serves it, since releasing a lock ends an edit in that tool.

## Alternatives Considered

- A list of stores for each tool. Each could be upgraded alone, and scripts would stay out of `kb search` with no filter. It lost because a tool could not check a relation into another tool's store or tell whether that store is registered, every store would be registered and cloned once for each tool, and two tools could check out one document
- One store for everything, with documents, tickets, and scripts as top-level directories. It needs the least code. It lost because a store has one set of metadata fields, and the `status` of a ticket and of a design take different values
- The shared Layout under the installer's name, `p3bot`, or in a directory below it. All of p3bot would be in one place, but two programs would own one directory, and clearing the installer's files could delete the only copy of a local store
- The kind known only to the tool that passes it, with a title function. It lost because a shared index is built by whichever tool reads first, which could not title another tool's documents
- A key for the title rule alone, `kind.title`. It lost because includes also depend on whether the text is markdown, and a title rule does not say that. Both keys together would allow a plain store with markdown titles, which makes no sense
- The first comment of a script as its title. A link from another store would show more than the script's name. It lost because scripts are to have a description in their metadata, which the comment would repeat and drift from, the first comment is often a linter directive or a licence, and each language needs its own comment rule
- A fixed table of kinds in `x`. A new kind would need a release of `x` before any tool could use it
- A fixed directory for each kind, or one that the tool sets. Stores could be found by name alone. It lost because the user should decide how their repository is laid out, and one kind could then have only one store in a repository
- Registering only the running tool's kind, or asking for a store's name when there are several. Neither adds a store that was not asked for. The first registers one repository once for each tool, and leaves kb unable to fix a missing ticket store. The second adds a step to every registration
- A notice of an unregistered store from every sync, those before a read included. New stores would be noticed soonest, but a store left out on purpose would be announced again and again, and an agent could act on it and add the store back
- A record of the stores that were forgotten, so that they are never named. It adds state, and a rule for clearing it, for an uncommon case
- Settings for one store kept by each tool. A store made read-only in kb, as its README advises for a token that can only read, would fail the write test of every other tool's doctor, and those tools could still change its config. Sharing read-only alone would fix both, but leave the settings of a store in two places under two sets of rules
- Several stores in a local repository. It has no address, so a store forgotten from it could not be registered again, and its documents would stay out of reach until the last store there was forgotten and the repository deleted. Sharing a repository gives stores one remote, one set of access rules, and one history, and a local repository gains almost nothing from that
- Registering all the stores of a repository or none. The result is simpler to describe, but one broken store, such as a bad push to the scripts, would keep a new machine from the documents beside it
- Reading any kind by id from any tool. An agent could follow a link without changing tools, and could read a ticket on a machine without tk. It lost because each tool shows its own kind better than raw text does, and one rule for reading and changing is simpler than a table of exceptions
- An exception that lets a tool read a named document of another kind, such as tk a ticket template in a document store. The template could sit beside the guides, but every tool would have a way around the rule, and creating a ticket would need the document store registered
- Changing any kind from any tool. It lost because a tool has rules of its own, such as oi ending the approval of a changed script, which another tool would not apply
- One repository for each kind, with no directory setting. It would keep a store equal to a repository, but forces three repositories on every project that wants all three
- The store recorded inside the lock, with the ref left as it is. Each listing would still read every lock in the repository, and one that cannot be read would belong to no known store
- Locks left as they are, with each id matched against every store. A document still being created is in no store yet, so its lock would look like an orphan, and doctor would point the user to its release
- One registry entry for each store, each naming the repository, over a shared clone. The format changes less, but every operation on the clone must look after the other stores. A sync for one store would leave the clone without the `config.cue` of another, and two stores under their own lock files could lose the record of this machine's last write
- A clone for each store, also within one repository. It needs the least code, since a store and its clone stay one thing. It lost because each store syncs on its own: a sync of `p3doc` takes about 1.2 seconds, nearly all of it two requests to GitHub, and a read by id covers every store, so each further store in the repository adds that again

## Tradeoffs

- A ticket cannot be read on a machine without tk, nor a script without oi. The error says which tool is needed
- A store that someone adds to a repository goes unnoticed on other machines until the sync command is run there
- Settings for a store cannot be saved before it is registered, and are lost when it is forgotten
- A machine can hold only some of a repository's stores after a registration that partly failed. The error names each one left out
- Tools are upgraded together. A state format change made by one tool stops an older build of another with `UPGRADE_REQUIRED`. This is a continuing cost, accepted because the `p3bot` installer can update all of them
- Every tool indexes every kind, so a first read after a sync can do work for stores the tool does not list
- Local stores cannot be grouped in one repository
- Stores in one repository share its access rules, history, and branch. Scripts that agents run are safer in a repository of their own, since anyone who can push a document could otherwise change them
- Stores in one repository contend for one branch, so a write in one can make a write in another try again
- The registry, the lock files, and the sync record change shape, which touches most of `docstore`. The cost is paid once, and no old state is migrated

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

The owner adds `format` and `kind` to the one existing store, `p3doc`, by hand after the tickets are built. No ticket covers it. It belongs right before the switch to the new kb: today's kb refuses every write to a document of a store with a key it does not know, and the new one cannot register a store without them. Today's kb still accepts a config checkin that removes the keys, as the fix it prints suggests, so no session may use it once they are added. kb's old state is not migrated: end every live checkout on every machine first, and register the store again after, then set any alias and settings of the store again. A local store cannot be registered, so its documents stay in the old state. Ending the checkouts also removes their locks, which are of the old form that the new kb does not read.

## References

- `doc/docstore`, `doc/docformat`, and `doc/docindex` in `github.com/p3bot/x` at v0.18.0
- `kb get as5nemd4rc` (document-includes): the include rules that follow from the syntax
- `oi-ydtv`, Script Runner and Agent Approval: the origin of `Kind` and of a store as a repository and a directory. It is out of date, and this design replaces what it says about `docstore`, its separate Layout included

## Follow-up

- x: the kind in `config.cue`, and removal of the fixed directory and extension
- x: the registry of repositories and their stores, with the clone, lock file, and sync record of each repository
- x: a store as a repository and a chosen directory, and finding and registering every store in a repository
- x: one kind for each tool in every read and change, with the error for another kind, and the kind of each linked document
- x: the settings of a store in its registry entry
- x: locks named by store and id
- kb: a required directory argument for `kb store init` in a hosted repository. Its name stays, and `--local` takes no directory
- kb: `kb store register` for several stores, with a `register_failed:` line for each one not added, and `--alias <store>=<alias>`
- kb: save the settings of a store through `docstore`, and remove the code that matches saved settings to stores, with its `settings:` notices
- kb: refuse a document of another kind with a fix that names the tool for it
- kb: pass its kind, use the shared Layout, and correct the paths in its README, `AGENTS.md`, help, and skill
