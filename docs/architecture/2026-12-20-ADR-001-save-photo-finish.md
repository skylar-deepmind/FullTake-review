---
id: ADR-001
title: Save new photo finishes separately from cutout masks
type: architecture-decision
status: Accepted
created: 2026-12-20
updated: 2026-12-20
owner: FullTake maintainer
related: [T-022, D-001]
task: T-022
source_id: D-001
---

# Save new photo finishes separately from cutout masks

## Source and confirmation

The [approved styles](../decisions/2026-12-20-D-001-meal-photo-styles.md) apply to new meals. This storage choice implements the decision locally and requires no additional model or service.

## Current decision and applicable conditions

Classify once before confirmation. For paper or porcelain, save the corresponding string in the optional meal JSON field `photoFinish` with the compact full photo. Render on demand in [JournalPhotoFinish](../../FullTake/JournalPhotoFinish.swift). For original and legacy plating, continue to use vessel, preference and optional mask. Older readers ignore the extra field and can show the full photo. Old writers may drop the field if they resave a record.

## Why

Existing unmasked records intentionally show the original. Missing and unknown finish values preserve prior behavior. No migration, second photo, network call or repeated inference is needed. Rolling back the reader keeps the full image available.

## Reject

Adding a vessel case could break older enum decoders and would require an artificial mask. Inferring paper from a missing mask would alter saved originals and corrupt-mask recovery.

## Revisit When

If the user can change the crop or if automatic framing moves away from a fixed center, persist framing parameters before changing how old records render. Verify compatibility with the [persistence and share tests](../acceptance.md#记录补记与本机数据).
