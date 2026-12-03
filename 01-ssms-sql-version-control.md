# SQL database version control with SSMS 22 and GitHub

*Student lab guide · Import an existing database, build a new one, and deploy reviewed schema changes*

## Learning outcomes

Import SQL Server definitions into an SDK-style project, commit a baseline, review and merge a SQL change, resolve a real merge conflict, and verify the deployed database. Complete Exercise 1 or 2, then complete Exercises 3–6 in that repository. Before Exercise 3, complete [Git and GitHub for this lab](00-git-and-github.md). Repeat with the second example for additional practice.

## Before you start

1. Use Windows, a SQL Server lab instance, Git for Windows, and a GitHub account. Download [Git for Windows](https://git-scm.com/download/win) if `git --version` is not recognized. Download the [.NET 10 Windows x64 SDK](https://dotnet.microsoft.com/download/dotnet/10.0) if `dotnet --list-sdks` has no `10.0` line. Create the GitHub account at [github.com/signup](https://github.com/signup). Close PowerShell, open it again, and confirm both commands succeed. The sign-in steps are in sections 2 and 3 of [Git and GitHub for this lab](00-git-and-github.md).
2. Install SSMS 22.7 or later and add the **Database DevOps** workload. A default SSMS install does not include SQL projects, Solution Explorer project commands, or Schema Compare.
   1. Download the SSMS 22 bootstrapper from [https://aka.ms/ssmsfullsetup](https://aka.ms/ssmsfullsetup). The file is `vs_SSMS.exe`. The install steps are also on [Install SQL Server Management Studio](https://learn.microsoft.com/ssms/install/install). Run `vs_SSMS.exe` if SSMS 22 is not already installed. Approve the User Account Control prompt and choose **Continue**.
   2. Open **Visual Studio Installer**. On the **SQL Server Management Studio 22** card, click **Modify**.
   3. Open the **Workloads** tab and select **Database DevOps**. Leave the other workloads as they are.
   4. Click **Modify** and wait until the installer finishes. Then close and reopen SSMS.
   5. In SSMS, open **Help → About**. The version must be **22.7** or later. Create Project from Database and Schema Compare are not in earlier 22.x releases.
   6. Open **View → Solution Explorer**. If the menu item is missing, the Database DevOps workload is not installed. Return to Visual Studio Installer and select that workload.
3. Connect using your lab credentials. Run the query below and record the server, instance if applicable, and engine version. Choose the matching SQL Server target platform in your project. For example, SQL Server 2019 is version 15.x.
4. Save each SQL project in a new folder, for example `C:\SqlLabs\awlt-ssms-lab`. In that folder, run `git rev-parse --show-toplevel`. The result you want before Exercise 3 is `fatal: not a git repository`. If the command prints a folder path, you are inside an existing repository. Choose a folder outside it.
5. Arrange database permissions to read schema metadata and deploy changes. Have an administrator restore or create the lab databases if your account cannot do so. Ask one other person to be your GitHub reviewer. They need a GitHub account. You will invite them in Exercise 3. They must accept the invitation before they can approve a pull request.

```sql
SELECT SERVERPROPERTY('ServerName') AS server_name,
       SERVERPROPERTY('ProductVersion') AS version,
       DB_NAME() AS database_name;
```

**Expected result** — The tools are available and you know the exact server and database names. For SSMS 22 project requirements, see [Microsoft's SQL project tutorial](https://learn.microsoft.com/sql/tools/sql-database-projects/tutorials/create-deploy-sql-project).

## Exercise 1 · Import an existing database

1. Restore `AdventureWorksLT2019.bak` from the root of this repository as `AdventureWorksLT2019_SSMS_Lab`. In SSMS use **Databases → Restore Database → Device** and select that file. Under **Files**, use distinct data and log paths if another copy exists. Confirm the destination name before restoring. This is the AdventureWorks LT 2019 sample described on the [sample downloads page](https://learn.microsoft.com/sql/samples/adventureworks-install-configure). You can also ask your lab administrator to supply this restored copy. Leave the `.bak` out of the SQL project repository you create in Exercise 3.
2. Connect a query to `AdventureWorksLT2019_SSMS_Lab`. In Object Explorer, right-click the database and choose **New Query**. Run the following once against the clean lab copy to add the same procedure for every student. Both routines will be present before the import.

```sql
USE [AdventureWorksLT2019_SSMS_Lab];
GO
CREATE PROCEDURE dbo.uspLabSalesOrderStatus @Status tinyint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT dbo.ufnGetSalesOrderStatusText(@Status) AS status_text;
END;
GO
SELECT dbo.ufnGetSalesOrderStatusText(2) AS status_text;
EXEC dbo.uspLabSalesOrderStatus @Status = 2;
```

3. Confirm both results are `Approved`. In Object Explorer, right-click the database → **Tasks → Create Project from Database**. Select the lab copy and save the project locally. Open the generated `.sqlproj` if the editor does not open it automatically.
4. In **Solution Explorer**, open the imported definitions for `dbo.ufnGetSalesOrderStatusText` and `dbo.uspLabSalesOrderStatus`. Right-click the project → **Build**. Record the DACPAC path from the output.
5. Use GitHub repository name `awlt-ssms-lab` in Exercise 3. In Exercise 4, replace `'Approved'` with `'Approved v2'` in the status 2 branch of the function. Add `, @Status AS status_code` to the existing procedure's SELECT list.

**Expected result** — The project contains both definitions, the build succeeds, and the live baseline still returns `Approved`. [Import an existing database](https://learn.microsoft.com/sql/tools/sql-database-projects/tutorials/start-from-existing-database)

## Exercise 2 · Define a new database from source

1. Choose **File → New → Project → SQL Database Project**. In Solution Explorer use **Add → New Item** for a function and procedure, then replace the template content. Name the project `FabrikamSupport.SSMS`. Use the SQL Server platform matching your lab instance.
2. Save the two definitions below as `ufnTicketStatusText.sql` and `uspGetTicketStatusText.sql` inside the project. Keep each object in its own file.
3. Right-click the project → **Build**. Record the DACPAC path. Provision the empty target on the lab instance. Run this statement once in a fresh query connected to the intended server or ask your administrator to create the target.

```sql
CREATE DATABASE [FabrikamSupport_SSMS_Lab];
```

4. Use Exercise 3 to push the baseline to `fabrikam-sql-ssms-lab`. Use Exercise 5 to publish the baseline to `FabrikamSupport_SSMS_Lab`. Both routines should return `Open` for status 1. Then do Exercise 4 and redeploy the merged change.
5. In Exercise 4, change `N'Open'` to `N'Open v2'` and add `, @Status AS status_code` to the procedure's SELECT list.

```sql
-- ufnTicketStatusText.sql
CREATE FUNCTION dbo.ufnTicketStatusText (@Status tinyint)
RETURNS nvarchar(20)
AS
BEGIN
    RETURN CASE @Status
        WHEN 1 THEN N'Open'
        WHEN 2 THEN N'In progress'
        WHEN 3 THEN N'Closed'
        ELSE N'Unknown'
    END;
END;
```

```sql
-- uspGetTicketStatusText.sql
CREATE PROCEDURE dbo.uspGetTicketStatusText @Status tinyint
AS
BEGIN
    SET NOCOUNT ON;
    SELECT dbo.ufnTicketStatusText(@Status) AS status_text;
END;
```

**Expected result** — A newly created database contains both objects after baseline deployment and both return `Open` for status 1. [Create and deploy a SQL project](https://learn.microsoft.com/sql/tools/sql-database-projects/tutorials/create-deploy-sql-project)

## Exercise 3 · Create the GitHub repository

Complete [Git and GitHub for this lab](00-git-and-github.md) before this exercise. The click paths for a new repository, the first sign-in, inviting the reviewer, and protecting `main` are in that guide. The commands below are the ones for this project.

1. Create a private repository with the name from your earlier exercise (`awlt-ssms-lab` or `fabrikam-sql-ssms-lab`). Leave README, .gitignore, and license unchecked. Copy the HTTPS address. It looks like `https://github.com/OWNER/REPOSITORY.git`.
2. Open PowerShell in the project folder. `pwd` must show that folder. Run the next command and confirm the result is `fatal: not a git repository`.

```powershell
git rev-parse --show-toplevel
```

3. Create `.gitignore` in that same folder:

```powershell
@'
.vs/
bin/
obj/
*.dacpac
*.bacpac
*.bak
*.user
'@ | Set-Content -Encoding utf8 .gitignore
Get-Content .gitignore
```

4. In File Explorer, open every file that is not a `.sql` or `.sqlproj` file. Do not continue while a file contains a password, a connection string, or a token. An imported project can also contain permission scripts. Those scripts may be committed for this lab only when you have read them and they contain no secrets.
5. Save the first snapshot and upload it. Replace the name, email, and URL.

```powershell
git init -b main
git config --local user.name "Your Name"
git config --local user.email "YOUR_EMAIL"
git add --all
git diff --cached --name-only
git commit -m "Baseline database schema"
git remote add origin https://github.com/OWNER/REPOSITORY.git
git remote -v
git push -u origin main
```

   Read the file list before you commit. It includes the project and both SQL files. It does not include `.bak`, `bin`, `obj`, `.vs`, or a `.dacpac`. The push opens a browser sign-in. Sign in as the repository owner. The upload succeeded when PowerShell prints `main -> main`.
6. Refresh the GitHub repository. You see the project files and the commit message **Baseline database schema**. Click the message and copy the commit id into your notes.
7. Invite the reviewer with **Settings → Collaborators** (or **Collaborators and teams**), role **Write**. Wait until they accept the invitation.
8. Protect `main` with the steps in section 7 of the Git guide: require a pull request, require 1 approval, and dismiss stale approvals. If GitHub refuses the rule on your plan, say so in your notes and still get a voluntary approval on every pull request.

**Expected result** — GitHub shows the baseline commit and the original `.sql` definitions. With branch protection enforced, GitHub refuses a direct push to `main` and refuses a merge that has no approval. [Push local code](https://docs.github.com/en/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github) · [Branch protection](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)

## Exercise 4 · Compare, approve, merge, and handle conflicts

### 4.1 Change the two routines on a new branch

1. In PowerShell, in the project folder, start from the branch GitHub already has:

```powershell
git status
git switch main
git pull --ff-only
git switch -c feature/status-text
git status
```

   `git status` now says `On branch feature/status-text`. `git pull --ff-only` may say `Already up to date.` That is a successful result.
2. In **Solution Explorer**, edit the two files named in Exercise 1 or Exercise 2. Save both files and build the project. For AdventureWorks, change `'Approved'` to `'Approved v2'` and add `, @Status AS status_code` to the procedure `SELECT` list. For Fabrikam, change `N'Open'` to `N'Open v2'` and add the same column to that procedure.
3. See the edit, then save it as a commit. Copy the paths from the short status list, including quotes when a path contains spaces.

```powershell
git diff
git status --short
git add -- "PATH_TO_FUNCTION.sql" "PATH_TO_PROCEDURE.sql"
git diff --cached --name-only
git commit -m "Update status text and include status code"
git push -u origin feature/status-text
```

   `git diff --cached --name-only` prints only those two files. The push publishes the branch. `main` on GitHub is still the baseline.

### 4.2 Open the pull request and merge it

1. Refresh the repository home page. Click **Compare & pull request** when GitHub shows that banner. Otherwise click **Pull requests → New pull request**.
2. Set **base: main** and **compare: feature/status-text**. Open **Files changed** and confirm the two edits.
3. Click **Create pull request**.
4. In the right sidebar, click **Reviewers** and select the person who accepted the invitation.
5. The reviewer opens **Files changed → Review changes**, selects **Approve**, and clicks **Submit review**.
6. On **Conversation**, click **Merge pull request**, then **Confirm merge**. Copy the pull request address from the browser.
7. Bring the merge back to the PC and record the commit id:

```powershell
git switch main
git pull --ff-only
git log --oneline -5
```

   The top line is the merge or the feature commit now on `main`. Complete Exercise 5 for this merge before you start the conflict below.

**Expected result** — GitHub shows two modified definitions and a merged pull request. Local `main` contains both approved edits.

### 4.3 Create the conflict

Both branches below start from the same line, the `Approved v2` or `Open v2` label, and change it to different text.

1. Stay on the updated `main`. Create the first branch and change only the function label to `Review A`. Keep the quotes already used in that line.

```powershell
git switch main
git pull --ff-only
git switch -c feature/conflict-a
```

   Save the file, then:

```powershell
git diff
git add -- "PATH_TO_FUNCTION.sql"
git commit -m "Set status label to Review A"
git push -u origin feature/conflict-a
```

   Leave this branch unmerged.
2. Return to `main`, which still has `Approved v2` or `Open v2`. Create the second branch and change that same label to `Review B`.

```powershell
git switch main
git switch -c feature/conflict-b
```

```powershell
git diff
git add -- "PATH_TO_FUNCTION.sql"
git commit -m "Set status label to Review B"
git push -u origin feature/conflict-b
```

3. Open a pull request from `feature/conflict-b` into `main`. The reviewer approves it. Merge it.
4. Open a second pull request from `feature/conflict-a` into `main`. GitHub reports that the branch has conflicts because both pull requests changed the same line.

### 4.4 Resolve the conflict

1. On the PC, combine the updated `main` into branch A:

```powershell
git switch feature/conflict-a
git fetch origin
git merge origin/main
git status
```

   Git stops and names the conflicted file. Open that file in SSMS. You will see marker lines:

```text
<<<<<<< HEAD
=======
>>>>>>> origin/main
```

2. Delete the three marker lines. Leave one SQL line for that status value, using `Reviewed` and the same quote style as the neighboring lines. AdventureWorks uses `'Reviewed'`. Fabrikam uses `N'Reviewed'`.
3. Save the file and finish the merge. There is no `-u` on this push because the branch was pushed earlier.

```powershell
git add -- "PATH_TO_FUNCTION.sql"
git diff --cached --check
git commit -m "Resolve status label conflict"
git push
```

   `git diff --cached --check` prints nothing when the markers are gone. If it prints a marker warning, open the file and remove the remaining marker before you commit.
4. Build the project. Refresh the pull request for branch A. **Files changed** shows `Reviewed`. The old approval is dismissed because the branch changed. Ask the reviewer to approve again, then merge.
5. Update the PC:

```powershell
git switch main
git pull --ff-only
```

   If the merge resolution is wrong and you have not committed yet, `git merge --abort` returns the branch to the state before this merge.

**Expected result** — The pull request no longer reports a conflict, the function contains `Reviewed`, and the build succeeds. [Compare branches](https://docs.github.com/en/pull-requests/how-tos/commit-changes/comparing-commits) · [Resolve merge conflicts](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/resolving-a-merge-conflict-using-the-command-line)

## Exercise 5 · Publish, verify, and recover with Schema Compare

1. Confirm you are about to publish the commit you just merged. `git status` must say `nothing to commit, working tree clean`. If it lists edited files, stop and either commit them on the current branch or show the output to the instructor before you switch branches.

```powershell
git status
git switch main
git pull --ff-only
git log --oneline -3
```

   In **Solution Explorer**, right-click the project → **Build**. In the output, copy the full path of the `.dacpac` file. If the build fails, correct the error before you deploy. You can also build from PowerShell with `dotnet build .\YourProject.sqlproj`, using the actual file name.
2. Right-click the project → **Publish**. Select the exact server and lab database. Generate the deployment script. Check for both intended definitions and review unrelated operations. Keep **Block on possible data loss** enabled and **Drop objects not in source** disabled for this exercise. If a profile is loaded, ensure it does not exclude stored procedures or scalar-valued functions.
3. Click **Publish**. Open a fresh query against the same server and database. Use the relevant test below.

```sql
-- Existing database
SELECT SERVERPROPERTY('ServerName') AS server_name,
       DB_NAME() AS database_name,
       dbo.ufnGetSalesOrderStatusText(2) AS function_result;
EXEC dbo.uspLabSalesOrderStatus @Status = 2;
```

```sql
-- New database
SELECT SERVERPROPERTY('ServerName') AS server_name,
       DB_NAME() AS database_name,
       dbo.ufnTicketStatusText(1) AS function_result;
EXEC dbo.uspGetTicketStatusText @Status = 1;
```

**Expected result** — After the first feature PR, the existing lab returns `Approved v2` with procedure status code 2. The new lab returns `Open v2` with procedure status code 1. After deploying the conflict exercise, the function and procedure return `Reviewed`.

### If Publish succeeds but the object has the old definition

1. Open **Tools → Schema Compare**.
2. Set **Source** to the exact built **DACPAC**. Set **Target** to the connected lab **database**. Verify the source-to-target direction before applying.
3. Use **Options** to include the relevant types if you have narrowed the comparison. Include stored procedures and scalar-valued functions for this lab. Click **Compare**.
4. Inspect the left/right definitions. Select only the intended changed routines. On an empty target select required **Add** rows, including the function the procedure depends on. Exclude unrelated changes and delete rows. If a dependency prevents excluding a row, review the dependency before applying.
5. Click **Apply** and rerun the test query. Run Compare again to confirm that the selected differences are gone. If the edited text is missing from the source side, go back to the project file and build output. If the source is correct and Apply works, capture the Publish target, profile, and output for troubleshooting. The cause of any earlier unexplained Publish behavior must be established from those details.
6. If you purposely changed a routine directly in a lab database, the reverse import is **Database as Source → Project as Target**. Select only that change and apply it. Then run `git diff`, commit the SQL file on a new branch, and merge it with the pull request steps in Exercise 4.2.

**Expected result** — The intended routines change after Apply and are identical in a repeat comparison. These editor steps work without a standalone SqlPackage CLI command. [VS Code Publish](https://learn.microsoft.com/sql/tools/visual-studio-code-extensions/sql-database-projects/publish-database-project) · [SSMS Schema Compare](https://learn.microsoft.com/ssms/schema-compare) · [VS Code Schema Compare](https://learn.microsoft.com/sql/tools/visual-studio-code-extensions/mssql/mssql-schema-compare) · [SqlPackage publish properties](https://learn.microsoft.com/sql/tools/sqlpackage/sqlpackage-publish)

## Exercise 6 · Restore a prior version

This exercise returns the two SQL files to the baseline commit. The later commits stay in the history. Restoring these files does not restore rows in the database. Publish again after the pull request is merged.

1. Update `main` and create a branch for the rollback:

```powershell
git switch main
git pull --ff-only
git status
git switch -c rollback/status-demo
git log --oneline -- "PATH_TO_FUNCTION.sql"
```

   Replace the path with the function path from `git status --short` in an earlier exercise. The output is newest first. Find the line whose message is `Baseline database schema` and copy its short id. That id is `BASELINE_SHA` below.
2. Put the baseline text of both files into this branch. This replaces the whole file with that older snapshot, including the procedure's original `SELECT` list.

```powershell
git restore --source BASELINE_SHA -- "PATH_TO_FUNCTION.sql" "PATH_TO_PROCEDURE.sql"
git diff
git add -- "PATH_TO_FUNCTION.sql" "PATH_TO_PROCEDURE.sql"
git commit -m "Restore baseline status routines"
git push -u origin rollback/status-demo
```

   Read `git diff` before you commit. The function shows the original status word, `Approved` or `Open`. The procedure no longer adds `status_code`.
3. Open a pull request from `rollback/status-demo` into `main`. Use the same review and merge clicks as Exercise 4.2. Copy the pull request address.
4. Update the PC, build, and publish with Exercise 5:

```powershell
git switch main
git pull --ff-only
git log --oneline -8
```

5. Run the verification query from Exercise 5. Record three ids from `git log`: the baseline commit, the feature commit `Update status text and include status code`, and the rollback commit.

**Expected result** — GitHub keeps the feature commit and the rollback commit. SQL Server returns the original status text, and the procedure returns the original single column.

## Student evidence

- Baseline and feature commit IDs, approved PR URL, and resolved conflict PR URL.
- DACPAC path and intended server/database.
- Before/after query results for both routines.
- If Publish missed the change, the Schema Compare source/target definitions and the result after Apply.
