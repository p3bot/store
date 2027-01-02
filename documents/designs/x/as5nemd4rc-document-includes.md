# Document Includes

## Summary

A document can include another document of the same store. A line holding `{{docstore include <id>}}` is replaced by the other document's text when the document is read. `docstore` does the expansion, so kb, tk, oi, and start all get it, and each tool only chooses whether it wants expanded or source text. An include that cannot be expanded fails the read and never gives partial text.

## Problem

Guides and tasks written for agents repeat the same rules. The ticket and design documents each state, in their own words, when a design may be marked accepted. The copies drift, and an agent then follows whichever it read.

A line that tells the agent to run `kb get <id>` suits text it may need, and whole guides. It does not suit a short rule that must always be read, since an agent can skip it. That rule needs one source and must appear in the text itself.

## Goals and Non-Goals

Goals:

- One rule, written once, appears in every document that needs it
- The same result from every tool that uses `docstore`, with no expansion code in any of them
- A reader never gets a document with a part silently missing
- A move or rename of an included document breaks nothing
- Scripts can include scripts

Non-Goals:

- Includes between stores, even two in one repository. Text of one store would then depend on another being registered and readable. A document or script reaches another store with a reference by id, run with the tool for that store's kind, such as `kb get <id>`
- Compatibility with binaries from before this change. One machine uses kb
- Variables, conditions, and any other template logic. What a document says must not depend on who reads it
- Tracking `kb get <id>` lines in document text as links

## Current State

- `Stores.Get` returns the committed bytes of a document at one commit of its store
- The index holds the body of every document, and a table of the relations between documents. Relations hold ids. Nothing reads links from body text
- `docindex` has a parser for code fences, used to find a title
- `Delete` reports the documents whose relations name the deleted one, and doctor reports a relation to a missing document
- A hosted store is a blobless clone. Indexing it first fetches every document at its head, so a read at the indexed commit finds them all in the clone
- `kb get` promises the document exactly as committed

## Proposed Design

### Token

```text
{{docstore include z6dypgmqyz # guides/ticket/writing}}
```

- The token starts in the first column and is alone on its line
- The id is a full id. An address or a fragment is refused, since a move changes the one and a new document can make the other ambiguous
- Everything after `#` is a label for people reading the source. It is optional, and is never checked or used to find the document
- In a markdown store a token in a code fence is ordinary text, so a document can show one. A plain store has no fences and no escape
- Outside such a fence, a line is a token line when `{{docstore` is the first text on it, after any indentation and any list or quote markers. One that is not a valid token in the first column is an error, never ordinary text, so an include written inside a list step is refused and not passed to an agent unexpanded
- `{{docstore` anywhere else on a line, such as in backticks or in a sentence, is ordinary text

The token names the shared store format and not a command, because it is saved in documents that several tools read.

### Expansion

A store is markdown or plain by the `kind.syntax` in its `config.cue`, which `store-kinds` defines.

The line is replaced by the text of the included document, ending in one newline.

- In a markdown store nothing is removed or changed, the title heading included. Whoever writes the documents decides what headings the result has, and a document meant only for inclusion can have none
- In a plain store a first line that starts with `#!` is dropped, and nothing else
- An included document may include others. A document that includes itself, directly or through others, is an error
- The expanded text has a size limit of 1 MiB, fixed in `docstore`. Passing it is an error. It guards only against runaway nesting, and is far above the text an agent could usefully read
- Every part is read at the same commit. This is possible because all of them are in one store

`docstore` offers three operations to a tool:

- Read a document's source, which is its committed bytes
- Read its expanded text, with the documents included, in order, by id and address
- Expand the text of a live checkout against its store's head, so that a tool can preview or check a document before its checkin

The caller must say which of the first two it wants.

A failed expansion is an error, and never text with a notice beside it. A tool such as start passes the text straight to an agent, where nobody would see the notice. The error names the document that holds the token, the id that failed, and why. Its fix is to correct the include: check out the document that holds it, correct it, and check it in. This works while the read fails, since a checkout holds source text. The fix does not name the source read, which lacks the part that the reader must see.

### Index

The index records which documents each document includes. This answers what includes a document, for the check on delete and for `kb meta get`. Search covers source text, so included text is found only in the document that owns it.

### Writes

- Checkin refuses a token line that the edit adds when it is not a valid token. The fix shows the correct form, in the first column and with an id, since an agent will indent one in a list step, or name the document by address
- Checkin refuses an include that the edit adds when its target is not in the store, when it makes a cycle, or when the document's expanded text is too large
- A malformed token or a broken include that was there before does not block the edit
- Delete refuses a document that another one includes, and names those that do. The `--force` that `kb delete` always needs does not override this: the includes are removed first
- Every check is made against the commit being written on, so another writer cannot slip a change between the check and the write

Two things can still break a read: a push made with git directly, and text that grows, in a document or in one it includes, until the expanded text passes the size limit. Reads then fail, and doctor reports it as an error.

Checkout, diff, and checkin always hold source text.

### kb

- `kb get` prints expanded text, and `kb get --raw` the committed bytes. A document with no include prints the same either way. `--raw` is refused with an attachment
- `kb get` prints a notice that names each included document, so that an agent edits the document that owns the text
- `kb meta get` shows the documents that include this one, beside its back-links

Expansion is the default because an agent cannot know to ask for it, and may pass over an unexpanded token.

### oi

oi runs only expanded text, and runs nothing when expansion fails. A shell given the source would report an unknown command and could carry on.

Approval must cover the expanded text. A hash of the script's own file does not change when an included script does, so a script could change after its review and still count as approved. The runnable copy therefore holds the expanded text, and that is what is approved. A change to a script rebuilds every script that includes it and ends their approval. Review and linters work on expanded text too. An editing copy holds source text, so one with includes cannot be tested by running it, and oi must offer a preview of the expanded script.

## Alternatives Considered

- Go's `text/template` over the whole document. It offers logic that is not wanted, and fails on any document that shows Go, Helm, Jinja, or GitHub Actions syntax
- `{{include <id>}}`. It is shorter, but Helm uses the same word, so a document about Helm could be refused
- `{{kb get <id>}}`. A reader that does not expand it still sees a command to run. It puts one tool's name in a format that tools without kb also read
- Includes from any registered store. It suits a private store that builds on a public one. It lost because a document would then fail to read wherever the other store is not registered, its parts would come from different commits, and writers of the other store could change it. References serve this need
- Expanding an indented token, with the included text indented to match. An include could then sit inside a list step. It lost because it changes the included text, which can break a script, such as the end of an indented heredoc, so plain stores would need another rule. It can be added later, since no saved document can rely on an indented token being ordinary text
- An indented token as ordinary text. It needs no check, but the reader gets the token in place of the rule, and nothing reports it
- A source read as the fix for a failed expansion. It always works, but an agent would carry on without the included rule, and the include would stay broken
- Asking the user as that fix. It avoids a wrong correction, but leaves an agent that runs unattended with no next step. A wrong correction is a commit that can be undone
- Dropping the title heading of an included document. A document with a title could be included without a second level-one heading in the result. It lost because it changes text without being asked, and the writer already controls the headings of both documents
- A check at each checkin of every document that includes the edited one. No checkin could then make another document too large. It lost because every edit to a shared document would cost more, for a limit that real documents do not approach, and an edit could be refused for a document its writer has never seen
- Expansion in each tool. It keeps `docstore` smaller, at the cost of a parser in each tool and results that differ
- Expansion at checkin, with the text saved in each document. Reads stay simple, but the copies drift, which is the problem to solve
- `kb get` printing source, with a flag to expand. It keeps the promise of exact bytes, but the reader who most needs expansion does not know to ask

## Tradeoffs

- A change to one document changes the text of every document that includes it, with no commit or modified date on those. That is the purpose, and the list of what includes a document lets a writer check first
- `kb get` no longer promises the committed bytes for a document with includes. Saving its output as a document would write the expanded text. `--raw` keeps the promise
- Headings are included as written, so a title heading appears in the middle of the result, and one under a deep heading can break the outline. It is left to the writer
- An include cannot sit inside a list step. Its text starts in the first column, which can end the list when the result is rendered
- An attachment belongs to the included document, so a link to one may not work from the expanded text

## Cross-Cutting Concerns

- Security: whoever can edit an included document changes what its readers are told to do. Includes stay in one store, so these are the same people who can edit the including document
- Performance: a document with no include costs one check of its text. One with includes adds a read for each from the clone, which already holds them

## Risks and Mitigations

- An agent edits the expanded text and loses the token. Checkout never gives expanded text, and the notice names the document to edit
- A script holds a line whose first text is `{{docstore` as data. It is refused, and the writer must build the line another way. Accepted as rare

## Rollout

1. Token, expansion, and index in `x`, with the checks on checkin and delete, and doctor
2. `kb get`, `--raw`, the notice, `kb meta get`, and kb's skill and README

It follows store kinds, whose `kind.syntax` chooses between the markdown and plain rules, so both are built together. oi takes it up in its own design.

## References

- `doc/docstore` and `doc/docindex` in `github.com/p3bot/x` at v0.18.0
- `kb get zxtra4bx2c` (store-kinds): what a kind is, and `kind.syntax`
- `oi-ydtv`, Script Runner and Agent Approval: approval by the hash of a script's file. It is out of date and must take in the oi section above

## Follow-up

- x: the token, expansion, and the read operations
- x: the index of includes, the checks on checkin and delete, and doctor
- kb: `kb get --raw`, expansion by default, the notice, and `kb meta get`
