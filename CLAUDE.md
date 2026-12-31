# Notes for agents

- Active roadmap is in [PLAN.md](PLAN.md), manual field/device verification checklists in [docs/PLAN.md](docs/PLAN.md),
  finished work and archived development notes in [docs/HISTORY.md](docs/HISTORY.md), texts and licences in
  [docs/SOURCES.md](docs/SOURCES.md), decisions and measurements in [docs/DESIGN.md](docs/DESIGN.md).
- **Additions of texts and data never need GitHub CI.** Run the checks on your own machine, open the pull request and merge
  it at once with `[skip ci]` in the title of the merge commit. Merge only the commit that you checked, and say in the
  pull request which checks ran.
- **Additions of texts and data need no question first either.** The owner has agreed to all of them for good: when a
  batch passes the checks, put it on `main`, say what came in, and go on with the next. A pull request is not needed for
  them. That holds for uploads to the owner's Hugging Face dataset `cstr/crispfolio-sources`, too: new texts, and better versions
  in place of those offered, once licence and quality are checked (2026-12-28). Changes of the app or of how it behaves are not meant.
