# Utility Scripts

Standalone utility scripts for development and repository maintenance.

## Available Scripts

| Script | Description |
| --- | --- |
| [`chmod-x-scripts.sh`](chmod-x-scripts.sh) | Make shell scripts executable |
| [`git-update-all-repos.sh`](git-update-all-repos.sh) | Update multiple local Git repositories |
| [`lint-scripts.sh`](lint-scripts.sh) | Validate Bash syntax and run ShellCheck |
| [`rebuild-github-pages.sh`](rebuild-github-pages.sh) | Trigger GitHub Pages builds |
| [`zip-service.sh`](zip-service.sh) | Export a Git service repository as a ZIP archive |

All commands below are intended to be executed from the repository root.

## Git Repository Updates

Preview repository updates:

```bash
./scripts/git-update-all-repos.sh --dry-run ~/dev
```

Update repositories:

```bash
./scripts/git-update-all-repos.sh ~/dev
```

## Service Export

The service export script creates a ZIP archive from a repository's remote default branch.

It excludes common build artifacts, temporary files and potentially sensitive file types.

> [!WARNING]
> The filtering is not a substitute for secret scanning or manual review. Always verify exported contents before sharing them, particularly when working with proprietary source code.

## GitHub Pages

The GitHub Pages rebuild script requires a GitHub token and currently contains personal repository names and an absolute configuration path.

Adjust these settings before using it in another environment.

## Script Validation

Install ShellCheck:

```bash
./bootstrap/install/install-shellcheck.sh
```

Validate all shell scripts:

```bash
./scripts/lint-scripts.sh
```

The validation script checks Bash syntax and runs [ShellCheck](https://www.shellcheck.net/) recursively.

Automated CI validation is not currently configured.

## Executable Permissions

Restore executable permissions where necessary:

```bash
./scripts/chmod-x-scripts.sh
```

This script requires Ripgrep.

---

[Back to overview](../README.md)
