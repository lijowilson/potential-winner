# Room photo validation redesign

Status: proposed. Owner approval is pending. The review board was shared in the project conversation. Record the approved revision in the implementation PR before starting UI changes.

## Proposed flow

| Screen | Design |
|---|---|
| Choose photo | Lead with a clear title, an example living-room photo, one framing hint and one photo selection button. |
| Usable room | Keep the selected photo prominent. Pair the usable result with a text explanation and a choose-another-photo action. |
| Retake | Pair a warning icon with specific guidance for improving the photo. |
| Unsupported | Explain the supported room type beside the selected image and provide a way to choose another photo. |

In implementation, cover processing, import failure and model unavailability as distinct states. Keep model, size and benchmark controls in a Debug testing tools area.

## Reusable design decisions

Use native iOS typography, warm neutral surfaces, dark green primary actions and a restrained warning colour. Define semantic colour and spacing values once so advice and shopping screens can reuse them. Use a consistent photo treatment, status treatment and primary button. Verify dark mode, readable contrast, Dynamic Type reflow, VoiceOver status and action labels, and touch targets at least 44 points tall. Convey status with text and an icon.

The layout is for the photo-validation phase. The makeover advice and shopping screens will have their own mockups and approval when they enter scope.
