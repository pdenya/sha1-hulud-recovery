# GitHub Repository Recovery Scripts

Scripts to recover GitHub repositories affected by the Sha1-Hulud supply chain attack (via `browserbasehq/stagehand@3.0.4`).

## Background

The attack force-pushed an empty commit to affected repositories, wiping all files. GitHub retains the original git history, so repos can be recovered using the activity log to find the last good commit before the force push.

## Prerequisites

- `gh` CLI installed and authenticated (`gh auth login`)
- Bash shell

## Scripts

### check-blank-repos.sh

Scans all your non-archived GitHub repositories and identifies which ones are blank (have an empty git tree).

```bash
./check-blank-repos.sh
```

**Output:**
- Lists each repo with status (OK or BLANK)
- Summary of total/blank repos
- Creates `repos-to-recover.txt` with the list of blank repos

### recover-repo.sh

Recovers a single repository by finding the last good commit from the activity log and force-pushing it back to the default branch.

```bash
./recover-repo.sh owner/repo
```

**Example:**
```bash
./recover-repo.sh pdenya/myrepo
```

## Usage

1. Run the check script to identify affected repos:
   ```bash
   ./check-blank-repos.sh
   ```

2. Review `repos-to-recover.txt` to confirm the list

3. Recover all affected repos:
   ```bash
   cat repos-to-recover.txt | xargs -L 1 ./recover-repo.sh
   ```

   Or recover one at a time:
   ```bash
   ./recover-repo.sh owner/repo-name
   ```

## How Recovery Works

1. Queries the GitHub activity API to find the `force_push` event
2. Extracts the `before` SHA (the last good commit)
3. Verifies the commit exists and has content
4. Clones the repo, fetches the old commit, and force-pushes it to the default branch

## Limitations

- Only works if GitHub still has the original commits in the activity log
- Requires push access to the affected repositories
