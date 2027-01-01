# Issue tracker: GitHub

Issues and specs for this repo live in GitHub Issues. Use the `gh` CLI for all
operations. Specify the upstream repository explicitly so the same command
works from a fork.

## Conventions

- **Read an issue**:
  `gh issue view <number> --repo MasterHiei/easy_date_time --json number,title,body,labels,state,url,comments`
- **List issues**:
  `gh issue list --repo MasterHiei/easy_date_time --state open --json number,title,body,labels,comments`,
  adding `--label` or another `--state` filter as needed.
- **Create an issue**:
  `gh issue create --repo MasterHiei/easy_date_time --title "..." --body "..."`
- **Comment on an issue**:
  `gh issue comment <number> --repo MasterHiei/easy_date_time --body "..."`
- **Apply or remove labels**:
  `gh issue edit <number> --repo MasterHiei/easy_date_time --add-label "..."` /
  `--remove-label "..."`
- **Close**: post the explanation with
  `gh issue comment <number> --repo MasterHiei/easy_date_time --body "..."`,
  then `gh issue close <number> --repo MasterHiei/easy_date_time`. On an
  already-closed issue, `gh issue close --comment` drops the comment and still
  exits 0.

For a multi-line issue body, pass it on standard input:

```bash
gh issue create --repo MasterHiei/easy_date_time \
  --title "..." --body-file - <<'EOF'
Multi-line body
EOF
```

Use the issue and maintainer clarifications to establish requirements. Link
the issue in the PR when one exists. Follow the
[repository authorization rules](../../AGENTS.md) for issue changes: reading
and listing are allowed; creating, commenting on, editing, or closing an issue
changes remote state and requires explicit authorization.

## Pull requests

Do not treat a pull request as a request for new work. Open an issue instead.

## Skill requests

- To publish an item to the issue tracker, create a GitHub issue.
- To fetch a relevant ticket, read it as in **Read an issue** above.
