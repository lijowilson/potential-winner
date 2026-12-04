# Room Makeover MVP backlog

Status: proposed product scope. The device feasibility gate is pending. This backlog records decisions to test and does not approve implementation.

| Item | Scope | Acceptance evidence |
|---|---|---|
| MVP-01 Validate a living-room photo | Start with one photo from Photos. Use ImageIO and Apple Vision as the baseline. Compare the local Apple image model via Foundation Models on the iPhone 15 Pro Max. | Give a usable, retake/uncertain, or unsupported verdict with a clear next step. A living area in an open-plan room can qualify. Distinguish analysis failure and model unavailability from an unsuitable photo. |
| MVP-02 Request a useful extra angle | Start with one photo. Ask for up to two extra angles only when something relevant is missing. For example, ask to see the wall opposite the sofa when its placement depends on that wall. | Check each photo, then give the advice model the usable photos as separate, labelled images. Keep a usable first photo if a second is rejected. Avoid claiming reliable measurements from a single image or automatically stitching photos. |
| MVP-03 Suggest changes using existing furniture | Let the user name one item to keep and choose a goal such as easier movement or less visual clutter. Prototype advice using Apple Intelligence on device. | Give two or three ordered A$0 steps grounded in visible or confirmed details. Preserve the keep item. Say what to measure if clearance or fit is uncertain. |
| MVP-04 Reversible refresh | Offer a rental-friendly preference if the core advice proves useful. | Suggest reversible changes and respect product installation requirements. |
| MVP-05 Optional Australian shopping | After the A$0 plan proves useful, consider up to three curated IKEA AU or Kmart AU product links within an AUD budget. | Verify the URL, listed dimensions and check date. Let the retailer confirm current stock and delivery. Avoid guarantees about fit. |

## Feasibility and pilot

- Record results from the physical iPhone on the [feasibility plan](feasibility.md). Use its [held-out accuracy and latency targets](architecture/README.md). Record uncertain and unavailable outcomes separately. Simulator UI evidence does not establish photo accuracy.
- Compare one, three and ten **separate** views of the same rooms using synthetic or consent-cleared fixtures. Ten is a research condition. Track whether extra views improve advice, reduce incorrect references or unsafe layout assumptions, and justify the capture time and inference cost. Verify model availability and multi-image behaviour on the target device.
- Pilot with eight Australian households. Aim for six finding one useful change, four trying it within 48 hours, and zero keep-item or reversible-only violations. Treat these as proposed pilot targets.
- Get design approval before building UI changes. QA posts screenshots and exact-commit CI evidence before review. See [milestones and approvals](phase-1.md).

## FEAS-01 — Compare Apple Intelligence and external AI

**Decision:** Which model can reliably validate photos and produce useful advice from one or more views? The two tasks can use different models.

| Candidate | Trial |
|---|---|
| Apple Vision | Run the current baseline on the iPhone 15 Pro Max and record scene verdicts, failures, and latency. |
| Apple Intelligence | Verify availability on the iPhone. Test living-room validation, furniture recognition across one and three labelled views, and an A$0 plan that preserves the chosen item. Record model unavailable and inconclusive outcomes separately. |
| OpenAI or Gemini | Keep as an optional comparison if the local result misses the gate or leaves a material device coverage gap. Request approval for the provider, test-data transfer and spending cap first. Start with synthetic or approved, metadata-stripped fixtures. |

Use the same labelled room cases, instructions and output fields wherever the candidates support them. Record room acceptance and false acceptance, furniture and cross-view consistency, adherence to keep and no-buy constraints, usefulness of each move, unsupported fit claims, and median and p95 response time. For cloud candidates, include estimated and measured cost per room, network failure behaviour, applicable data handling and retention terms, and device coverage.

Prefer on-device processing if it meets the [validation targets](architecture/README.md) and [pilot criteria](#feasibility-and-pilot). Compare cloud only when the evidence identifies a gap it may close. If neither approach meets the requirements, narrow the feature or ask the user for more context before proceeding. Cloud credentials belong server-side under the app’s own API billing. Provide explicit consent before sending any customer photo off-device.

## Processing boundaries

Keep photo analysis on device in the proposed MVP. Apple Vision validates photos in the baseline; Apple Intelligence is the proposed model for advice and multi-view understanding. A cloud comparison with OpenAI or Gemini requires separate approval for cost and external processing, explicit user consent, a metadata-stripped copy, and server-side API credentials under the app’s own billing.

Panorama stitching, 3D scanning, automatic measurements, photorealistic renders, live stock, and checkout are future work.
