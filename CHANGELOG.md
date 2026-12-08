# Changelog

## 0.3.1 — Apple validation and layout preview refinement

- Validate newly selected photos with the Apple image model. The Debug reanalysis tools still let testers explicitly compare Vision.
- Ask the Cloudflare editor for visible placement changes using existing furnishings, with loose laundry removal as a secondary edit.

## 0.3.0 — Cloudflare image preview

- Added a standalone Cloudflare Workers prototype for reference-photo editing and a sample Swift upload client.
- Added a Debug-only Cloudflare preview on the usable-room screen. The user explicitly sends a resized copy and can view the edited image below the original.
- Added simulator coverage for the edited preview in light and dark appearance and for retry after a request fails.

## 0.2.0 — Ivory photo validation design

- Added the approved ivory and espresso photo-validation screens with a reusable adaptive design system.
- Moved feasibility controls into Debug testing tools and added light and dark simulator coverage.

## 0.1.0 — Feasibility build

- Added the SwiftUI Photos picker, local photo validation, and configurable Vision and Apple image model comparison.
- Added a Debug batch benchmark with CSV export and a summary script.
- Organised app source into app entry, photo validation and benchmark folders in the same app target.
- Added simulator integration checks for real Vision image processing and batch CSV output.
- Added simulator unit and UI checks with screenshots from GitHub Actions.

## Discovery

- Proposed a local-first iPhone living-room refresh MVP, feasibility benchmark and staged QA plan.
- Added market research and reusable Codex agent role definitions.

## Project workflow

- Added the Designer role, owner approval for UI mockups, and screenshot evidence before PR review.
- Recorded the ivory and espresso design revision and Room Makeover conventions informed by LuminaClean.
- Documented the proposed MVP backlog, photo coverage experiment and on-device advice gates.
- Added Debug-only model diagnostics for side-by-side device benchmarking.
