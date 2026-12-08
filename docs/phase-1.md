# Phase 1 work and approvals

See the [MVP backlog](mvp.md) for proposed features and their acceptance criteria.

| Stage | Owner | Deliverable and exit evidence |
|---|---|---|
| 0. Discovery | Lead, research, architecture, product | Review this plan, local-first processing, living-room scope and text-based guidance. Owner approves before implementation. |
| 1. Feasibility | iOS, QA, lead | Build a small photo import and validation spike. Compare at least one practical baseline against the local image model. Produce benchmark CSV and summary with quality and latency results, including unavailable and uncertain cases. Use a single on-device session to gather evidence. Lead can proceed if agreed targets are met. Bring the owner in for scope, cloud processing or spend decisions. |
| 2. MVP build | iOS, QA, lead | Deliver the photo flow and reuse-first guidance. Australian shopping links are conditional on the core flow proving useful. CI runs build, unit tests and simulator UI checks. QA inspects screenshots and failures. Lead reviews the exact PR revision, fixes issues and reruns checks. |
| 3. Device and merge | Owner, QA, lead | Run the Xcode build on the iPhone 15 Pro Max. Exercise a clear lounge, a portrait/exterior, a poor-quality shot, reuse advice, and an AU product link. Carry forward the spike evidence and rerun on-device model checks if the implementation changed. Owner approves the merge after lead sign-off. Release is a separate decision. |

## Current work

The scope review was merged in PR #1. The feasibility build and ivory redesign are on main. Photo quality thresholds and classification targets await device evidence. See the [device and benchmark instructions](feasibility.md).

## Work packages

1. Import a single photo with PhotosPicker. Cover loading, cancellation, replacement, portrait orientation, HEIC/JPEG and decode failures.
2. Return an explicit room usable, retake/uncertain, or unsupported result. A person in the background can coexist with a clearly visible living room. Bedrooms or kitchens can be identified as interiors and shown a living-room-only message. Give actionable retake guidance.
3. Suggest two or three useful changes grounded in the visible furniture. Let the user correct items inferred from the image. Explain where to move an item, why and what to measure. Add optional links from a curated AU catalog. Product IDs and URLs come from catalog entries rather than generated text.
4. On a macOS GitHub Actions runner, pin a suitable Xcode version, run tests on an available iPhone simulator, and upload the .xcresult and screenshots for selection, acceptance, retake, rejection, and recommendations. Use a deterministic analyzer for simulator flows. Use a dedicated photo corpus and the physical iPhone for model accuracy, actual Photos behaviour and latency. Verify CI on the exact PR revision.
5. QA reviews advice on five distinct living rooms. Check that every recommended move refers to a visible or user-confirmed item, names a concrete action, avoids unsupported fit claims, and uses only verified catalog destinations for product links.
6. Backend work is conditional. If local results miss target, QA and architecture first diagnose whether validation, recommendation quality, or device coverage is the problem. Bring any proposed paid processing or photo transfer to the owner.

Phase 1 uses written recommendations. The owner approved design CF-1 for a Debug-only Cloudflare image preview on the usable-room screen. The preview requires an explicit upload action and a local Xcode token. It shows progress, the edited image, and retry after failure. An iPhone test confirmed that the Apple image model accepted a room that Vision marked for retake and that Cloudflare returned an edited preview. The follow-up defaults new photo selections to the Apple image model and asks Cloudflare for visible placement changes. The revised preview still needs a device test. AR, live stock and checkout remain candidates for future work.

## First owner review

Approve the scope in Stage 0. This repo is public and currently has a GPL-3.0 licence. Confirm that is the intended home before adding app code. Test photos must be synthetic, permissively licensed or privately supplied with permission. Personal room photos and credentials belong outside this public repo and its CI artifacts.
