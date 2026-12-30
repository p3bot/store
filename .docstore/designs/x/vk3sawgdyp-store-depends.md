# Store Depends

## Summary

A store can declare the other stores it needs, by name and repository, in its `config.cue`. When one of them is not registered on a machine, reading the store fails with an error that says how to register it. Commands that repair the situation, and those that finish an edit already started, still work.

## Problem

Documents, tickets, and scripts are kept in separate stores and refer to each other by id. An id does not say which store holds it. On a machine without that store, a reference fails as not found, with nothing to show which store is missing or where to get it. A script that calls into another store can fail halfway.

Stores also differ in who can open them. The owner plans a private store of his own beside the shared p3bot ones, with references between them, so a machine can rightly lack a store that another one mentions. Only the store itself can say which of those it needs.

## Goals and Non-Goals

Goals:

- A store says what it needs, and a machine that lacks it finds out before any content is used
- The error gives a command that fixes it

Non-Goals:

- Registering a store automatically. The user may lack access to it, and registering one means trusting its content
- Listing every store that is mentioned. A reference may go from any store to any other, between public and private ones too, and works without an entry for whoever has both
- Compatibility with binaries from before this change. One machine uses kb
- Declaring tools. Whether tk, oi, or start is installed belongs to the `p3bot` installer
- Includes, which never leave their own store

## Current State

- A store's `config.cue` holds its name, lock policy, size cap, and metadata fields. The decoder is closed, so an unknown key makes the config invalid
- A store is registered by the address of its repository. Its name is in its config, and names are unique on a machine but for a second store given an alias
- Relations hold ids, and doctor warns of an id that is in no registered store
- An unreadable store already fails every read that covers it

## Proposed Design

### Declaration

```cue
depends: {
	"p3tk": "github.com/p3bot/tickets"
}
```

Each entry is a store's own name and its repository. The name says which store, since a repository can hold several. The repository is there because a machine that lacks the store knows nothing else about it, and registering needs it.

- An entry means the store is required
- The key is optional, and a store without it needs no other
- A store cannot list itself. Two stores may list each other
- Only a store's own entries are checked, not those of the stores it lists
- An alias does not satisfy or break an entry: the store's own name is compared
- A config checkin refuses a new entry whose repository is registered on the machine and holds no store of that name. When the repository is not registered there, the entry is accepted, and the checkin says that it could not be checked

### When one is missing

| Operation | Result |
| --- | --- |
| Reading, listing, or searching the store | Error |
| Starting an edit, and any other change to its documents | Error |
| Running a script from it | Error, before the script starts |
| Showing its links to and from documents of other stores | Works |
| Finishing a live checkout: diff, attach, checkin, discard | Works |
| Register, forget, sync, and showing stores | Works |
| Reading and editing the store's config | Works |
| Doctor | Reports an error for each one missing |

Registering must work because two stores can depend on each other, and one has to be first. It says that the store is not complete and names what is missing. Finishing a checkout must work so that an entry added by another writer cannot strand an edit.

Links must work because a command on one store looks for links in every store, so an incomplete one would otherwise stop commands on documents that have nothing to do with it. A link shows only an address, a title, and a kind. The store is on the machine, so its links are known, and leaving them out would suggest that nothing links to a document.

The error names every missing store, and its fix registers them.

When the entry's repository is registered and holds no store of that name, the entry is wrong, by a mistake or because the store was renamed since. Registering again would change nothing, so the error is a different one: it lists the stores the repository does hold, and its fix is to correct the entry.

A read by id looks in every store. It fails only when the store that holds the document lacks a dependency, so one incomplete store does not stop reads from the others. A listing or search that covers several stores fails when one of them is incomplete, as it already does for one that cannot be read, rather than leave results out. Naming the other stores narrows it. A tool lists and searches only its own kind, so an incomplete ticket store does not stop a search in kb.

## Alternatives Considered

- A warning only. Reading would go on, since a document's own text is complete. It lost because a dependency that may be missing is not one, and an agent would follow a document whose references lead nowhere. A store that is only mentioned is left out of the list instead
- An error only for scripts, and a notice for documents. It gives one key two meanings
- A search across stores that shows results from the complete ones, with a notice of the one left out. An agent that misses the notice takes a missing result for no result
- A search that covers an incomplete store too, and an error only when one of its documents is opened. Nothing is hidden, but the rule then has an exception
- Refusing to register an incomplete store. Two stores that depend on each other could never be registered
- A list of repositories without names. A repository can hold several stores, and the error could not say which is needed
- A name and a kind for each entry. The name already identifies the store
- The store's name in each reference. It repeats in every document what one entry states, and a rename breaks it

## Tradeoffs

- Adding an entry stops every machine that lacks the store until it is registered there. That is what required means, and the error gives the command
- A store that lists one the reader has no access to cannot be read by that person at all. A public store should not depend on a private one. The other direction is fine
- A local store has no repository address, so nothing can depend on one

## Cross-Cutting Concerns

- Privacy: an entry shows the name and repository of a store to everyone who can read the config. The label beside a reference shows an address in the same way. Either one in a public store reveals that a private store exists

## Risks and Mitigations

- A repository is renamed, and entries keep the old address. A store registered under the entry's name but another repository is reported as that, with a fix to correct the entry or the registration, and not as missing. Otherwise registering it again would be advised without end
- A check on every read slows it. It reads the config at the commit already in use, and the registry already loaded

## Rollout

After the shared list of stores in `store-kinds`. Without it, kb cannot tell whether a store used by tk or oi is registered.

1. The key, the check, and doctor in `x`
2. kb's text for registering an incomplete store, and its skill and README

## References

- `doc/docstore` and `doc/docformat` in `github.com/p3bot/x` at v0.18.0
- `kb get zxtra4bx2c` (store-kinds): one list of stores, and several stores in a repository
- `kb get as5nemd4rc` (document-includes): why includes need no entry

## Follow-up

- x: the key in `config.cue`, the check on each operation, and doctor
- x: the check of new entries at a config checkin, and the error for an entry that names no store of its repository
- kb: the notice when an incomplete store is registered
