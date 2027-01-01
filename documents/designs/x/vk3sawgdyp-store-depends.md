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
- Required means usable, not only present. The check follows entries through every registered store they lead to, and visits each once, so stores that list each other do not loop. It reads each config from the clone on this machine
- A store it leads to whose config cannot be read makes the first store incomplete too, and the error gives that cause
- A registered store with the entry's name satisfies it, whatever its repository. The address is used only to register a store that is missing, so a renamed repository or a fork stops nothing
- An alias does not satisfy or break an entry: the store's own name is compared
- A config checkin refuses a new or changed entry unless a store of that name is registered on the machine from that repository. Its fix is to register the store, or to correct the address when the store is registered from another one. An entry that was there before does not block the edit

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
| Doctor | Reports an error for each one missing, and a warning for each one registered from another repository than its entry names |

Registering must work because two stores can depend on each other, and one has to be first. It says that the store is not complete and names what is missing. Finishing a checkout must work so that an entry added by another writer cannot strand an edit.

Links must work because a command on one store looks for links in every store, so an incomplete one would otherwise stop commands on documents that have nothing to do with it. A link shows only an address, a title, and a kind. The store is on the machine, so its links are known, and leaving them out would suggest that nothing links to a document.

The error names every missing store and the store that lists it, and its fix registers them. What a missing store needs is not known until it is registered, and its registration then says so.

The error says only that the store is not on this machine, also when the entry's repository is registered. The clone of that repository can be older than the store, so a read cannot tell a wrong entry from a store added since.

Registering decides it, since it looks for stores at the host's current head. When an entry of a registered store names the repository being registered, and that repository does not hold the store, the registration adds what it can, then ends with an error. The error names the store that lists the entry and the stores the repository does hold, and its fix is to correct the entry.

A read by id looks in every store. It fails only when the store that holds the document lacks a dependency, so one incomplete store does not stop reads from the others. A listing or search that covers several stores fails when one of them is incomplete, as it already does for one that cannot be read, rather than leave results out. Naming the other stores narrows it. A tool lists and searches only its own kind, so an incomplete ticket store does not stop a search in kb.

### Running a script

A tool that runs scripts does it from a copy made earlier, outside `docstore`, so `docstore` cannot refuse the run itself. It offers a check of one store, which gives the same error as a read. The check uses only what is on the machine, the registry and the config in the clone, and never contacts a host. oi calls it before every run.

oi's current design runs a script without opening the store or running git. Its update must add this check.

## Alternatives Considered

- A warning only. Reading would go on, since a document's own text is complete. It lost because a dependency that may be missing is not one, and an agent would follow a document whose references lead nowhere. A store that is only mentioned is left out of the list instead
- An error only for scripts, and a notice for documents. It gives one key two meanings
- A search across stores that shows results from the complete ones, with a notice of the one left out. An agent that misses the notice takes a missing result for no result
- A search that covers an incomplete store too, and an error only when one of its documents is opened. Nothing is hidden, but the rule then has an exception
- Refusing to register an incomplete store. Two stores that depend on each other could never be registered
- A list of repositories without names. A repository can hold several stores, and the error could not say which is needed
- A name and a kind for each entry. The name already identifies the store
- An entry satisfied only by a store from the repository it names. A store of the same name from elsewhere would not pass. It lost because the registry follows a renamed repository to its new address and the entry does not, so one rename would stop every machine with nothing missing. A fork, which holds the same ids, would be refused too
- Asking the host whether the two addresses are one repository, or keeping the host's id of the repository in the entry. Both see through a rename, but the first needs the network on a read, the second needs an opaque id written by hand, and both still refuse a fork
- Accepting an entry that the writer's machine cannot check, with a notice. It lost because only the writer sees the notice, while a mistyped repository stops every machine that lacks the store, with a fix that fails. The writer gains nothing, since a machine without the store cannot read the one that lists it
- Asking the host whether the repository of a new entry holds the store. It needs a new kind of remote lookup, and still leaves the writer unable to read the store after the checkin
- A read that decides an entry is wrong from the clone. It lost because a stale clone would have an agent remove a correct entry from a shared config. Syncing that repository first would give the right answer, but a failing read would then sync and search a repository it was not asked about
- A check when oi prepares its runnable copies, with the answer saved. Runs would not depend on the store, but the answer goes out of date when any tool registers or forgets a store
- Checking only a store's own entries. A store would stop only for what it lists itself. It lost because a listed store that is incomplete cannot be used, so a script could still stop halfway
- The store's name in each reference. It repeats in every document what one entry states, and a rename breaks it

## Tradeoffs

- Adding an entry stops every machine that lacks the store until it is registered there. That is what required means, and the error gives the command
- A wrong entry is recognised only after one more command, the registration that the read's error advises
- Whoever adds an entry must have the store it names. Two stores that list each other are both registered before the entries are added
- An entry added to one store also stops the stores that need it, on machines that lack the new one
- A store that needs, directly or through others, one the reader has no access to cannot be read by that person at all. A public store should not depend on a private one. The other direction is fine
- A local store has no repository address, so nothing can depend on one
- An unrelated store with the entry's name satisfies it. References into the missing store then fail as not found, and doctor's warning shows the cause. Names are unique on a machine but for an alias, so this is rare
- A damaged registry or clone stops scripts from running, not only their management

## Cross-Cutting Concerns

- Privacy: an entry shows the name and repository of a store to everyone who can read the config. The label beside a reference shows an address in the same way. Either one in a public store reveals that a private store exists

## Risks and Mitigations

- A repository is renamed, and entries keep the old address. A machine that has the store is not affected, and one that lacks it can register it for as long as the host redirects the old address. Doctor warns of the difference, with a fix to correct the entry, unless the store is a fork registered on purpose
- A push made with git directly adds a wrong entry, which the checkin refusal cannot stop. Machines without the store then cannot read the one that lists it. Editing the config still works, so the entry can be corrected
- A check on every read slows it. It uses the registry already loaded, and reads one config for each store the entries lead to. Reading a config from a local clone takes about 3 ms, which is also the main cost of the check before a script runs

## Rollout

After the shared list of stores in `store-kinds`. Without it, kb cannot tell whether a store used by tk or oi is registered.

1. The key, the check, and doctor in `x`
2. kb's text for registering an incomplete store, and its skill and README

## References

- `doc/docstore` and `doc/docformat` in `github.com/p3bot/x` at v0.18.0
- `kb get zxtra4bx2c` (store-kinds): one list of stores, and several stores in a repository
- `kb get as5nemd4rc` (document-includes): why includes need no entry

## Follow-up

- x: the key in `config.cue`, the check on each operation, the check a tool can call for one store, and doctor
- x: the check of new entries at a config checkin, and the registration error for an entry that names no store of its repository
- kb: the notice when an incomplete store is registered
- oi: the check before each run, in the update of its design
