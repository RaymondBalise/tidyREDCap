## Test environments
* local macOS 27.2.1 (arm64), R 4.6.1

## R CMD check results

0 errors | 0 warnings | 0 notes

## Release summary

This is a minor release (v2.2.0) that:

* Fixes `import_instruments()` assigning wrong table names when a user lacks API export access to one or more forms/instruments.
* Adds `check_permissions()` to summarize per-form variable access under the current API token.
