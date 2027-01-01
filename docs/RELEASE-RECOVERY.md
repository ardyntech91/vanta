# Release backup, recovery and rollback

The Vanta 1.0 release (tag `v1.0`) is the latest release. Its six assets are:

- `vanta-iso.part1`, `vanta-iso.part2`, `vanta-iso.part3`
- `vanta-iso.parts.sha256`
- `live-image-amd64.hybrid.iso.sha256`
- `Join-Vanta-ISO.bat`

## Where the files live

1. **Release page:** https://github.com/ardyntech91/vanta/releases/tag/v1.0
2. **Workflow artifacts:** each full run uploads `vanta-iso-part1`, `vanta-iso-part2`, `vanta-iso-part3`, `vanta-iso-parts-sha256` and `vanta-iso-sha256`. GitHub keeps them for 14 days.
3. **Source:** any commit can be rebuilt with `build-iso.sh` on a Debian 13 or Ubuntu 24.04 computer. The ISO is not byte-for-byte guaranteed to match an older build, so record the run id and SHA-256 of every good release in the release notes.

## Check that the release is complete

```sh
sh tools/release-recovery.sh --check
```

This reads the release through the GitHub API, confirms all six assets exist with non-zero size, and reads the first byte of each download link. It also checks the live site when `VANTA_SITE_URL` is set. It does not change anything.

## Restore lost or bad assets from a good run

Use this within 14 days of the good run, while its artifacts still exist.

```sh
sh tools/release-recovery.sh --restore-run <good-run-id> --dry-run
sh tools/release-recovery.sh --restore-run <good-run-id>
```

The script downloads all five build artifacts, copies the three parts and two checksum files into a temp folder, joins the parts, checks both SHA-256 files, and only then uploads the six files with `gh release upload --clobber`. A checksum mismatch stops the upload.

After 14 days, rebuild from the good commit on a Debian 13 machine with `sh build-iso.sh`, split the ISO into three parts, write the checksum files, test the result, then upload. Do not overwrite the release with an untested build.

## Rollback plan for a bad release

1. **Stop the roll:** do not run another `publish_release` build. The old release assets stay untouched until a release job uploads them.
2. **Pick the last good run:** use the run id recorded in the release notes or README. Confirm its build, both boot tests, both install tests and the Wine relaunch test passed.
3. **Verify the candidate:** run `tools/release-recovery.sh --restore-run <good-run-id> --dry-run`. All checksums must pass.
4. **Restore:** run `tools/release-recovery.sh --restore-run <good-run-id>`.
5. **Verify the release:** run `sh tools/release-recovery.sh --check`. Download one checksum and confirm the release page shows the six files.
6. **Record the rollback:** add a short note to the issue or release notes with the bad run id, the good run id, the date and the new ISO SHA-256.

If the problem is in the repository code and not the ISO, revert the bad commit with a new commit, let CI pass, then cut a fresh release.

## Drill (tested once)

`sh tools/release-recovery.sh --drill` tests the restore and rollback steps on local fake files without touching GitHub:

1. It makes a good three-part release, checksum files and a backup copy.
2. It simulates a bad release: part 2 is corrupt and part 3 is missing.
3. It checks that the verification step rejects the bad release before any upload.
4. It restores from the backup and checks that all parts and the joined ISO match their SHA-256 files.

Drill result on 26 December 2026: passed (`DONE|release-drill pass=2 fail=0`). The live check (`--check`) also passed against the `v1.0` release on 1 January 2027: all six assets exist, `v1.0` is the latest release and all six download links answer.

## Rollback policy

The `v1.0` tag is rolling: a new tested build replaces its six assets with `gh release upload --clobber`. The old `v1.0-test` pre-release is never changed. To roll back a bad build, restore the assets from the last good run with `tools/release-recovery.sh --restore-run <good-run-id>`.

## What needs Tarik

- A second backup location outside GitHub (for example a local drive or object store) for the current ISO parts and checksums. GitHub is the only copy today.
