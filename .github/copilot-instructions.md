# GitHub Copilot instructions

Read the repository-root [AGENTS.md](../AGENTS.md) before proposing or
reviewing a change. It is the authoritative workflow and safety policy.

- Flag reproducible behavior regressions and compatibility breaks. Describe
  the affected input, expected behavior, and observed result.
- Public API, parsing, behavior, or documentation changes require matching
  tests; route documentation changes through [doc/README.md](../doc/README.md).
- For timezone transitions, compare with the resolved `timezone` dependency
  and do not assume one universal DST gap or overlap resolution.
- For prose changes, check accuracy and links. For changed examples, check
  that the example compiles or runs as appropriate.
