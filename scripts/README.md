# Utility Scripts

Standalone utility scripts for development and repository maintenance.

## Available Scripts

| Script | Description |
| --- | --- |
| [`check-endpoint.sh`](check-endpoint.sh) | Diagnose HTTP endpoints, network connectivity and TLS certificates |
| [`chmod-x-scripts.sh`](chmod-x-scripts.sh) | Make shell scripts executable |
| [`doctor.sh`](doctor.sh) | Validate the host development environment |
| [`git-clone-all-repos.sh`](git-clone-all-repos.sh) | Clone repositories from a private manifest |
| [`git-status-all-repos.sh`](git-status-all-repos.sh) | Check the status of local Git repositories recursively |
| [`git-update-all-repos.sh`](git-update-all-repos.sh) | Update multiple local Git repositories |
| [`lint-scripts.sh`](lint-scripts.sh) | Validate Bash syntax and run ShellCheck |
| [`rebuild-github-pages.sh`](rebuild-github-pages.sh) | Trigger GitHub Pages builds |
| [`scan-secrets.sh`](scan-secrets.sh) | Scan files and Git history for secrets |
| [`zip-service.sh`](zip-service.sh) | Export service repositories as a ZIP snapshot |

All commands below are intended to be executed from the repository root.

## Environment Diagnostics

Check the development environment, CLI tools, Java, Git configuration
and managed dotfiles:

```bash
./scripts/doctor.sh
```

The host profile is detected automatically but can also be specified
explicitly:

```bash
./scripts/doctor.sh wolf
```

The script performs diagnostic checks without modifying the system.

## Git Repository Status

Check local Git repositories recursively:

```bash
./scripts/git-status-all-repos.sh ~/dev
```

Show only repositories requiring attention:

```bash
./scripts/git-status-all-repos.sh --issues-only ~/dev
```

Refresh remote-tracking branches before checking:

```bash
./scripts/git-status-all-repos.sh --fetch ~/dev
```

The script reports local changes, ahead/behind counts, missing upstreams,
detached HEADs and stashes without switching or updating branches.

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

Create a ZIP snapshot of all Git repositories belonging to a service:

```bash
./scripts/zip-service.sh merchant ~/dev/services
```

The script exports the latest fetched commit from each repository's
remote default branch without modifying its local working tree.

The archive is stored in `.chatgpt-exports/` and includes a snapshot
manifest containing branch names, commit hashes and commit dates.

The script excludes common build artifacts, temporary files and
potentially sensitive file types.

The services directory is optional and defaults to the script's location.

> [!WARNING]
> The filtering is not a substitute for secret scanning or manual review.
> Always verify exported contents before sharing them, particularly
> when working with proprietary source code.

Gitleaks is required to scan the exported snapshot for potential
secrets before creating the ZIP archive.

The export is aborted if secrets are detected or scanning fails.

## GitHub Pages

The GitHub Pages rebuild script requires a `GITHUB_TOKEN` in
the repository's `.env` file.

Adjust the configured repository names before using it
in another environment.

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

## Endpoint Diagnostics

Check network connectivity, HTTP response times and TLS certificates:

```bash
./scripts/check-endpoint.sh https://github.com
```

Specify an expected HTTP status if necessary:

```bash
./scripts/check-endpoint.sh https://api.example.com/resource 401
```

TLS diagnostics are automatically performed for HTTPS endpoints.

## Repository Cloning

Clone repositories from a tab-separated manifest:

```bash
./scripts/git-clone-all-repos.sh ~/dev ~/.git-repositories.tsv
```

Preview the operation:

```bash
./scripts/git-clone-all-repos.sh --dry-run ~/dev ~/.git-repositories.tsv
```

Existing repositories are preserved. Keep private repository manifests
outside this repository.

---

[Back to overview](../README.md)
