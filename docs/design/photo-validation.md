# Room photo validation redesign

Status: revision 2 proposed. Owner approval is pending. The ivory and espresso mockup board was shared in the project conversation. Record the approved revision in the implementation PR before starting UI changes.

## Proposed flow

| Screen | Design |
|---|---|
| Choose photo | Lead with a clear title, an example living-room photo, one framing hint and one photo selection button. |
| Usable room | Keep the selected photo prominent. Pair the usable result with a text explanation and a choose-another-photo action. |
| Retake | Pair a warning icon with specific guidance for improving the photo. |
| Unsupported | Explain the supported room type beside the selected image and provide a way to choose another photo. |

In implementation, cover processing, import failure and model unavailability as distinct states. Keep model, size and benchmark controls in a Debug testing tools area.

## Reusable design decisions

Use native iOS typography with an ivory screen background (`#FFFBF4`), a warm cream canvas (`#F5EFE5`), espresso text and primary actions (`#372922`), and ivory button labels (`#FFF8ED`). Use antique brass (`#997043`) sparingly in status icons and warm clay for warnings. Define semantic colour and spacing values once so advice and shopping screens can reuse them. Use a consistent photo treatment, status treatment and primary button. Verify dark mode, readable contrast, Dynamic Type reflow, VoiceOver status and action labels, and touch targets at least 44 points tall. Convey status with text and an icon.

The layout is for the photo-validation phase. The makeover advice and shopping screens will have their own mockups and approval when they enter scope.

## Structure and coding conventions

Use the [LuminaClean feature branch architecture](https://github.com/lijowilson/luminaclean/blob/621d643c1acfa758423363ae3d875b703d8cb060/docs/ARCHITECTURE.md) as a reference. Keep Room Makeover's existing feature folders and shared app target.

- Give the reusable palette, typography, spacing and components a shared design system with adaptive light and dark values.
- Keep photo selection and presentation in the feature views. Keep image decoding, Vision and Foundation Models behind a testable boundary. Use a small main-actor state model where it makes cancellation and stale results easier to test.
- Keep benchmark tooling Debug-only. Use deterministic fixtures for light and dark CI screenshots and retain integration coverage of the real Vision pipeline.
