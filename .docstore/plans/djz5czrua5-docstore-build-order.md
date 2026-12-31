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

The user does this by hand. No ticket covers it. Do it once the store kinds tickets are built, right before the new kb is installed. The Rollout of store kinds gives the reason.

1. End every live checkout. Bare `kb checkout` lists them
2. Add `format` and `kind` to the `config.cue` of p3doc with git, and push
3. Install the new kb
4. Register the store again: `kb store register github.com/p3bot/store`

From step 2 until step 4 is done, no document in p3doc can be changed. Do the steps in one go.

## For the update of the oi design

- The current oi design runs a script without opening its store. oi must call the check of one store that store depends adds to `docstore`, before every run

## Progress

- Store kinds: decomposed on 2026-12-31 into x-hjzg, x-ptyx, x-qbjy, and kb-r36b, and traced into them. x-hjzg and its follow-up x-h739 are done, and their changes in `x` are not committed. The other three are not started
- List: draft, reviewed and sound, not accepted
- Document includes: draft, reviewed and sound, not accepted. Its review replaced `kind.title` with `kind.syntax` in store kinds
- Store depends: draft, reviewed and sound, not accepted

Next action: commit x-hjzg and x-h739 in `x`, then build x-ptyx and x-qbjy, in that order.

Update this section when a step is done. Delete this plan when all four designs are built and p3doc is switched.
