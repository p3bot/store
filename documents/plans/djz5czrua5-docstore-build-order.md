# Docstore Build Order

The order in which to review, decompose, and build the four designs that change `docstore` in `github.com/p3bot/x`. Three prepare it for tk, oi, and start, and one improves `kb list`. The designs hold what to build and why. This plan holds what to do next.

## Order

1. `kb get zxtra4bx2c` # p3doc:designs/x/store-kinds
2. `kb get m7aedhvuky` # p3doc:designs/kb/list
3. `kb get as5nemd4rc` # p3doc:designs/x/document-includes
4. `kb get vk3sawgdyp` # p3doc:designs/x/store-depends

- Store kinds is first because it changes the foundations: directories, file extensions, the list of stores, and the index. Store depends cannot work without it
- List is second because it changes the same listing code as store kinds, and kb cannot use a release of `x` that holds store kinds before `kb-r36b` is done. It needs nothing from the other two, and improves a command that agents use now
- Document includes does not need store kinds, and could be first. It comes after store kinds because both change the same parts of `x`, and scripts need another include rule than markdown. In this order it is built once, with both rules
- Store depends is last because nothing can use it until a second store exists

## Steps for each design

1. The user reviews every design before the next is decomposed, since a change to one can affect the others. Run each review in a fresh session: `kb get p3doc:tasks/design/review`
2. The user accepts the design
3. Decompose it: `kb get p3doc:tasks/design/decompose`
4. Build the `x` tickets and release `x`
5. Build the kb tickets on that release

Finish one design before decomposing the next. A ticket describes the code as it is when written, and store kinds changes much of what the others touch.

Once tickets exist, tk holds the order between them.

## Switch p3doc to the new format

Steps 1 to 3 were done on 2027-01-01, in one commit that also renamed the store's directory from `.docstore` to `documents`. The machine gdc is switched. Any other machine that has p3doc still needs steps 4 to 7.

The user does this by hand. No ticket covers it. Do it once the store kinds tickets are built, right before the new kb is installed. The Rollout of store kinds gives the reason.

1. End every live checkout, on every machine that has p3doc. Bare `kb checkout` lists those of one machine. `kb lock list p3doc` lists the locks of all of them, and must then print none
2. Stop every agent session that uses the old kb
3. Add the fields below to the store's `config.cue`, which was then in `.docstore`, in `github.com/p3bot/store` with git, and push. The old kb refuses a config that has them
4. On each machine, note the alias of p3doc and any settings of it that `stores` in `~/.config/kb/config.cue` holds, and remove that `stores` field. The new kb refuses every command that reads the file while the field is there
5. Install the new kb on each machine
6. Register the store again on each machine: `kb store register github.com/p3bot/store`, with `--alias p3doc=<alias>` when it had one
7. Save each setting noted again: `kb config set stores.p3doc.<setting> <value>`

```cue
format: "docstore"
kind: {
	name:      "document"
	extension: ".md"
	syntax:    "markdown"
}
```

From step 3 until step 6 is done, no document in p3doc can be changed. Do the steps in one go.

Do not follow the fix that the old kb prints after step 3. It says to check out the config and correct it, and the old kb accepts a config with the new fields removed, which undoes the switch. If that happened, do step 3 again.

The new kb does not read the old state, and nothing removes it. A local store cannot be registered, so its documents stay in `~/.local/share/kb`. Copy out any that matter before deleting that directory. The rest of the old state is `~/.agents/p3bot/kb`, `~/.config/kb/registry.cue`, and all but `config.lock` in `~/.local/state/kb`.

## For the update of the oi design

- The current oi design runs a script without opening its store. oi must call the check of one store that store depends adds to `docstore`, before every run

## Progress

- Store kinds: built and p3doc switched on 2027-01-01. x-hjzg, x-h739, x-ptyx, x-qbjy, and kb-r36b are done, in `x` v0.21.1 and kb commit e46eaee, which has no release tag
- List: draft, reviewed and sound, not accepted
- Document includes: draft, reviewed and sound, not accepted. Its review replaced `kind.title` with `kind.syntax` in store kinds
- Store depends: draft, reviewed and sound, not accepted

Next action: the user accepts the list design, then decompose it: `kb get p3doc:tasks/design/decompose`

Update this section when a step is done. Delete this plan when all four designs are built and p3doc is switched.
