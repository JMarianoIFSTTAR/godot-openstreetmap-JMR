# Draft: Git history cleanup for large binary blobs

Status: **draft — analysis and proposed plan only; no history rewrite approved or performed**.

## Purpose

Document the scope, risks, and prerequisites of
[issue #58](https://github.com/JMarianoIFSTTAR/godot-openstreetmap-JMR/issues/58),
which proposes using `git filter-repo` or BFG to purge large binary files from
the repository history.

This is repository maintenance, not a runtime fix for the OpenStreetMap plugin.
The desired outcome is a smaller repository and faster clones without losing
assets that the addon, demos, or test tooling still require.

Baseline for the inventory below: `master` at `9b38286` (merge of PR #71).

## Why deleting files in a new commit is not enough

A deletion commit removes a path from the current tree, but the blob remains in
every earlier commit that contained it. Clones still download that history.
Reducing clone size therefore requires rewriting the affected commits or moving
the assets to external storage such as Git LFS.

A history rewrite changes commit IDs from the first affected commit onward. It
is not equivalent to an ordinary documentation or code change.

## Current inventory

The following is a current-worktree snapshot, not a complete historical blob
analysis. A mirror analysis must identify historical copies and determine
whether each path is still required.

| Measurement | Current value |
|---|---:|
| GitHub-reported repository storage | 64,527 KB (about 63 MiB) |
| Local worktree, excluding `.git/` and `.godot/` | About 77 MB |
| Local Git pack | About 57.9 MiB |
| Remote branches | 10 |
| Tags | 0 |
| Open pull requests | 2 |

### Largest current files and decision required

| Path or group | Approximate size | Decision required |
|---|---:|---|
| `openstreetmap_demos/car/objects/foliage/blender_source/Low poly foliege.blend` | 20 MB | Keep as an editable source, move to LFS/external storage, or purge if genuinely unnecessary. |
| `addons/gdunit4_coverage/bin/` native runner libraries | 12 MB total | Keep for local coverage, or change the tooling distribution before removal. |
| `openstreetmap_demos/car/objects/foliage/Bark_normal.png` | 5.4 MB | Runtime demo asset; preserve, compress, or migrate rather than delete blindly. |
| `openstreetmap_demos/third_person/human.tscn` | 3.4 MB | Runtime scene; preserve or migrate. |
| `openstreetmap_demos/car/objects/foliage/tree_oak.tres` | 2.9 MB | Runtime asset; preserve or migrate. |
| `openstreetmap_demos/car/materials/interior.png` | 2.8 MB | Runtime asset; preserve or migrate. |

Current size alone does not prove that a file is unused. Resource references,
recursive dependencies, editor workflows, and CI requirements must be checked.

### Branches and pull requests affected

The remote currently has ten branches and no tags. Any rewrite scope must name
the branches to update; leaving some branches untouched preserves the old blobs
on those refs.

Two open PRs need an explicit coordination plan:

- [PR #69](https://github.com/JMarianoIFSTTAR/godot-openstreetmap-JMR/pull/69),
  from `vibe/lamp-height-297f6f` in this repository;
- [PR #32](https://github.com/JMarianoIFSTTAR/godot-openstreetmap-JMR/pull/32),
  from a fork. Its head cannot be rewritten by this session without the fork
  owner's cooperation.

Merging, closing, rebasing, or recreating a PR is a separate decision. A history
rewrite must not silently discard another contributor's work.

## Options

| Option | Preserves current assets | Reduces existing history | Main cost |
|---|---|---|---|
| Purge unused paths from all history | No, for every purged path | Yes | Commit IDs change; removed files disappear from current and historical trees. |
| Migrate retained assets to Git LFS | Yes | Yes, by replacing historical blobs with pointers | History rewrite plus LFS storage, bandwidth, and client setup. |
| Delete files only in a new commit | Depends on the paths | No | Old blobs remain downloadable in history. |
| Keep the current history | Yes | No | Repository and clone sizes remain unchanged. |

Purging and LFS migration can be combined: unnecessary files may be purged while
required large assets move to LFS. That combined approach has the largest
coordination and validation cost.

## Risks and constraints

- Every affected commit ID changes, including IDs referenced by old links,
  notes, CI records, or external documentation.
- `master` and every included branch require a force-push. Branch protection may
  refuse it; protection must not be bypassed.
- Open PRs can become stale or conflicting. Fork-owned heads require their
  owners' cooperation.
- Existing clones and forks retain the old objects until their owners reset or
  reclone them.
- A fresh clone and the GitHub storage report must be checked afterward. GitHub
  may retain unreferenced objects for some time, so the advertised size might
  not decrease immediately.
- Removing a current runtime asset can break scene imports, demos, or coverage
  tooling even when the Git operation itself succeeds.
- No tags exist in the current inventory, but tags must be rechecked immediately
  before any approved rewrite.

## Required decisions before implementation

1. **Scope:** exact paths or size threshold, and whether the goal is purge,
   LFS migration, or a combination.
2. **Current tree:** which files must remain available in the latest `master`.
3. **Refs:** exact branches and any tags to rewrite, with old blobs intentionally
   retained on any excluded ref documented.
4. **Pull requests:** merge, rebase, recreate, or postpone PRs #69 and #32, with
   the fork owner involved for #32.
5. **Backup:** location and retention of a complete mirror backup and a record
   of all original ref tips.
6. **Maintenance window:** contributor notification, CI pause, and recovery
   owner.
7. **Acceptance:** expected size reduction, required demo/import checks, test
   command, and fresh-clone verification.
8. **Remote approval:** separate explicit approval immediately before any
   force-push to `master` or another existing branch.

## Proposed gated plan

### Phase 1 — Inventory and coordination

- Produce a complete historical blob report from a mirror, including paths,
  sizes, and the refs that retain each blob.
- Trace current resource references and CI/tooling requirements.
- Agree on the treatment of PRs #69 and #32 and notify contributors.
- Record the original tip of every branch and tag.

### Phase 2 — Backup and disposable dry run

- Create and verify a complete mirror backup outside the working repository.
- Perform the proposed rewrite only in a disposable mirror.
- Prefer `git filter-repo` when path-specific control is required; BFG may be
  sufficient for a simple, well-understood size-based cleanup.
- Compare the resulting current tree with the approved keep/purge/migrate list.
- Measure the resulting pack and fresh-clone sizes; do not promise a reduction
  before measuring it.

### Phase 3 — Validation

- Confirm that every required current asset is present and every approved purge
  is absent.
- Import the project with Godot 4.7.2 and check for missing resources.
- Run the complete headless suite documented in
  [the test guide](../../testing/README.md); the current baseline is 181 tests
  across 29 suites.
- Run graphical smoke checks for affected demos and the coverage workflow when
  their assets or binaries changed.
- Review the rewritten history for unintended file loss or contributor changes.

### Phase 4 — Separately approved remote update

- Recheck open PRs, branches, tags, and protection rules immediately before the
  remote operation.
- Obtain explicit approval naming the exact refs and force-push operations.
- Use lease-based force-pushes where applicable; never bypass branch protection
  or hooks.
- Rebase or reconstruct affected PRs with their owners and preserve their intent.
- Notify clone and fork owners, then verify a fresh clone, CI, demos, and the
  GitHub storage report.

## Definition of done

- The approved keep/purge/migrate inventory is explicit and reproducible.
- A verified backup and original ref inventory exist.
- No contributor work or required current asset is lost.
- All affected PRs and refs are handled deliberately.
- Godot import, the complete test suite, and relevant demo/CI smoke checks pass.
- A fresh clone is smaller by a measured amount, or the result is reported
  honestly if GitHub retention prevents an immediate size reduction.

## Recommendation

Do not start the remote rewrite from the current issue text alone. First approve
an exact inventory and a coordination plan for PRs #69 and #32. A disposable
mirror analysis is the appropriate next step; it can quantify the benefit
without changing the remote repository.

## Related documentation

- [Roadmap](../../ROADMAP.md), item R10.
- [Issue #51](https://github.com/JMarianoIFSTTAR/godot-openstreetmap-JMR/issues/51),
  Git LFS migration or asset purge.
- [Architecture](../architecture.md)
- [Test guide](../../testing/README.md)
