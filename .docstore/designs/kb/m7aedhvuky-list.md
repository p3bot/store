# List

## Summary

`kb list` takes one filter in place of a directory. A filter with a colon matches by prefix at one level of one store, as tab completion does. A filter without one finds text in the names of stores, directories, and documents at any depth, in every store. When the only match is a store or a directory, its contents are listed, as `ls` does for a directory it is given. `--tree` replaces `--recursive` and adds everything below each match. The output stays one full address per row.

## Problem

`kb list` accepts only the complete path of a directory. An agent that knows part of a name must list one level after another, read a whole store with `--recursive`, or use `kb search`, which ranks documents by their text and never returns a directory.

- `kb list p3doc:des` fails as `NOT_FOUND`, though `p3doc:designs/` exists
- `kb list plan` fails as `INVALID_ARGUMENT`, since the text has no colon
- The address of a document fails as not a directory, so `kb list` cannot show the row of one document

## Goals and Non-Goals

Goals:

- Part of a name finds a store, a directory, or a document, with or without knowing its store
- One form always means the contents of one directory, however the store grows
- Every row can be used as it is in the next command

Non-Goals:

- Regular expressions and glob patterns
- Matching titles, text, or metadata. `kb list` finds by address, and `kb search` by content
- A drawn or indented tree
- A change to how `kb get` and `kb checkout` resolve a fragment of a path

## Current State

- `kb list [<store>:[<dir>]]` prints a directory's subdirectories, each ending in `/`, then its documents by order key. With no argument it prints the top of every store. `--recursive` prints every document below the directory, and no directories
- Output is TSV with no header, 25 rows by default, with `--limit`, `--next`, `--fields`, and `--refresh`
- A directory exists while it holds a document at any depth. Any other is `NOT_FOUND`, with a fix that names the nearest directory that exists and says when a hosted store last synced. The top of an empty store lists nothing and succeeds
- `docstore.List` takes a directory address. `docindex` builds the whole listing, then cuts a page from it and binds the cursor to the directory and the state of each store
- `docaddress.Parse` accepts a partial path but refuses a trailing `/`, which kb removes before it calls `docstore`
- `docaddress.Classify` takes text such as `/plan`, `./plan`, or `~` for a path on this machine, and kb refuses it
- A store is addressed by its alias when it has one, and by its real name too. Rows print the alias, and the `aliased:` notice gives the real name
- kb has no released version, so a flag can still be removed freely

## Proposed Design

```text
kb list [<filter>] [--tree] [--limit N] [--next <token>] [--fields F] [--refresh]
```

With no filter, `kb list` prints the top of every store, as now.

### Filter with a colon

`<store>:<prefix>` lists the directories and documents of one level whose path starts with the prefix.

- The store is its exact name or alias. It is never matched by part of its name
- The level is the directory that the prefix has up to its last `/`, or the top of the store. Nothing deeper is matched
- `<store>:` lists the top of the store
- `<store>:<dir>/` lists the contents of that directory
- An exact name has no priority over a longer one. `acme:designs` matches both `designs/` and `designs-old/`

### Filter without a colon

The text is looked for anywhere in the names of stores and in the paths of directories and documents, at any depth, in every store.

- A directory's path ends in `/` for matching, so a filter that ends in `/` matches only directories. It never matches a store, whose name is followed by a colon: `acme/` does not find the store `acme`
- A path also starts with `/` for matching, at the top of a store too, so a filter that starts with `/` matches the start of a name at any depth. `/plan` matches `plans/` but not `old-plan`, and `/plan/` matches only directories named `plan`. Neither matches a store
- Other text that looks like a path on this machine, such as `./plan` or `~`, is refused as now
- The match must reach the last segment of the entry. `plan` matches `plans/` and `plans/old-plan`, but not `plans/rollout`, which is there only because of its directory. Without this rule one matching directory would bring in everything below it
- A store is an entry like a top-level directory, printed with its colon. A match on its name does not bring in its contents
- A store with an alias matches on the alias or the real name. The row prints the alias, and the `aliased:` notice gives the real name, which explains a match on it

### Rules for both

- Matching ignores case. There are no pattern characters
- When the only match is a store or a directory, its contents are listed instead, one level. This happens once: contents that are a single directory are printed as that directory. `<store>:` and `<store>:<dir>/` already name what to list, so nothing below them is opened either
- When the only match is a document, its row is printed
- No match is `NOT_FOUND`, never an empty success. Its fix still says when each hosted store it covered last synced, so that a name missing from an old clone is not taken for one that does not exist. Only a listing of empty stores succeeds with no rows
- No notice says whether the rows are matches or contents. Each row is a full address: a `/` at its end marks a directory, a `:` a store, and the address shows where a document is
- Rows are ordered by store, then as the tree of the store is: a directory before what is in it, and in each directory the subdirectories by name, then the documents by order key

### Tree

`--tree` follows each directory or store row of the normal listing with everything below it, directories and documents, at every depth. An entry that is below another match is printed once. A directory or store listed for its contents still has no row of its own, so `acme:designs/` with `--tree` starts at `acme:designs/api/`.

Rows stay full addresses, so `--fields` and paging work as they do without it, and directory rows count towards `--limit`. The help says what it prints:

```text
--tree   List everything below each match, one full address per row
```

### Examples

Two stores hold these documents:

```text
acme:designs/api/tokens
acme:designs/old-plan
acme:designs-old/login
acme:plans/build-order
acme:plans/rollout
acme:readme
beta-docs:notes/acme-login
```

| Filter | Rows |
| --- | --- |
| `acme:` | `acme:designs/`, `acme:designs-old/`, `acme:plans/`, `acme:readme` |
| `acme:designs` | `acme:designs/`, `acme:designs-old/` |
| `acme:designs/` | `acme:designs/api/`, `acme:designs/old-plan` |
| `acme:designs/o` | `acme:designs/old-plan` |
| `acme:p` | The contents of `acme:plans/`, its only match: `acme:plans/build-order`, `acme:plans/rollout` |
| `plan` | `acme:designs/old-plan`, `acme:plans/` |
| `/login` | `acme:designs-old/login` |
| `acme` | `acme:`, `beta-docs:notes/acme-login` |
| `beta` | The top of `beta-docs:`, its only match: `beta-docs:notes/` |
| `acme:x` | `NOT_FOUND` |

`kb list acme:designs --tree` prints:

```text
acme:designs/
acme:designs/api/
acme:designs/api/tokens
acme:designs/old-plan
acme:designs-old/
acme:designs-old/login
```

### Where it is built

Matching belongs in `x`. Whether there is only one match, the total, and the cursor all depend on every result, and kb sees one page.

- `docindex` matches, opens a single match, orders the rows, and binds the cursor to the filter and `--tree` in place of the directory and `--recursive`
- `docstore` reads the filter, chooses the stores it covers, supplies their aliases, and returns a store as a third sort of entry beside directory and document. It words `NOT_FOUND`, whose fix names a directory with its `/`
- kb passes the filter as it was typed and prints the result. A store row has the address `<store>:`

### What agents are told

The skill, help, README, and every fix use the form with a `/` to list a directory, since its meaning does not change when a sibling is added. The skill and help also say that `kb list` finds by address and `kb search` by content.

## Alternatives Considered

- An exact directory name wins over longer names, so `acme:designs` always lists `designs/`. Existing commands would keep their meaning, but `designs-old/` would be hidden from a prefix that matches it. The trailing `/` already asks for the one directory
- Regular expressions. Names are lowercase words and hyphens, so plain text is enough. Patterns add shell quoting and a new way to fail. A flag could add them later without changing what a filter means
- Store names left out of matching, with a hint when the filter is exactly the name of a store. It needs a special case in the output and in `NOT_FOUND`, and still does not find `fooacmedocs` from `acme`. A store as an ordinary row needs neither
- A filter that is a store's name lists that store alone. A store named `design` would then hide every path that contains `design`
- Refusing a filter that starts with `/`, as an address is refused now. It would catch a file path given by mistake, but someone who knows a directory's name would have no way to ask for names that start with it
- A `resolved:` notice when a single match is opened. The addresses already show it, and `ls` gives none
- Keeping `--recursive`, which prints documents only. `--tree` is shorter to type and shows the directories too. Keeping both, or one as an alias of the other, would give two ways to do one thing
- A drawn tree. Its rows could not be passed to another command, and it does not fit TSV or `--fields`

## Tradeoffs

- `acme:designs` lists contents while it has one match, and two rows once `designs-old/` exists. The form with a `/` is the stable one, and agents are taught it
- `--tree` may lead someone to expect a drawn tree. The rows still show the hierarchy, `git ls-tree` prints flat paths too, and the help says so
- A file path that starts with `/`, given by mistake, is `NOT_FOUND` and no longer refused as a path on this machine. A listing changes nothing, so the cost is a less exact error
- Directory rows use up part of `--limit` under `--tree`
- A filter without a colon covers every store, so with `--refresh` one unreachable store fails it, as it already does `kb list` with no argument

## Risks and Mitigations

- A short filter matches a great deal. `--limit` bounds the output, and the page hint gives the total
- An installed skill from before the change still names `--recursive`. The command fails as an unknown flag, and installing the skill again corrects it

## Rollout

1. `x`: the filter in `docindex` and `docstore`, then a release
2. kb: the new `x` version, with the command, help, skill, README, `AGENTS.md`, and tests in one change

`store-kinds` limits a listing to stores of the tool's own kind. The same limit then applies to the stores a filter covers, their names included. Neither design waits for the other.

## References

- `internal/cli/list.go` in `github.com/p3bot/kb`: the command as it is
- `doc/docstore`, `doc/docindex`, and `doc/docaddress` in `github.com/p3bot/x` at v0.20.0
- `kb get zxtra4bx2c` (store-kinds): the stores that a tool's listing covers
- `ls` and `git ls-tree`: listing the contents of a named directory, and a tree as flat paths

## Follow-up

- x: the filter, a single match opened, `--tree`, and store entries, with paging over them
- kb: the command and everything that describes it
