# Issue tracker: GitHub

Issues and specs for this repo live in GitHub Issues. Use the `gh` CLI for all
operations. Specify the upstream repository explicitly so the same command
works from a fork.

## Conventions

- **Read an issue**: `gh issue view <number> --repo MasterHiei/easy_date_time --json number,title,body,labels,state,url,comments`
- **List issues**: `gh issue list --repo MasterHiei/easy_date_time --state open --json number,title,body,labels,comments` with appropriate `--label` and `--state` filters.
- **Create an issue**: `gh issue create --repo MasterHiei/easy_date_time --title "..." --body "..."`, or `--body-file - <<'EOF'` for a multi-line body.
- **Comment on an issue**: `gh issue comment <number> --repo MasterHiei/easy_date_time --body "..."`
- **Apply / remove labels**: `gh issue edit <number> --repo MasterHiei/easy_date_time --add-label "..."` / `--remove-label "..."`
- **Close**: post the explanation with `gh issue comment <number> --repo MasterHiei/easy_date_time --body "..."`, then `gh issue close <number> --repo MasterHiei/easy_date_time`. On an already-closed issue, `gh issue close --comment` drops the comment and still exits 0.

Use the issue and maintainer clarifications to establish requirements. Link
the issue in the PR when one exists. Follow the
[repository authorization rules](../../AGENTS.md) for issue changes: reading
and listing are allowed; creating, commenting on, editing, or closing an issue
changes remote state and requires explicit authorization.

## Pull requests as a triage surface

**PRs as a request surface: no.**

## When a skill says "publish to the issue tracker"

Create a GitHub issue.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.
