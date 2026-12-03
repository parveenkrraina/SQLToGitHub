# SQLToGitHub

Hands-on labs for keeping SQL Server database definitions in GitHub and promoting one reviewed package from Dev to QA to a lab Production database.

You will put schema in a SQL project, review changes with pull requests, publish a DACPAC, and prove the live database matches the source you merged. The Production database in the last lab is a lab target named `FabrikamSupport_ProdLab`.

## Which guide to use

| Guide | You use | You practice |
|---|---|---|
| [Git and GitHub](00-git-and-github.md) | PowerShell and github.com | The words, clicks, and commands used in every later exercise |
| [SSMS 22 and GitHub](01-ssms-sql-version-control.md) | SQL Server Management Studio 22 | Import or create a project, review a change, resolve a merge conflict, publish, and roll back |
| [VS Code and GitHub](02-vscode-sql-version-control.md) | Visual Studio Code | The same outcomes with the SQL Server and SQL Database Projects extensions |
| [Dev, QA, and Production](03-github-dev-qa-prod.md) | GitHub Actions | Build one DACPAC in Dev and deploy those same bytes to QA and a lab Production database, each with its own approval |

Complete **one** editor guide, then the promotion guide.

1. Open the SSMS guide or the VS Code guide and finish **Before you start**. Before Exercise 3, complete [Git and GitHub for this lab](00-git-and-github.md). No earlier Git experience is required.
2. Complete **Exercise 2** (the new Fabrikam database), then **Exercises 3 and 4** through the first feature pull request. Publish that merge with **Exercise 5**. Keep this copy of the project. The function returns `Open v2` for status 1, and the procedure includes `status_code`. The promotion lab deploys this version.
3. Finish the rest of the editor guide on that same repository: the deliberate merge conflict in Exercise 4, the `Reviewed` publish in Exercise 5, and the rollback in Exercise 6. Those later commits change the status text. Leave them in the editor repository.
4. Open the [promotion guide](03-github-dev-qa-prod.md) and push the saved `Open v2` Fabrikam project into `fabrikam-sql-dev`. If that tree is already at `Reviewed` or back at `Open`, restore the feature commit of the two SQL files before you create the Dev repository. Complete all four promotion exercises.

Exercise 1 (import AdventureWorks) is a second pass on an existing database. Do it after the path above, or instead of Exercise 2 only when you are skipping the promotion lab. Repeat the other editor after you finish the path you started.

## Install the tools

Install these before the first exercise. Download only from the links in this table. After each installer finishes, close PowerShell and open a new window, then run the check.

| Tool | Download | Check |
|---|---|---|
| Git for Windows | [git-scm.com/download/win](https://git-scm.com/download/win) | `git --version` prints a version |
| .NET 10 SDK | [.NET 10 download](https://dotnet.microsoft.com/download/dotnet/10.0). On that page choose **SDK**, **Windows**, **x64** | `dotnet --list-sdks` includes a `10.0` line |
| GitHub account | [github.com/signup](https://github.com/signup) | You can sign in at [github.com](https://github.com) |
| SSMS 22 | [SSMS 22 installer](https://aka.ms/ssmsfullsetup) (`vs_SSMS.exe`) | **Help → About** shows **22.7** or later |
| Visual Studio Code | [code.visualstudio.com/download](https://code.visualstudio.com/download). Choose the Windows x64 User or System installer | Visual Studio Code opens |
| SQL Server extension | [SQL Server (mssql)](https://marketplace.visualstudio.com/items?itemName=ms-mssql.mssql) | The MSSQL view is available in VS Code |
| SqlPackage | [SqlPackage Windows installer](https://aka.ms/dacfx-msi) | `sqlpackage /Version` prints a version |
| GitHub CLI | [cli.github.com](https://cli.github.com/) | `gh --version` prints a version |

The SSMS path needs Git, the .NET 10 SDK, a GitHub account, and SSMS. The VS Code path needs those same three plus Visual Studio Code and the SQL Server extension. Exercise 1 in the VS Code guide restores the backup with SSMS, so that exercise also needs SSMS. The promotion lab adds SqlPackage, GitHub CLI, and the PowerShell `SqlServer` module on each runner. The module is installed with the command in the [promotion guide](03-github-dev-qa-prod.md), from the [SqlServer package](https://www.powershellgallery.com/packages/SqlServer).

### SSMS and the Database DevOps workload

The file from `https://aka.ms/ssmsfullsetup` is a small bootstrapper named `vs_SSMS.exe`. It is not a complete offline installer. You need administrator permission.

1. Run `vs_SSMS.exe`. Approve the User Account Control prompt, then choose **Continue**.
2. When Visual Studio Installer opens, select **SQL Server Management Studio 22**. On the **Workloads** tab, select **Database DevOps**. A default install does not include SQL projects or Schema Compare.
3. Select **Install**. When it finishes, close the installer and open SSMS.
4. Open **Help → About**. Continue only when the version is **22.7** or later.
5. If SSMS 22 is already installed, open **Visual Studio Installer**, select **Modify** on the SSMS 22 card, select **Database DevOps**, and select **Modify** again.

The same clicks are in the [SSMS guide](01-ssms-sql-version-control.md).

### SqlPackage on a promotion runner

On each runner, install SqlPackage with the machine-wide installer so the runner service account can run it:

1. Download [https://aka.ms/dacfx-msi](https://aka.ms/dacfx-msi) and run `DacFramework.msi`.
2. Open a new PowerShell window and run `sqlpackage /Version`.
3. If PowerShell does not recognize `sqlpackage`, add `C:\Program Files\Microsoft SQL Server\170\DAC\bin` to the system `Path`, open a new PowerShell window, and run the check again.

Install GitHub CLI from [https://cli.github.com/](https://cli.github.com/) on that same machine, then run `gh --version`.

## Before you start

Each guide lists the exact checks. Have these ready before the first exercise:

- Windows, Git for Windows, and a GitHub account you can sign in with from Git Credential Manager.
- A SQL Server lab instance. Record the server name, instance if there is one, and engine version with the query in **Before you start**. Choose that version as the project target platform. SQL Server 2019 is version 15.x.
- Permission to read schema metadata and deploy, or an administrator who can restore and create the lab databases for you.
- The installs in **Install the tools** above. `git --version` prints a version and `dotnet --list-sdks` includes a `10.0` line.
- A second GitHub user with write access who can approve your pull requests.
- **Promotion lab:** three private repositories and a Windows self-hosted runner for each environment. Copy the workflow files from the `templates` folder into those repositories. Do not add them to this documentation repository. On a private repository, branch protection requires GitHub Pro for a personal account or GitHub Team for an organization. Environment secrets require Pro, Team, or Enterprise. The waiting deployment approval requires GitHub Enterprise.

Use a new local folder for each lab repository. Before `git init`, `git rev-parse --show-toplevel` in that folder should fail. If it prints a repository root, pick a folder outside that repository.

If Git reports a missing author, set your name and email for that repository:

```powershell
git config --local user.name "Your Name"
git config --local user.email "YOUR_EMAIL"
```

## Names you will create

### Editor labs

| Start | SSMS database | VS Code database | GitHub repository |
|---|---|---|---|
| Import AdventureWorks LT 2019 | `AdventureWorksLT2019_SSMS_Lab` | `AdventureWorksLT2019_VSCode_Lab` | `awlt-ssms-lab` or `awlt-vscode-lab` |
| New Fabrikam database | `FabrikamSupport_SSMS_Lab` | `FabrikamSupport_VSCode_Lab` | `fabrikam-sql-ssms-lab` or `fabrikam-sql-vscode-lab` |

Exercise 1 restores `AdventureWorksLT2019.bak` from the root of this repository. Confirm the destination database name before you restore or create it. If another copy of the database already exists, use distinct data and log file paths. Keep the backup in this lab folder. The SQL project repository you create ignores `*.bak`.

### Promotion lab

| Repository | GitHub environment | Database | Runner label |
|---|---|---|---|
| `fabrikam-sql-dev` | `development` | `FabrikamSupport_Dev` | `sql-dev` |
| `fabrikam-sql-qa` | `qa` | `FabrikamSupport_QA` | `sql-qa` |
| `fabrikam-sql-prod` | `production` | `FabrikamSupport_ProdLab` | `sql-prod` |

Dev holds the SQL project, the build, and the deployment workflow. QA and Production hold a release manifest and a promotion workflow. They download the Dev artifact and check its SHA-256 before publishing. Production also checks that the successful QA run tested that same manifest.

## What each exercise proves

**Editor guide**

| Exercise | You finish when |
|---|---|
| 1. Import an existing database | The project contains `dbo.ufnGetSalesOrderStatusText` and `dbo.uspLabSalesOrderStatus`, the build succeeds, and the live database still returns `Approved` for status 2 |
| 2. Define a new database | After the baseline publish, both routines return `Open` for status 1 |
| 3. Create the GitHub repository | `main` contains the project and both object files, and the branch asks for a pull request plus one approval |
| 4. Review, merge, and resolve a conflict | The feature pull request is merged, then a second pair of branches conflicts on the same line and the resolved function contains `Reviewed` |
| 5. Publish and verify | The lab database matches the merged source. After the feature pull request, AdventureWorks returns `Approved v2` and status code 2. Fabrikam returns `Open v2` and status code 1. After the conflict exercise, both return `Reviewed` |
| 6. Restore a prior version | A reviewed rollback pull request restores the earlier routine text, and SQL Server returns that behavior |

**Promotion guide**

| Exercise | You finish when |
|---|---|
| 1. Repositories and targets | Three databases, isolated runners, protected `main` branches, and different QA and Production approvers are in place |
| 2. Script and workflows | Dev builds one `schema.dacpac`. QA and Production deploy that file only when the hash matches the manifest |
| 3. Promote a release | Dev deploys first. QA deploys after the QA approver accepts the waiting deployment. Production deploys after its own approver and a matching QA run. Each target returns `Open v2` and status code 1 |
| 4. Failure and rollback | A rejected deployment never starts SqlPackage. A wrong hash or the wrong QA run fails before publish. A reviewed rollback then shows the prior text on all three targets |

## What to submit

From the editor lab:

- Baseline and feature commit IDs, the approved pull request URL, and the resolved conflict pull request URL.
- The DACPAC path and the server and database you published to.
- Query results for both routines before and after the change.
- If Publish left an old definition in place, the Schema Compare source and target and the result after Apply.

From the promotion lab:

- Dev, QA, and Production pull request and workflow run links.
- Both deployment approvals.
- The Dev commit and the DACPAC SHA-256.
- Live query output from `FabrikamSupport_Dev`, `FabrikamSupport_QA`, and `FabrikamSupport_ProdLab`.

## Working rules

- Commit schema source, the SQL project, and approved workflow files. Leave build output, DACPACs, backups, and user files untracked. The `.gitignore` in Exercise 3 lists `.vs/`, `bin/`, `obj/`, `*.dacpac`, `*.bacpac`, `*.bak`, and `*.user`.
- Read every file before the first commit. Imported projects can contain permission scripts. Do not commit connection strings, passwords, or tokens. Store target connection strings and promotion tokens as GitHub environment secrets.
- Keep **Block on possible data loss** enabled and **Drop objects not in source** disabled for these labs.
- Publish from the project or from the built DACPAC you just reviewed. If the database still has the old definition, use Schema Compare with the DACPAC as the source and the lab database as the target, and apply only the routines you intended to change.
- A Git rollback restores routine definitions from an earlier commit. Recover table data with your lab backup process.
- One release moves through QA and Production at a time. Approvers confirm the waiting deployment is the release meant for that environment.

## Guides

- [Git and GitHub for this lab](00-git-and-github.md)
- [SQL database version control with SSMS 22 and GitHub](01-ssms-sql-version-control.md)
- [SQL database version control with VS Code and GitHub](02-vscode-sql-version-control.md)
- [Promote SQL Server changes from Dev to QA to Production](03-github-dev-qa-prod.md)

Workflow files to copy into the three promotion repositories:

- `templates/dev/build-dev.yml`
- `templates/qa/promote.yml`
- `templates/prod/promote.yml`
- `templates/automation/Publish-LabDatabase.ps1`
