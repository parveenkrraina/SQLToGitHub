# Git and GitHub for this lab

*Read this once before Exercise 3 in either editor guide. Use it again whenever a later step names a screen or a command you have not seen.*

You do not need earlier Git or GitHub experience. Follow the sections in order the first time. After that, use the section that matches the screen in front of you.

## 1. Words used in the lab

| Word | What it means here |
|---|---|
| Folder | The directory on your PC that holds the SQL project. |
| Repository | One copy of that project tracked by Git. You have a local repository on your PC and a GitHub repository on the website. |
| Commit | A saved snapshot of the files, with a message and an id. The id is a long hexadecimal string. A short form such as `a1b2c3d` is enough in commands. |
| Branch | A name for one line of commits. `main` is the line that has been accepted. A feature branch is where you make the next change. |
| Push | Upload your commits from the PC to GitHub. |
| Pull | Download commits from GitHub and add them to the branch on your PC. |
| Pull request | A GitHub page that asks someone to accept a branch into `main`. It is not the same action as `git pull`. |
| Reviewer | The other person who reads the change and clicks **Approve**. You cannot approve your own pull request when the lab requires one approval. |
| Merge | GitHub copies the accepted branch into `main`. |
| Remote | The GitHub address of this repository. This lab names it `origin`. |

`git` is the program in PowerShell. GitHub is the website that stores the repository and the pull request.

## 2. Install Git and open PowerShell

1. Press the Windows key, type `PowerShell`, and press Enter.
2. Type `git --version` and press Enter.
3. A version number means Git is installed. Leave this window open.
4. If PowerShell says `git` is not recognized, download [Git for Windows](https://git-scm.com/download/win) and run the installer. On the installer's defaults, keep **Git Credential Manager**. Close PowerShell, open it again, and repeat `git --version`.
5. Type `dotnet --list-sdks` and press Enter. A `10.0` line must appear. If it does not, open the [.NET 10 download page](https://dotnet.microsoft.com/download/dotnet/10.0), download the **Windows x64 SDK** installer, and run it. Close PowerShell, open it again, and repeat `dotnet --list-sdks`.

Open PowerShell in a project folder in either of these ways:

- In File Explorer, open the project folder. Click the address bar, type `powershell`, and press Enter. The window title or the prompt shows that folder.
- Or, in any PowerShell window:

```powershell
cd C:\SqlLabs\your-project-folder
```

If the path contains spaces, wrap it in quotes. Run `pwd` when you are not sure which folder you are in.

## 3. Create your GitHub account and invite the reviewer

1. Open [https://github.com/signup](https://github.com/signup) and create an account, or sign in if you already have one.
2. Ask the reviewer for their GitHub username. They need their own account.
3. After Exercise 3 creates the repository, add the reviewer:
   1. Open the repository on GitHub.
   2. Click **Settings**. If you do not see it, click the **...** menu under the repository name, then **Settings**.
   3. For a repository you own, click **Collaborators** in the left sidebar, then **Add people**. For an organization repository, click **Collaborators and teams**, then **Add people**.
   4. Enter the reviewer's username and choose the **Write** role.
   5. The reviewer opens [https://github.com/notifications](https://github.com/notifications), or the invitation email, and clicks **Accept invitation**.
4. Search for the reviewer on a pull request only after they have accepted. A pending invitation does not appear in the reviewer list.

## 4. Create an empty private repository

Use this when an exercise says to create a GitHub repository and leave README, license, and .gitignore unchecked.

1. Sign in at [https://github.com](https://github.com).
2. In the top-right corner, click **+**, then **New repository**.
3. **Owner** is you, or the lab organization if the instructor gave you one.
4. **Repository name** is the exact name in the exercise, such as `fabrikam-sql-ssms-lab`.
5. Choose **Private**.
6. Leave **Add a README**, **Add .gitignore**, and **Choose a license** unchecked.
7. Click **Create repository**.
8. On the new page, find **…or push an existing repository from the command line**. Copy the HTTPS address. It looks like `https://github.com/OWNER/REPOSITORY.git`.

Leave that browser tab open until the first push succeeds.

## 5. Save the first snapshot and upload it

Run these commands in PowerShell in the project folder, after you have created `.gitignore` as the exercise describes. Replace the URL with the one you copied. Replace the name and email with yours.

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

What each command does:

| Command | What you should see |
|---|---|
| `git init -b main` | Git creates the local repository and names the first branch `main`. A hidden `.git` folder now exists. |
| `git config --local ...` | Your name is stored only for this repository. |
| `git add --all` | Git prepares the current files for the snapshot. Nothing is uploaded yet. |
| `git diff --cached --name-only` | The list of files in the snapshot. You must see the `.sqlproj` and the SQL files. You must not see `.bak`, `bin`, `obj`, `.vs`, `.dacpac`, or any file that contains a password. |
| `git commit` | Git saves the snapshot on your PC and prints a short commit id. |
| `git remote add origin` | Git stores the GitHub address under the name `origin`. |
| `git remote -v` | The same HTTPS address twice, once for fetch and once for push. |
| `git push -u origin main` | Git uploads `main` and remembers that this branch tracks GitHub. |

The first push opens a browser window titled Git Credential Manager or **Sign in to GitHub**. Sign in as the account that owns the repository and approve the prompt. When the window does not appear, the terminal asks you to sign in. Use the browser sign-in. The password for the GitHub website is not accepted at the `git` password prompt.

The push succeeded when the last lines include `main -> main` and `branch 'main' set up to track 'origin/main'`.

Refresh the repository page on GitHub. You should see your files and the message **Baseline database schema**. Click that message, or click the clock icon that shows the commit count. The commit page shows the full commit id. Copy it into your lab notes. The pull request URL later is the address in the browser while that pull request is open.

## 6. Read the state of the folder

Run `git status` whenever you are unsure what Git will save.

- `On branch main` tells you the branch name.
- `nothing to commit, working tree clean` means every saved edit is already committed.
- `Changes not staged for commit` means you edited files and have not prepared them.
- `Untracked files` means Git sees new files that are not in a commit yet.

`git status --short` prints one line per file. Copy those paths into later `git add` commands, including the quotes when a path contains spaces:

```text
 M Functions\dbo.ufnTicketStatusText.sql
 M Stored Procedures\dbo.uspGetTicketStatusText.sql
```

`git diff` shows the unsaved edit. Lines added in the editor start with `+`. Lines removed start with `-`.

## 7. Protect `main`

Do this after the first push. Until you do it, GitHub still accepts a direct push to `main`. After you do it, GitHub accepts changes to `main` only through an approved pull request.

1. Open the repository and click **Settings**.
2. In the left sidebar, under **Code, planning, and automation**, click **Branches**.
3. Next to **Branch protection rules**, click **Add classic branch protection rule**.
4. **Branch name pattern:** `main`
5. Select **Require a pull request before merging**.
6. Select **Require approvals** and set the number to **1**.
7. Select **Dismiss stale pull request approvals when new commits are pushed**.
8. Leave **Allow specified actors to bypass required pull requests** unselected. If you see **Do not allow bypassing the above settings**, select it.
9. Leave force pushes and deletions unselected.
10. Click **Create**. On a private repository, your plan may refuse to enforce the rule. Tell the instructor and continue with a voluntary review. Write "voluntary review" on the evidence you submit.

The official steps are in [Managing a branch protection rule](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/managing-a-branch-protection-rule).

## 8. Change a file on a branch

Run this from the project folder. Use the branch name from the exercise.

```powershell
git status
git switch main
git pull --ff-only
git switch -c feature/status-text
```

`git switch main` moves you onto `main`. `git pull --ff-only` downloads new commits from GitHub and moves `main` forward. If that command stops with an error, do not try another pull command. Run `git status` and show the output to the instructor.

`git switch -c feature/status-text` creates the branch and moves you onto it. `git status` now says `On branch feature/status-text`.

Edit and save the SQL files in the editor. Then:

```powershell
git diff
git status --short
git add -- "PATH_FROM_STATUS" "OTHER_PATH_FROM_STATUS"
git diff --cached --name-only
git commit -m "Update status text and include status code"
git push -u origin feature/status-text
```

Replace the paths with the paths `git status --short` printed. The push publishes the branch. It does not change `main`.

## 9. Open, approve, and merge a pull request

1. Refresh the repository home page. If a banner says **Compare & pull request** for your branch, click it. Otherwise click **Pull requests**, then **New pull request**.
2. Set **base:** `main` and **compare:** the branch you pushed.
3. Read **Files changed**. You should see only the SQL files you meant to change.
4. Click **Create pull request**. The title can match the commit message.
5. In the right sidebar, click **Reviewers** and choose the person you invited.
6. The reviewer opens the pull request, clicks **Files changed**, then **Review changes**. They select **Approve**, then **Submit review**.
7. Back on the **Conversation** tab, click **Merge pull request**, then **Confirm merge**.

The merge is blocked when the button says a review is required, or when GitHub says the branch has conflicts. A conflict is the exercise later in the editor guide. For an ordinary feature change there should be no conflict.

Copy the browser address of the pull request into your notes.

## 10. Bring the merged result back to your PC

```powershell
git switch main
git pull --ff-only
git log --oneline -5
```

`git log --oneline -5` prints the latest five commits. The first column is the short commit id. The message is on the same line. The top row is the newest commit.

## 11. Read a merge conflict

A conflict means two branches edited the same line. Git stops and writes all three of these markers into the file:

```text
<<<<<<< HEAD
        WHEN 1 THEN N'Review A'
=======
        WHEN 1 THEN N'Reviewed'
>>>>>>> origin/main
```

The text between `<<<<<<<` and `=======` is the branch you are standing on. The text between `=======` and `>>>>>>>` is the other branch. Delete all three marker lines and leave one valid SQL line. For the conflict exercise, that line uses `Reviewed` and the same quotes as the other lines in the file.

`git diff --cached --check` must print nothing before you commit. Output that mentions conflict markers means a marker is still in the file.

If you want to abandon the resolution before you commit it:

```powershell
git merge --abort
```

## 12. Messages you can fix yourself

| Message | What to do |
|---|---|
| `fatal: not a git repository` | You are in the wrong folder, or you have not run `git init` or `git clone` there yet. Run `pwd`. |
| `Author identity unknown` | Run the two `git config --local` commands in section 5, then run the commit again. |
| `failed to push` and `non-fast-forward` | Someone updated GitHub after you last pulled. Run `git pull --ff-only`, then push again. |
| `Permission denied` or `403` | You are signed in as a different GitHub user. Sign out of Git Credential Manager from Windows Credential Manager, under **Windows Credentials**, remove the `git:https://github.com` entry, and push again so the browser sign-in returns. |
| `src refspec main does not match any` | The commit did not succeed, so there is nothing to push. Run `git status` and commit first. |
| Reviewer search is empty | The collaborator invitation is still pending. |
| Merge button asks for a review | The reviewer has not clicked **Approve** and **Submit review**. |
