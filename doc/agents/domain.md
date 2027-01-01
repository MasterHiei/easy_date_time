# Domain guidance

Read [GLOSSARY.md](../../GLOSSARY.md) before changing date-time behavior or its
documentation, and use its terms. If a concept is missing, note the missing
term instead of inventing a name.

If `GLOSSARY.md` or `doc/adr/` is absent, continue without creating either one.
Read the relevant records in `doc/adr/` when changing an area they cover. If a
change would contradict an existing ADR, report the conflict instead of
overriding it.

## Architectural decisions

Record a decision only after explicit maintainer approval and when all of the
following apply:

1. The decision is accepted rather than still under evaluation.
2. It is materially hard to reverse.
3. Future contributors would find it surprising without the rationale.
4. Its rationale comes from a real trade-off and relies on facts expected to
   remain reliable across releases.

Create `doc/adr/` for the first qualifying decision. Start with
`0001-short-slug.md` and increment from the highest existing number. State the
context, the decision, and its rationale. Add status, alternatives, or
consequences only when they materially help future readers.

ADRs do not contain task notes, release plans, temporary diagnostics,
candidate APIs, or decisions still under evaluation. They do not reserve
future APIs or override implemented behavior.
