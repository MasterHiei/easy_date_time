# AGENTS.md

## Before editing

- Run `git status --short`. Preserve existing changes, including untracked
  files.
- Use the requested branch or create a descriptive branch from `main`. Avoid
  tool-specific prefixes.
- Use this root guide across the repository. Add scoped guidance only when a
  subtree has distinct requirements.
- Keep repository guidance public: include no credentials, private operational
  details, or claims that cannot be verified from the repository.
- If the request is ambiguous or has competing interpretations, state your
  assumptions or ask before editing; name what is unclear instead of guessing.
  If a simpler approach exists, say so before implementing a larger one.

## Find the owner

- Find the implementation, callers, and tests for the affected behavior.
  Verify public behavior from source, tests, and the resolved dependency or SDK
  contract; don't infer timezone, DST, SDK, or parser behavior from a comment.
- Use the [domain guide](doc/agents/domain.md) for terminology and ADRs, the
  [documentation map](doc/README.md) for authored docs, and the
  [issue tracker guide](doc/agents/issue-tracker.md) for issue requirements.

## Change and verify

- Make the smallest coherent change that satisfies the request; don't add
  speculative abstractions, unrequested options, or defensive handling for
  impossible scenarios. `EasyDateTime` implements `DateTime`. Preserve public
  behavior in v0.x. Breaking changes require explicit maintainer approval and
  disclosure.
- Touch only what the task requires. Don't refactor or reformat adjacent code,
  comments, or docs; match existing style. Remove only unused imports,
  variables, or functions your change created, and mention unrelated dead code
  instead of deleting it.
- Keep instant-preserving conversion distinct from local-field relocation.
  Add boundary tests for DST gaps and overlaps when changing local-field
  construction or relocation.
- Define success criteria before editing. A behavior change starts with a test
  that reproduces the issue or proves the new behavior; multi-step work gets a
  short plan with a verification step per step. Update the docs and examples
  affected by a public change, using the owning sources named in
  [doc/README.md](doc/README.md), and update the tests that own changed
  examples. Follow the [contribution guide](CONTRIBUTING.md) for local checks
  and [CI](.github/workflows/ci.yml) for the enforced checks. Run the checks
  that cover the change and review the final diff. For trivial edits, use
  judgment.

## Git and remote operations

- Get explicit authorization before committing, pushing, merging, tagging,
  publishing, modifying remote issues, PRs or settings, rewriting history, or
  discarding work. That includes `reset`, `clean`, `checkout`/`restore`, and
  force-pushing; run them only when the user asked for that exact operation.
  Maintainers approve release notes, tags, and publication.
- For an authorized commit, stage only reviewed paths and exclude generated
  output. Check `git diff --check`, `git diff --cached --check`, and
  `git diff --cached`.

## Agent skills

### Issue tracker

Issues live in GitHub Issues. See `doc/agents/issue-tracker.md`.

### Domain docs

Single-context repository: `GLOSSARY.md` at the root and `doc/adr/` for
decisions. See `doc/agents/domain.md`.
