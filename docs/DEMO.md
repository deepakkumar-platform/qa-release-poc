# QA release automation POC: a walkthrough

I built this proof of concept to show how a QA release can be gated and deployed automatically
with GitHub Actions and Jira Cloud. Everything in this doc actually ran. The links point at real
runs in this repo, and where something did not work first time I say so, because those parts taught me the most.

Repo: https://github.com/deepakkumar-platform/qa-release-poc

---

## 1. The idea in one picture

```
 feature branch --PR into qa--> [ PR gates ] --> human approval --> auto-merge
                                    |                                   |
        Jira status = Ready for QA  |                                   v
        Jira Fix Version approved   |                        [ Deploy to QA ]
        NUnit (API)                 |                  app + dacpac (database)
        Jest (web)                  |                             |
        tSQLt (DB, temp SQL Server) |                       [ Sanity suite ]
                                                                  |
                                           GREEN: ticket -> "Deployed to QA"
                                           AMBER: comment failed tests for QA lead
                                           RED:   comment + GitHub issue + failed run
```

The point: a ticket can only reach QA if Jira says it is ready, and the result of the
deployment is written back to Jira without anyone copying anything by hand.

## 2. What is in the repo

| Path | What it is |
|---|---|
| `src/QaPoc.Api` | Small .NET 8 API (quote with discount tiers, orders) |
| `tests/QaPoc.Api.Tests` | NUnit tests (10) |
| `web/` | JS helper with Jest tests (5) |
| `database/QaPoc.Database` | SQL project that builds a **dacpac** (table, function, stored procedure) |
| `database/tests` + `database/tsqlt` | tSQLt unit tests and the tSQLt framework |
| `scripts/jira/*.sh` | The Jira calls, plain `curl` + `jq` with Basic auth |
| `scripts/sanity/*` | Sanity tests (`tests.tsv`), runner, and the grader |
| `scripts/db/*` | Start a throwaway SQL Server container, run tSQLt |
| `.github/workflows/pr-gates.yml` | The PR gates and auto-merge |
| `.github/workflows/deploy-qa.yml` | Deploy, sanity, report to Jira |

## 3. Setup (what I had to configure)

**Jira Cloud** (free personal site, team-managed project `KAN`):
- Statuses `Ready for QA` and `Deployed to QA`.
- Two versions: `QA-Release-1.0` with `[APPROVED]` in its description, and `QA-Release-2.0` with "Pending approval".
- Three tickets, all in "Ready for QA": KAN-1 (Fix Version 1.0, approved), KAN-2 (Fix Version 2.0, not approved), KAN-3 (no Fix Version).
- An API token from id.atlassian.com, used with my email for Basic auth.

**GitHub:**
- Secrets: `JIRA_USER_EMAIL`, `JIRA_API_TOKEN`. Variable: `JIRA_BASE_URL`. Nothing about Jira is hard-coded in the scripts. `lib.sh` refuses to run if they are missing.
- Branch protection on `qa`: the four gate jobs are required status checks.
- Environments: `qa-merge-approval` (required reviewer = me) and `qa`.

**Gotcha when setting secrets:** `gh secret set NAME` reads the value from stdin. I ran it from a place with no stdin and it stored an
**empty** secret, and the Jira gate then failed with "JIRA_API_TOKEN not set". Pass the value with `-b` or a pipe, or set it in the web UI, and check the list shows a fresh timestamp.

## 4. How each requirement is done

**Jira status check** - `check-status.sh KAN-1 "Ready for QA"`: `GET /rest/api/3/issue/KAN-1?fields=status`, compare, exit 1 if different.

**Jira release check** - `check-release.sh`: read the issue's `fixVersions`. Fail if there are none. Then require at least one of them to have `[APPROVED]` in its description.
Jira has no real "release approved" field, so **this marker is a convention I chose**. In a real company use whatever your team really uses (a custom field, a release status, a label).

**NUnit / Jest** - `dotnet test` and `npm test`, nothing special.

**tSQLt** - the job starts a SQL Server 2022 container on the runner, builds the dacpac, deploys it, installs tSQLt, runs `tSQLt.RunAll`. The server exists only for that job.
tSQLt needs CLR enabled and `TRUSTWORTHY ON` for the test database (done in `PrepareServer.sql`).

**Auto-merge** - last job, `gh pr merge --auto --squash`. It `needs` all four gates, so it only starts when they are green.

**Deploy on merge** - `deploy-qa.yml`: build, deploy dacpac with `sqlpackage`, start the app, health check, run sanity.

**Sanity gate (hybrid)** - `tests.tsv` has 4 `critical` and 12 `standard` tests; `grade.sh`:
- any critical failure -> **RED** (critical must be 100%)
- else standard >= 90% -> **GREEN**; 70-89% -> **AMBER**; below 70% -> **RED**

**Jira update from the result** - `transition.sh` (move to "Deployed to QA"), `comment.sh` (comment). RED also opens a GitHub issue and fails the run, which is the "alert the team" in this POC.

## 5. The scenarios I ran, and what happened

| # | Scenario | Result | Evidence |
|---|---|---|---|
| 1 | KAN-1, everything fine | 4 gates green, I approved, PR auto-merged, deploy ran, **GREEN**, KAN-1 moved to "Deployed to QA" | PR #1, PR #2, run 46913309715 |
| 2 | Ticket in wrong status (KAN-1 again, now "Deployed to QA") | Blocked: `Jira status gate FAILED: KAN-1 is "Deployed to QA", expected "Ready for QA"` | PR #4 (closed) |
| 3 | Release not approved (KAN-2) | Blocked: `Jira release gate FAILED: no approved release on KAN-2` | PR #5 (closed) |
| 4 | No Fix Version (KAN-3) | Blocked: `Jira release gate FAILED: KAN-3 has no Fix Version` | PR #6 (closed) |
| 5 | **AMBER**: 2 of 12 standard tests forced to fail (83%) | Run succeeds, Jira comment lists the failed tests for the QA lead | run 46913676232, KAN-2 |
| 6 | **RED**: a critical test forced to fail (3/4) | Jira comment, GitHub issue #3, run marked failed | run 46913684963, KAN-3 |

In scenarios 2-4 the other jobs (NUnit, Jest, tSQLt) still passed, but the Jira gate is a required check, so the PR cannot merge and the auto-merge job is skipped.

What the Jira comments looked like:

```
KAN-2  QA sanity AMBER - QA lead decision needed.
       All critical passed; standard 83% (70-89) - QA lead decision needed
       Failed tests:
       - [standard] quote 100 gets 5% (forced failure (demo))
       - [standard] orders list responds (forced failure (demo))
       Run: https://github.com/deepakkumar-platform/qa-release-poc/actions/runs/46913676232

KAN-3  QA sanity RED - deployment failed verification.
       Critical tests failed (3/4) - 100% required
       Failed tests:
       - [critical] create order works (forced failure (demo))
```

The failures in 5 and 6 are **forced** with the `force_fail` input of the manual run (`workflow_dispatch`), because I wanted a repeatable demo
and not a broken app. The grading code and the Jira calls are the real ones.

## 6. Things that went wrong (read this part)

1. **Empty secret.** Described in section 3. Always verify a secret got stored.
2. **.NET SDK on the runner.** `ubuntu-latest` had SDK 11 first, and the SQL project SDK (Microsoft.Build.Sql) failed with `MSB4019 ... NuGet.Build.Tasks.Pack ... not found`.
   Fix: a `global.json` pinning SDK 8 and `setup-dotnet` 8.0.x. Lesson: pin your toolchain, do not trust "latest".
3. **Auto-merge did not trigger the deploy.** The PR merged, but `deploy-qa.yml` never started. Merges done with the default `GITHUB_TOKEN` do not fire `push` workflows
   (GitHub does this on purpose to prevent loops). `workflow_dispatch` is exempt, so the auto-merge job now waits for the merge and dispatches the deploy itself (PR #2 proved it).
   The other option is a personal access token in `AUTOMERGE_TOKEN`, which the workflow already prefers if present.
4. **tSQLt syntax.** `EXEC tSQLt.AssertEquals @Actual = dbo.fn(...)` is not valid, because you cannot call a function inside EXEC arguments. Put the result in a variable first.
5. **Different tooling versions locally and on the runner.** Local `sqlpackage` needed a newer .NET runtime than I had. The runner was fine, so check what is actually running before debugging the wrong thing.

## 7. Honest deviations from a real setup

- **Approvals.** GitHub does not let you approve your own PR, and I am the only person here. So required PR approvals on `qa` are 0, and the human gate is a **required reviewer on the `qa-merge-approval` environment**: the auto-merge job waits until I click approve.
  With a team, switch to 1+ required PR reviews and drop the environment gate if you want.
- **"QA environment" is ephemeral.** The app and SQL Server run on the runner for the length of the job. That makes the pipeline fully real and repeatable, but nothing stays deployed. A real QA would be a server, App Service, or similar, and the deploy step is the only part that changes.
- **No rollback.** On RED the run fails and Jira gets a comment, but nothing is rolled back. Out of scope for the POC.
- **Release approval is a text marker** (`[APPROVED]`), see section 4.
- **Public repo** so Actions minutes and environments work on the free plan. No secrets are in it, but do not copy that choice for company code.
- **Sanity failures in the demo are forced.** See section 5.
- **GitHub runners** are hosted (`ubuntu-latest`), no self-hosted agent needed.

## 8. Run it yourself

1. Fork or copy the repo, create your Jira project, statuses, versions and tickets as in section 3.
2. Set the secrets and the variable, protection on `qa`, the two environments.
3. Create a branch from `qa` named with the ticket key (`feature/KAN-1-something`), push, open a PR into `qa`. The key is read from the PR title, branch, or body.
4. Approve the `qa-merge-approval` deployment when the gates are green.
5. For Amber/Red: Actions -> "Deploy to QA (CD)" -> Run workflow, `jira_key` = a ticket, `force_fail` = test names separated by `;`, for example `create order works` for Red.

## 9. Questions to think about

- Why is the Jira check a PR gate and not a step in the deploy?
- Why must critical tests be 100% while standard tests get a percentage? Who should decide on Amber?
- What would you change to make the release approval real instead of a text marker?
- What breaks if two PRs merge at the same time?
