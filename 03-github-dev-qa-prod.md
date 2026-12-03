# Promote SQL Server changes from Dev to QA to Production

*Student lab guide · Three repositories, one DACPAC, and independently approved deployments*

## Learning outcomes

Build a database package once, promote the same bytes across three GitHub repositories, verify SQL Server at each stage, and require separate QA and Production approvals. Use the Fabrikam project from the new-database exercise in either editor guide. The Production target here is a lab database.

Complete [Git and GitHub for this lab](00-git-and-github.md) first. This guide repeats the clicks that are new here: three repositories, a clone, environments, secrets, variables, a personal access token, runners, and a deployment approval. When a step says "open a pull request", use section 9 of that guide.

## Exercise 1 · Create repositories and deployment targets

| Repository | Contents | GitHub environment | Database | Runner label |
|---|---|---|---|---|
| fabrikam-sql-dev | SQL project, build, and deployment workflow | development | FabrikamSupport_Dev | sql-dev |
| fabrikam-sql-qa | Release manifest and deployment workflow | qa | FabrikamSupport_QA | sql-qa |
| fabrikam-sql-prod | Release manifest, QA evidence, and deployment workflow | production | FabrikamSupport_ProdLab | sql-prod |

1. Create the three private repositories in the lab organization. Ask the instructor which organization to use. A personal account can hold the repositories, and the deployment-approval step later in this lab still requires GitHub Enterprise for a private repository.
   1. Click **+ → New repository**.
   2. Set **Owner** to that organization.
   3. Create `fabrikam-sql-dev`. Choose **Private**. Leave **Add a README** unchecked. Click **Create repository**. Copy the HTTPS address.
   4. Create `fabrikam-sql-qa` the same way, and select **Add a README** before you click **Create repository**. Copy the HTTPS address.
   5. Create `fabrikam-sql-prod` with **Add a README** selected. Copy the HTTPS address.
2. In a query connected to the lab server, create the targets below. If you lack permissions, have the lab administrator create them. Use a deployment login that can change only the database named in the connection string.

```sql
CREATE DATABASE FabrikamSupport_Dev;
GO
CREATE DATABASE FabrikamSupport_QA;
GO
CREATE DATABASE FabrikamSupport_ProdLab;
GO
```

3. Put the `Open v2` Fabrikam project into Dev. Do this before you protect `main`. The function returns `Open v2` for status 1 and the procedure includes `status_code`.
   1. In the editor-lab repository, find the feature commit:

```powershell
cd C:\SqlLabs\your-fabrikam-editor-folder
git switch main
git pull --ff-only
git log --oneline
```

      Copy the id on the line `Update status text and include status code`. That id is `FEATURE_SHA`.
   2. Export that commit to a new folder. This export has no `.git` folder, so it does not include the later `Reviewed` or rollback commits.

```powershell
New-Item -ItemType Directory -Force C:\SqlLabs\open-v2 | Out-Null
git archive FEATURE_SHA -o C:\SqlLabs\open-v2.zip
Expand-Archive C:\SqlLabs\open-v2.zip -DestinationPath C:\SqlLabs\open-v2 -Force
```

   3. Download the empty Dev repository and copy the export into it:

```powershell
cd C:\SqlLabs
git clone https://github.com/ORG/fabrikam-sql-dev.git
Get-ChildItem -Force C:\SqlLabs\open-v2 | Copy-Item -Destination C:\SqlLabs\fabrikam-sql-dev -Recurse -Force
cd C:\SqlLabs\fabrikam-sql-dev
git status
```

      `git clone` may say you cloned an empty repository. That is expected. `git status` lists the SQL project files as untracked.
   4. Commit and upload. Use your own name, email, and the Dev URL if `origin` is not already set. `git remote -v` shows the URL after a clone.

```powershell
git config --local user.name "Your Name"
git config --local user.email "YOUR_EMAIL"
git add --all
git diff --cached --name-only
git commit -m "Baseline database schema"
git push -u origin main
```

      Sign in in the browser if Git asks. Refresh the Dev repository and confirm the SQL files are on `main`.
4. On each runner machine, install Git, SqlPackage, GitHub CLI, and the PowerShell `SqlServer` module. Use these downloads:
   - Git for Windows: [https://git-scm.com/download/win](https://git-scm.com/download/win)
   - SqlPackage, machine-wide installer: [https://aka.ms/dacfx-msi](https://aka.ms/dacfx-msi). Run `DacFramework.msi`. It installs `sqlpackage` to `C:\Program Files\Microsoft SQL Server\170\DAC\bin`.
   - GitHub CLI: [https://cli.github.com/](https://cli.github.com/)
   - `SqlServer` module: the commands below, from the [PowerShell Gallery package](https://www.powershellgallery.com/packages/SqlServer)

   Open PowerShell as the account the runner service will use and run:

```powershell
Install-Module -Name SqlServer -Scope AllUsers -Force
Import-Module SqlServer
Get-Command Invoke-Sqlcmd | Format-List Source
sqlpackage /Version
gh --version
```

   `Source` must point at the `SqlServer` module. The older `SQLPS` module has an `Invoke-Sqlcmd` command that does not accept `-ConnectionString`, and the deployment script fails if that copy is the one PowerShell finds. If PowerShell does not recognize `sqlpackage`, add `C:\Program Files\Microsoft SQL Server\170\DAC\bin` to the system `Path` and open a new PowerShell window. If Windows Application Control blocks SqlPackage, ask the instructor for an approved machine. Schema Compare in the editor lab is a separate exercise and does not replace this install.
5. Register one Windows runner for each repository. Repeat these clicks three times, once in Dev, once in QA, and once in Production.
   1. Open the repository → **Settings → Actions → Runners → New self-hosted runner**.
   2. Choose **Windows** and **x64**.
   3. On that repository's runner machine, open PowerShell as Administrator. Create `C:\actions-runner` only for this repository. If one machine runs more than one runner, use a separate folder per repository, such as `C:\actions-runner-dev`.
   4. Run the download, extract, and `.\config.cmd` commands shown on the GitHub page, in that order. The token on the page expires after one hour. If it expires, return to this page and start again.
   5. When `config.cmd` asks for additional labels, enter only the label from the table: `sql-dev`, `sql-qa`, or `sql-prod`.
   6. When it asks to run the runner as a service, answer **Y**.
   7. Return to **Settings → Actions → Runners**. The runner status is **Idle**, and its labels include `self-hosted`, `windows`, and the label you typed. The workflow uses the lowercase `windows` label from the [runner documentation](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/use-in-a-workflow). The operating-system choice on the setup page is still **Windows**.
6. Protect `main` in all three repositories. Use section 7 of the Git guide: require a pull request, require 1 approval, and dismiss stale approvals. After this, a direct `git push` to `main` is rejected. Later files are added with the pull request steps in Exercise 2.
7. Create the environments.
   1. In Dev, open **Settings → Environments → New environment**. Name it `development`. Click **Configure environment**.
   2. Under **Deployment branches and tags**, choose **Selected branches and tags**, add a branch rule, and enter `main`.
   3. In QA, create an environment named `qa`. Limit deployments to `main`. Open **Required reviewers**, select the QA approver, and save. Select **Prevent self-review** when it is shown. Leave administrator bypass off when that option is shown. The QA approver and the Production approver are different people.
   4. In Production, create an environment named `production` and repeat the QA settings with the Production approver.
8. **Plan requirement:** On GitHub Free, Pro, and Team, required deployment reviewers apply to public repositories. This private lab uses a GitHub Enterprise plan so QA and Production can wait for a reviewer. When the plan has no private-repository environment protection, complete the branch-protection review and write "no environment approval gate" in your notes.
9. Add the environment secret `SQL_CONNECTION_STRING` on each environment. Open the environment page, click **Add environment secret**, and set the name to `SQL_CONNECTION_STRING`. Use the pattern below with that environment's database name. The runner service account must be able to log in, and its machine must trust the SQL Server certificate. Store this value only in the secret. Do not put it in a file or a commit.

```text
Server=YOUR_SERVER_OR_SERVER\INSTANCE;Database=FabrikamSupport_Dev;Integrated Security=True;Encrypt=True;TrustServerCertificate=False;
```

10. Create the read token used by QA and Production. GitHub shows the token once. Copy it immediately into the environment secret, then close the page.
    1. Click your profile picture → **Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token**.
    2. Name the QA token `lab-qa-read`. Set the expiration to the lab's end date. **Resource owner** is the organization that owns the repositories. Under **Only select repositories**, select `fabrikam-sql-dev`. Under **Repository permissions**, set **Actions** to **Read-only**. Generate the token.
    3. In the QA repository, open **Settings → Environments → qa → Add environment secret**. Name it `PROMOTION_READ_TOKEN` and paste the token.
    4. Generate a second token named `lab-prod-read`. Select both `fabrikam-sql-dev` and `fabrikam-sql-qa`. Set **Actions** to **Read-only** and **Contents** to **Read-only**. Generate it.
    5. Store that second token as `PROMOTION_READ_TOKEN` on the Production environment `production`.
    6. If the organization says the token is waiting for approval, an organization owner approves it under the organization's token requests before the workflow can use it.
11. Add repository variables. These are not secrets. Open the repository → **Settings → Secrets and variables → Actions → Variables → New repository variable**. Create each row below in the repository named in that row.

| Repository | Variables |
|---|---|
| Dev | `SQL_PROJECT_PATH` is the `.sqlproj` path relative to the repository root, such as `FabrikamSupport.SSMS.sqlproj`. `SQL_DACPAC_NAME` is the build output file name, usually the project name plus `.dacpac`. `EXPECTED_STATUS_TEXT` = `Open v2`. |
| QA | `DEV_REPOSITORY` = `ORG/fabrikam-sql-dev` |
| Production | `DEV_REPOSITORY` = `ORG/fabrikam-sql-dev`. `QA_REPOSITORY` = `ORG/fabrikam-sql-qa`. |

**Expected result** — Three databases, isolated runner identities, protected branches, and QA/Production reviewers in place. [Manage environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) · [Review deployments and plan requirements](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/review-deployments) · [Add self-hosted runners](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/add-runners)

## Exercise 2 · Install the deployment script and workflows

`main` is protected, so each file below is added on a branch and merged with a pull request. Copy the files from the `templates` folder in this repository. Commit those copies into the Dev, QA, and Production repositories. Leave this documentation repository without a `.github/workflows` folder. A workflow here would start a build, and this folder has no SQL project.

| Copy this file | To this path |
|---|---|
| `templates/automation/Publish-LabDatabase.ps1` | `automation/Publish-LabDatabase.ps1` in Dev, QA, and Production |
| `templates/dev/build-dev.yml` | `.github/workflows/build-dev.yml` in Dev |
| `templates/qa/promote.yml` | `.github/workflows/promote.yml` in QA |
| `templates/prod/promote.yml` | `.github/workflows/promote.yml` in Production |

The Production file is already set to the `production` environment, the `sql-prod` runner label, and `STAGE: production`. Use that file as it is.

Clone QA and Production first. Dev is already cloned from Exercise 1.

```powershell
cd C:\SqlLabs
git clone https://github.com/ORG/fabrikam-sql-qa.git
git clone https://github.com/ORG/fabrikam-sql-prod.git
```

For one file:

1. Open PowerShell in that repository folder. `git status` says `On branch main` and the working tree is clean.

```powershell
git switch main
git pull --ff-only
git switch -c add-deployment-files
```

2. Create the destination folders and copy the shared script. Set `$lab` to the folder that contains this guide. Run this inside the cloned repository.

```powershell
$lab = "C:\path\to\SQLToGitHub"
New-Item -ItemType Directory -Force automation, .github\workflows | Out-Null
Copy-Item "$lab\templates\automation\Publish-LabDatabase.ps1" .\automation\
```

   Then copy one workflow file. In Dev: `Copy-Item "$lab\templates\dev\build-dev.yml" .\.github\workflows\build-dev.yml`. In QA: `Copy-Item "$lab\templates\qa\promote.yml" .\.github\workflows\promote.yml`. In Production: `Copy-Item "$lab\templates\prod\promote.yml" .\.github\workflows\promote.yml`. Dev does not get `promote.yml`. QA and Production do not get `build-dev.yml`.
3. Commit only that file and upload the branch:

```powershell
git status --short
git add -- "PATH_YOU_ADDED"
git diff --cached --name-only
git commit -m "Add deployment automation"
git push -u origin add-deployment-files
```

4. Open a pull request from `add-deployment-files` into `main`. Read **Files changed**. The reviewer approves, then you merge.
5. Return to `main` and download the merge:

```powershell
git switch main
git pull --ff-only
```

Use a new branch name for the next file, such as `add-dev-workflow`. You can group every new file for one repository into one branch and one pull request. QA and Production get the same script plus `promote.yml`. Dev gets the script plus `build-dev.yml`.

Before the first automated publish, preview the plan against each lab target with the editor guide. Publishing compares the whole project against the target.

### 2.1 Shared deployment script

Save as `automation/Publish-LabDatabase.ps1` in all three repositories.

```powershell
param(
    [Parameter(Mandatory)][string] $Dacpac,
    [Parameter(Mandatory)][string] $ExpectedStatus
)
$ErrorActionPreference = 'Stop'
if (-not $env:SQL_CONNECTION_STRING) { throw 'Missing target connection secret.' }
Import-Module SqlServer -ErrorAction Stop
$arguments = @(
    '/Action:Publish'
    "/SourceFile:$Dacpac"
    "/TargetConnectionString:$env:SQL_CONNECTION_STRING"
    '/p:BlockOnPossibleDataLoss=True'
    '/p:DropObjectsNotInSource=False'
)
& sqlpackage @arguments
if ($LASTEXITCODE -ne 0) { throw "SqlPackage failed: $LASTEXITCODE" }
$query = @'
CREATE TABLE #result (status_text nvarchar(20), status_code tinyint);
INSERT INTO #result EXEC dbo.uspGetTicketStatusText @Status = 1;
IF (SELECT COUNT(*) FROM #result) <> 1
    THROW 50001, 'Unexpected procedure row count.', 1;
SELECT DB_NAME() AS database_name,
       dbo.ufnTicketStatusText(1) AS function_status,
       status_text,
       status_code
FROM #result;
'@
$result = Invoke-Sqlcmd -ConnectionString $env:SQL_CONNECTION_STRING -Query $query -AbortOnError -DisableVariables -DisableCommands -ErrorAction Stop
if ($result.function_status -cne $ExpectedStatus -or
    $result.status_text -cne $ExpectedStatus -or $result.status_code -ne 1) {
    throw 'Function or procedure returned an unexpected result.'
}
$result | Format-Table -AutoSize
```

### 2.2 Dev build and deployment

Save as `.github/workflows/build-dev.yml` in Dev. Match the SDK to any `global.json` in your SQL project. The PR job builds on a GitHub-hosted runner. The deployment runs only on `main`.

```yaml
name: Build and deploy Dev
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
  workflow_dispatch:
permissions:
  contents: read
jobs:
  build:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - uses: actions/setup-dotnet@v5
        with:
          dotnet-version: '10.0.x'
      - name: Build and identify the package
        shell: pwsh
        env:
          PROJECT: ${{ vars.SQL_PROJECT_PATH }}
          DACPAC_NAME: ${{ vars.SQL_DACPAC_NAME }}
          EXPECTED_STATUS: ${{ vars.EXPECTED_STATUS_TEXT }}
        run: |
          $ErrorActionPreference = 'Stop'
          if (-not $env:PROJECT -or -not $env:DACPAC_NAME -or -not $env:EXPECTED_STATUS) {
            throw 'Set all three Dev variables.'
          }
          dotnet build $env:PROJECT --configuration Release --output build-output
          if ($LASTEXITCODE -ne 0) { throw 'SQL build failed.' }
          New-Item -ItemType Directory -Path release | Out-Null
          Copy-Item -LiteralPath (Join-Path build-output $env:DACPAC_NAME) release/schema.dacpac
          $hash = (Get-FileHash release/schema.dacpac -Algorithm SHA256).Hash
          $env:EXPECTED_STATUS | Set-Content release/expected-status.txt
          "Dev run: $env:GITHUB_RUN_ID" >> $env:GITHUB_STEP_SUMMARY
          "Dev commit: $env:GITHUB_SHA" >> $env:GITHUB_STEP_SUMMARY
          "DACPAC SHA-256: $hash" >> $env:GITHUB_STEP_SUMMARY
      - uses: actions/upload-artifact@v7
        if: github.ref == 'refs/heads/main'
        with:
          name: sql-schema
          path: release/
          if-no-files-found: error
          retention-days: 30
  deploy-dev:
    if: github.ref == 'refs/heads/main'
    needs: build
    environment: development
    runs-on: [self-hosted, windows, sql-dev]
    concurrency:
      group: sql-dev
      cancel-in-progress: false
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - uses: actions/download-artifact@v7
        with:
          name: sql-schema
          path: release
      - name: Deploy and verify Dev
        shell: powershell
        env:
          SQL_CONNECTION_STRING: ${{ secrets.SQL_CONNECTION_STRING }}
        run: |
          $expected = (Get-Content release/expected-status.txt -Raw).Trim()
          ./automation/Publish-LabDatabase.ps1 -Dacpac release/schema.dacpac -ExpectedStatus $expected
```

### 2.3 QA and Production promotion

The QA file is shown below. The Production file in `templates/prod/promote.yml` is the same workflow with `environment: production`, `windows` plus `sql-prod`, and `STAGE: production`.

```yaml
name: Promote SQL schema
on:
  push:
    branches: [main]
    paths: ['release.json']
  workflow_dispatch:
permissions:
  contents: read
jobs:
  deploy:
    if: github.ref == 'refs/heads/main'
    environment: qa
    runs-on: [self-hosted, windows, sql-qa]
    concurrency:
      group: sql-promotion
      cancel-in-progress: false
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - name: Verify release, deploy, and smoke test
        shell: powershell
        env:
          STAGE: qa
          DEV_REPOSITORY: ${{ vars.DEV_REPOSITORY }}
          QA_REPOSITORY: ${{ vars.QA_REPOSITORY }}
          GH_TOKEN: ${{ secrets.PROMOTION_READ_TOKEN }}
          SQL_CONNECTION_STRING: ${{ secrets.SQL_CONNECTION_STRING }}
        run: |
          $ErrorActionPreference = 'Stop'
          $manifest = Get-Content release.json -Raw | ConvertFrom-Json

          function Get-VerifiedRun($repository, $runId, $workflowPath) {
            if ($repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or
                "$runId" -notmatch '^[1-9][0-9]*$') { throw 'Invalid repository or run ID.' }
            $json = gh api "repos/$repository/actions/runs/$runId"
            if ($LASTEXITCODE -ne 0) { throw "Cannot read run $runId." }
            $run = ($json -join [Environment]::NewLine) | ConvertFrom-Json
            if ($run.conclusion -ne 'success' -or $run.head_branch -ne 'main' -or
                $run.event -notin @('push', 'workflow_dispatch') -or $run.path -ne $workflowPath) {
              throw "Run $runId did not pass the expected main-branch workflow."
            }
            return $run
          }

          if ($manifest.sha256 -notmatch '^[a-fA-F0-9]{64}$') { throw 'Invalid SHA-256.' }
          $dev = Get-VerifiedRun $env:DEV_REPOSITORY $manifest.dev_run_id '.github/workflows/build-dev.yml'
          if ($dev.head_sha -ne $manifest.dev_commit) { throw 'Dev commit does not match.' }

          if ($env:STAGE -eq 'production') {
            $qa = Get-VerifiedRun $env:QA_REPOSITORY $manifest.qa_run_id '.github/workflows/promote.yml'
            $qaManifestApi = "repos/$env:QA_REPOSITORY/contents/release.json?ref=$($qa.head_sha)"
            $contents = gh api -H 'Accept: application/vnd.github.raw+json' $qaManifestApi
            if ($LASTEXITCODE -ne 0) { throw 'Cannot read QA release evidence.' }
            $tested = ($contents -join [Environment]::NewLine) | ConvertFrom-Json
            if ($tested.dev_run_id -ne $manifest.dev_run_id -or
                $tested.dev_commit -ne $manifest.dev_commit -or
                $tested.sha256 -ne $manifest.sha256) {
              throw 'QA tested a different release.'
            }
          }

          $packageDir = Join-Path $env:RUNNER_TEMP "sql-$env:GITHUB_RUN_ID-$env:GITHUB_RUN_ATTEMPT"
          gh run download "$($manifest.dev_run_id)" --repo $env:DEV_REPOSITORY --name sql-schema --dir $packageDir
          if ($LASTEXITCODE -ne 0) { throw 'Artifact download failed. Check access and retention.' }
          $dacpac = Join-Path $packageDir 'schema.dacpac'
          if ((Get-FileHash -LiteralPath $dacpac -Algorithm SHA256).Hash -ne $manifest.sha256) {
            throw 'DACPAC hash does not match the reviewed manifest.'
          }
          $expected = (Get-Content (Join-Path $packageDir 'expected-status.txt') -Raw).Trim()
          ./automation/Publish-LabDatabase.ps1 -Dacpac $dacpac -ExpectedStatus $expected
          "Promoted Dev run $($manifest.dev_run_id), commit $($manifest.dev_commit), DACPAC $($manifest.sha256)." >> $env:GITHUB_STEP_SUMMARY
```

**Expected result** — Dev creates one artifact. QA and Production consume the same DACPAC and verify its hash. Production also verifies that the successful QA run used the same manifest. [SqlPackage Publish](https://learn.microsoft.com/sql/tools/sqlpackage/sqlpackage-publish) · [Invoke-Sqlcmd](https://learn.microsoft.com/powershell/module/sqlserver/invoke-sqlcmd) · [Artifacts](https://docs.github.com/en/actions/tutorials/store-and-share-data) · [GitHub CLI download](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts) · [Runs API](https://docs.github.com/en/rest/actions/workflow-runs#get-a-workflow-run) · [Contents API](https://docs.github.com/en/rest/repos/contents#get-repository-content)

## Exercise 3 · Promote an approved release

1. Merge the Dev pull request that added `build-dev.yml`. GitHub starts **Build and deploy Dev** because the workflow runs on a push to `main`. If the run does not appear, open the Dev repository, click **Actions**, click **Build and deploy Dev**, click **Run workflow**, choose branch **main**, and click **Run workflow**.
2. Click the run title. Wait until the build job and the deploy job are green. Open the **Summary** tab. Copy the three lines the build wrote:
   - `Dev run:` is `dev_run_id`. The same number is in the browser address after `/actions/runs/`.
   - `Dev commit:` is the 40-character commit id.
   - `DACPAC SHA-256:` is the 64-character hash.
3. After this build has reported on a pull request at least once, open Dev → **Settings → Branches**, edit the `main` rule, select **Require status checks to pass before merging**, search for `build`, add that check, and save.
4. In the QA clone, add `release.json` on a branch. Keep the quotation marks in the sample. Replace only the three placeholder values with the values from the Dev summary.

```powershell
cd C:\SqlLabs\fabrikam-sql-qa
git switch main
git pull --ff-only
git switch -c release/dev-to-qa
```

   Save this file as `release.json` in the repository root:

```json
{
  "dev_run_id": "REPLACE_WITH_DEV_RUN_ID",
  "dev_commit": "REPLACE_WITH_COMMIT_SHA",
  "sha256": "REPLACE_WITH_DACPAC_SHA256"
}
```

```powershell
git add -- release.json
git diff --cached
git commit -m "Promote Dev release to QA"
git push -u origin release/dev-to-qa
```

5. Open a pull request from `release/dev-to-qa` into `main`. On **Files changed**, compare the three values with the Dev summary. The reviewer approves. Merge. Then:

```powershell
git switch main
git pull --ff-only
```

6. Open the QA repository → **Actions** → the new **Promote SQL schema** run. The deploy job stays yellow and says **Waiting** or **Review pending deployments**. Sign in as the QA approver, click **Review deployments**, select **qa**, and click **Approve and deploy**. A comment is optional.
7. When the job is green, open its **Summary**. The address after `/actions/runs/` is the QA run id. Copy it.
8. Repeat steps 4 and 5 in `C:\SqlLabs\fabrikam-sql-prod` on a branch named `release/qa-to-prod`. Save this complete file as `release.json`. A missing comma makes the workflow fail before it reads the values.

```json
{
  "dev_run_id": "REPLACE_WITH_DEV_RUN_ID",
  "dev_commit": "REPLACE_WITH_COMMIT_SHA",
  "sha256": "REPLACE_WITH_DACPAC_SHA256",
  "qa_run_id": "REPLACE_WITH_QA_RUN_ID"
}
```

   On **Files changed**, the reviewer checks that the QA run id belongs to the successful run from step 7 and that the hash matches the Dev summary.
9. The Production approver opens the waiting Production run, clicks **Review deployments**, selects **production**, and clicks **Approve and deploy**.
10. Open a separate SQL query on each target. Confirm the database name and both results.

```sql
SELECT DB_NAME() AS database_name,
       dbo.ufnTicketStatusText(1) AS status_text;
EXEC dbo.uspGetTicketStatusText @Status = 1;
```

**Expected result** — Dev deploys first, QA deploys after QA approval, and Production deploys after its own approval and a matching QA check. Each returns `Open v2` and the procedure returns status code 1.

## Exercise 4 · Test failure and rollback

Each test uses a new branch and a pull request. Repeat the PowerShell commands from Exercise 3 step 4, and change the branch name for each test, for example `release/reject-demo`. Keep one release waiting in an environment at a time. The approver reads the run summary and confirms it is the release intended for that environment before approving.

| Test | What you do | What you should see |
|---|---|---|
| Deployment rejection | In QA, open a pull request that changes `release.json` to the same valid Dev values, merge it, and on the waiting run click **Review deployments → Reject** | The job ends without a SqlPackage publish in the log |
| Wrong artifact hash | In a new QA pull request, change one character of `sha256` to another hexadecimal character so it is still 64 characters, then merge | The QA job fails on the hash check. The log has no SqlPackage publish |
| Wrong QA evidence | After a second successful QA run exists, open a Production pull request that uses the new Dev run and the older QA run id | Production fails before SqlPackage and reports that QA tested a different release |
| Artifact expired | Put an old, expired Dev run id in a new manifest. For the lab, describe this case if you cannot wait for retention to expire | The download fails. Build a new Dev run and promote that run id instead |
| Routine rollback | Follow the steps under the table | All three databases show the reviewed prior text |

Rollback steps:

1. In the Dev clone, create a branch from `main`:

```powershell
cd C:\SqlLabs\fabrikam-sql-dev
git switch main
git pull --ff-only
git switch -c rollback/open-text
```

   Edit only `ufnTicketStatusText.sql` so status 1 returns `N'Open'` again. Leave `uspGetTicketStatusText.sql` as it is, including `status_code`.
2. Commit and upload that branch, then open a pull request and merge it after review:

```powershell
git status --short
git add -- "PATH_TO_FUNCTION.sql"
git commit -m "Restore Open status text"
git push -u origin rollback/open-text
```

   Use the function path printed by `git status --short`. The pull request clicks are in section 9 of the Git guide.
3. In Dev → **Settings → Secrets and variables → Actions → Variables**, change `EXPECTED_STATUS_TEXT` from `Open v2` to `Open`.
4. Run **Build and deploy Dev** again. Copy the new run id, commit, and hash from the summary.
5. Promote that release through QA and Production with Exercise 3. Each approval is a new approval for this release.
6. Run the verification query on all three databases. The status text is `Open`, and the procedure still returns status code 1.

Keep one release in flight per environment in the lab. Reviewers should check that each waiting deployment is the release intended for that environment. Job concurrency serializes deployment jobs but does not guarantee FIFO ordering. For ongoing use, pin actions to reviewed full commit SHAs, protect workflow and deployment-script edits with designated owners, and store packages for your required retention period. A smoke test runs after publish. If it fails, the job fails and promotion stops, but a separate reviewed recovery is needed for changes already applied.

**Submit** — Dev, QA and Production PR and run links, both deployment approvals, the Dev commit and DACPAC checksum, and live query output from each target.

*Validation scope* — The steps are grounded in the linked GitHub and Microsoft documentation. Running the lab requires your GitHub organization, SQL Server and authorized Windows runners.
