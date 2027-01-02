# Docstore Build Order

The order in which to review, decompose, and build the four designs that change `docstore` in `github.com/p3bot/x`. Three prepare it for tk, oi, and start, and one improves `kb list`. The designs hold what to build and why. This plan holds what to do next.

## Order

1. `kb get zxtra4bx2c` # p3doc:designs/x/store-kinds
2. `kb get m7aedhvuky` # p3doc:designs/kb/list
3. `kb get as5nemd4rc` # p3doc:designs/x/document-includes
4. `kb get vk3sawgdyp` # p3doc:designs/x/store-depends

- Store kinds is first because it changes the foundations: directories, file extensions, the list of stores, and the index. Store depends cannot work without it
- List is second because it changes the same listing code as store kinds. It needs nothing from the other two, and improves a command that agents use now
- Document includes does not need store kinds, and could be first. It comes after store kinds because both change the same parts of `x`, and scripts need another include rule than markdown. In this order it is built once, with both rules
- Store depends is last because nothing can use it until a second store exists

## Steps for each design

1. The user reviews every design before the next is decomposed, since a change to one can affect the others. Run each review in a fresh session: `kb get p3doc:tasks/design/review`
2. The user accepts the design
3. Decompose it: `kb get p3doc:tasks/design/decompose`. First check its Current State against the code. List was written against `x` v0.20.0, and the other two against v0.18.0, before store kinds changed much of `docstore`. If a difference affects what the design proposes, take it to the user before writing tickets
4. Build the `x` tickets and release `x`
5. Build the kb tickets on that release

Finish one design before decomposing the next. A ticket describes the code as it is when written, and each design changes code that the next one touches.

Once tickets exist, tk holds the order between them.

## For the update of the oi design

The oi design, `oi-ydtv`, is out of date. Three designs say what its update must take in:

- Store kinds replaces what it says about `docstore`, its separate Layout included
- Document includes, in its oi section: running and approving expanded text, and a preview of it
- Store depends, in Running a script: a check of the store before every run

## Progress

- Store kinds: built and p3doc switched on 2027-01-01. x-hjzg, x-h739, x-ptyx, x-qbjy, and kb-r36b are done, in `x` v0.21.1 and kb commit e46eaee, which has no release tag
- List: built on 2027-01-02. x-v8b9 and kb-v9mu are done, in `x` v0.22.0 and kb commit 5664f16, which has no release tag
- Document includes: accepted, and decomposed 2027-01-02 into x-cf97, x-hm78, and kb-ketk, all in draft. Checked against `x` v0.22.0, with no change to the design. Not traced yet
- Store depends: draft, reviewed and sound, not accepted

Next action: trace document includes with `kb get h4g76becj4`. Then build x-cf97 and x-hm78, release `x` once after both, and build kb-ketk on that release

Update this section when a step is done. Delete this plan when all four designs are built.
