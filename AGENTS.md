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
- If the request is ambiguous, state your assumptions or ask before editing.
  Name what is unclear instead of guessing.
- If a simpler approach exists, say so before implementing a larger one.

## Find the owner

- Find the implementation, callers, and tests for the affected behavior.
  Verify public behavior from source, tests, and the resolved dependency or SDK
  contract; don't infer timezone, DST, SDK, or parser behavior from a comment.
- Read the [domain guide](doc/agents/domain.md) for terminology and ADRs, the
  [documentation map](doc/README.md) for authored docs, and the
  [issue tracker guide](doc/agents/issue-tracker.md) for issue requirements.

## Change and verify

- Make the smallest coherent change that satisfies the request. Avoid
  speculative abstractions, unrequested options, and defensive handling for
  impossible scenarios.
- Preserve public behavior in v0.x. `EasyDateTime` implements `DateTime`.
- Get explicit maintainer approval and disclose any breaking change.
- Touch only what the task requires. Match existing style; don't refactor or
  reformat adjacent code, comments, or docs.
- Remove only unused imports, variables, or functions your change created.
  Mention unrelated dead code instead of deleting it.
- Keep instant-preserving conversion distinct from local-field relocation.
  Add boundary tests for timezone gaps and overlaps when changing local-field
  construction or relocation.
- Define success criteria before editing. Start a behavior change with a test
  that reproduces the issue or proves the new behavior.
- For multi-step work, keep a short plan with a verification step for each part.
- Use judgment for trivial edits.
- Update the docs and examples affected by a public change, using the owning
  sources named in [doc/README.md](doc/README.md), and update the tests that own
  changed examples.
- Follow the local checks in [CONTRIBUTING.md](CONTRIBUTING.md) and the enforced
  checks in [CI](.github/workflows/ci.yml). Run the checks that cover the change
  and review the final diff.

## Git and remote operations

- Get explicit authorization before committing, pushing, merging, tagging,
  publishing, modifying remote issues, PRs, or settings, rewriting history, or
  discarding work. This includes `reset`, `clean`, `checkout`/`restore`, and
  force-pushing; run them only when requested. Maintainers approve release
  notes, tags, and publication.
- For an authorized commit, stage only reviewed paths and exclude generated
  output. Check `git diff --check`, `git diff --cached --check`, and
  `git diff --cached`.

## Agent skills

### Issue tracker

Issues live in GitHub Issues. See `doc/agents/issue-tracker.md`.

### Domain docs

Single-context repository: `GLOSSARY.md` at the root and `doc/adr/` for
decisions. See `doc/agents/domain.md`.
