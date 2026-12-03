# Phase 1 architecture

Suggested MVP: SwiftUI, Apple PhotosPicker, ImageIO and an on-device scene and recommendation pipeline. Treat iOS 27 on the iPhone 15 Pro Max as the initial feasibility target. Apple documents still-image inputs for Foundation Models and lists the phone as Apple Intelligence capable. Check vision capability and model availability at runtime, including disabled and model-not-ready states.

~~~mermaid
flowchart TD
  Photo["Select one photo"]
  Prep["Decode and assess quality"]
  Scene["Classify scene locally"]
  Retry["Explain rejection or ask for a new photo"]
  Plan["Draft moves using visible furniture"]
  Catalog["Match curated Australian products"]
  Result["Show plan and optional product links"]
  Photo --> Prep
  Prep -->|Usable| Scene
  Prep -->|Decode or quality issue| Retry
  Scene -->|Unsupported or uncertain| Retry
  Scene -->|Supported living room| Plan
  Plan --> Result
  Catalog --> Result
~~~

## Image validation spike

Normalize orientation and bound decoded memory before analysis. Compare 384, 768 and 1280 pixels on the long edge, with the same photos at each size. Separately test whether minimum source dimensions help catch tiny inputs and whether blur, clipping and exposure checks add predictive value. Compare Vision scene classification or a suitable compatible Core ML baseline with the Foundation Models vision path. Record supported image formats, observed decode errors, model availability and cold/warm latency on the device. Reject a corrupt image cleanly and use an uncertain result when visual evidence is weak.

Use at least 80 held-out source images as a first target, balanced between clear living rooms and unsupported images. Track ambiguous and poor-quality cases separately. Include exterior, portraits, object close-ups, other indoor spaces, rooms with incidental people, dark/bright scenes and crops. Keep variants of the same room together in either tuning or holdout. Report counts and provisional targets of at least 90% acceptance for clean living rooms, at most 5% false acceptance of unsupported images, and p95 analysis after import at or below 3 seconds on the 15 Pro Max. Count all clear held-out rooms in the acceptance denominator, including uncertain and unavailable outcomes. Report these outcomes separately alongside the headline rate. These are go/no-go targets for the spike. Use measured results to choose an input size and retake guidance.

## Advice and privacy

The analyzer returns a structured scene result and tentative list of visible items. Recommendations refer to these items and user corrections. Ask for measurements before suggesting that a piece will fit. The shopper uses local catalog records with retailer, ID, official Australian URL and checked date. Include dimensions and AUD price only when verified. Retailer pages handle current availability and delivery.

Keep photos on device in the initial design. Only consider a cloud backend after failed feasibility targets and owner approval. Compare current OpenAI and Gemini vision models on the same approved fixtures, report per-request pricing and data handling, and keep the key on a rate-limited server. Obtain consent before external photo analysis, use resized metadata-stripped images, and avoid storing image payloads in logs. ChatGPT and Codex allowances are separate from an app's OpenAI API billing. Gemini has distinct API terms and tiers.

Sources: [Apple Foundation Models group lab](https://developer.apple.com/videos/play/wwdc2026/8011/), [Apple Intelligence requirements](https://support.apple.com/en-au/121115), [OpenAI API billing](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform), [Gemini API pricing and data use](https://ai.google.dev/gemini-api/docs/pricing), [Apple device testing](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device).
