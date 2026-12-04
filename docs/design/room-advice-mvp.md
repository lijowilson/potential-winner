# Room Advice MVP design

Status: revision 1 — approved by the owner for iteration 1 in the project conversation. This document is the implementation reference for the first written room-advice flow.

## Scope

For one room photo that has already received a `usable` result, the user names one item that must stay, chooses a goal, and receives two or three local, no-buy suggestions. The flow does not infer furniture, make fit claims, upload photos, use a network service, show shopping links, accept extra photos, or generate a visual preview.

## Flow and wireframes

### 1. Usable-photo result

Keep the existing selected-photo and success treatment. Add a primary action below the result explanation:

```text
┌──────────────────────────────────┐
│ Your room photo can work          │
│ [selected room photo]             │
│ ✓ The room is visible enough ...  │
│                                  │
│ [ Plan this room                  ]│
│ Choose another photo              │
└──────────────────────────────────┘
```

`Plan this room` is available only for a usable result. Existing retake, unsupported, import-failure and model-unavailable recovery paths remain unchanged.

### 2. Plan setup

```text
┌──────────────────────────────────┐
│ Plan this room                    │
│ Keep one item                     │
│ [ e.g. grey corner sofa          ]│
│                                  │
│ What would help most?             │
│ (•) Make the room feel more open  │
│ ( ) Reduce visual clutter         │
│                                  │
│ [ Show my plan                    ]│
└──────────────────────────────────┘
```

The keep-item field is required. The primary action stays disabled until non-whitespace text is present; on an attempted invalid submission, show a concise inline error. The two goals use a labelled, accessible single-select control, with "Make the room feel more open" selected by default.

### 3. Brief generation state

```text
┌──────────────────────────────────┐
│ Preparing your plan               │
│ ◌ Turning your goal into steps…   │
│                                  │
│ Your photo stays on this iPhone.  │
└──────────────────────────────────┘
```

Use a brief local progress state so the result transition is understandable. It is not an AI inference claim.

### 4. Advice result

```text
┌──────────────────────────────────┐
│ A plan around your grey sofa      │
│ Goal: More open                   │
│                                  │
│ 1  Clear a direct walking route   │
│    ... Measure/check first ...    │
│ 2  Pull the conversation area ... │
│    ... Measure/check first ...    │
│ 3  Remove one visual distraction  │
│                                  │
│ [ Adjust my plan                  ]│
│ Choose another photo              │
└──────────────────────────────────┘
```

Always display exactly two or three numbered cards. Advice must refer only to the user-entered keep item and general room-planning actions. Where a move depends on space, the card says to measure or check first rather than declaring it will fit.

## Reusable visual decisions

Continue the approved photo-validation system: ivory canvas, warm cream cards, espresso text/actions, restrained antique-brass positive status and warm-clay warnings. Reuse the 20-point card radius, 16–20 point card padding, 24-point horizontal page inset, and 54-point primary button height. Use native Dynamic Type text styles rather than fixed-size body copy.

The form's text field has a visible label, example placeholder and a persistent error area. Goal controls expose both the goal and selected state to VoiceOver. Cards use a text ordinal (not colour alone), with VoiceOver labels such as “Recommendation 1 of 3.” Primary and secondary actions meet the 44-point touch-target minimum. Verify light and dark mode, larger text, VoiceOver ordering and focus after form validation.

## Acceptance for implementation

- Advice setup is reachable only after a usable photo result.
- The entered keep item is trimmed for validation but appears verbatim in the plan header and relevant copy.
- Each result has two or three ordered, deterministic steps tied to the chosen goal.
- No advice claims that an object is visible, fits, or has a known dimension.
- Setup, preparation and result screens have deterministic fixtures for UI tests and light/dark CI screenshots.

## Explicit scope exclusions

No Apple Intelligence advice generation, cloud AI, product shopping, rendering, AR, layout measurements, room scanning, extra-photo capture or camera preflight is included in this revision.
