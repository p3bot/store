# Docstore Build Order

The order in which to review, decompose, and build the three designs that prepare `docstore` in `github.com/p3bot/x` for tk, oi, and start. The designs hold what to build and why. This plan holds what to do next.

## Order

1. `kb get zxtra4bx2c` # p3doc:designs/x/store-kinds
2. `kb get as5nemd4rc` # p3doc:designs/x/document-includes
3. `kb get vk3sawgdyp` # p3doc:designs/x/store-depends

- Store kinds is first because it changes the foundations: directories, file extensions, the list of stores, and the index. Store depends cannot work without it
- Document includes does not need store kinds, and could be first. It is second because both change the same parts of `x`, and scripts need another include rule than markdown. In this order it is built once, with both rules
- Store depends is last because nothing can use it until a second store exists

## Steps for each design

1. The user reviews all three designs before the first is decomposed, since a change to one can affect the others. Run each review in a fresh session: `kb get p3doc:tasks/design/review`
2. The user accepts the design
3. Decompose it: `kb get p3doc:tasks/design/decompose`
4. Build the `x` tickets and release `x`
5. Build the kb tickets on that release

Finish one design before decomposing the next. A ticket describes the code as it is when written, and store kinds changes much of what the other two touch.

Once tickets exist, tk holds the order between them.

## Switch p3doc to the new format

The user does this by hand. No ticket covers it. Do it once the store kinds tickets are built, right before the new kb is installed. The Rollout of store kinds gives the reason.

1. End every live checkout. Bare `kb checkout` lists them
2. Add `format` and `kind` to the `config.cue` of p3doc with git, and push
3. Install the new kb
4. Register the store again: `kb store register github.com/p3bot/store`

From step 2 until step 4 is done, no document in p3doc can be changed. Do the steps in one go.

## For the update of the oi design

- The current oi design runs a script without opening its store. oi must call the check of one store that store depends adds to `docstore`, before every run

## Progress

- Store kinds: decomposed on 2026-12-31 into x-hjzg, x-ptyx, x-qbjy, and kb-r36b. None is built
- Document includes: draft, reviewed and sound, not accepted. Its review replaced `kind.title` with `kind.syntax` in store kinds
- Store depends: draft, reviewed and sound, not accepted

Next action: trace store kinds into its tickets in a fresh session, with `start task tasks:design/trace zxtra4bx2c`. Then build the three `x` tickets.

Update this section when a step is done. Delete this plan when all three designs are built and p3doc is switched.
