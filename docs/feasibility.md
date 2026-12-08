# Room photo feasibility build

Photo selection uses the iOS 27 on-device Apple image model. Debug reanalysis compares it with Vision scene labels. It exposes 384, 768 and 1280 pixel resize limits and shows the analysis time after photo import. The 768 pixel default, source bounds and Vision confidence thresholds are prototype settings. No room accuracy result has been recorded.

## Run on the target iPhone

1. On the Mac, check out the branch linked in the diagnostics PR, or `main` once diagnostics are merged. Install XcodeGen with Homebrew if necessary, run `xcodegen generate`, and open `RoomMakeover.xcodeproj` in Xcode 27.
2. Choose your Apple team in Signing & Capabilities, select your iPhone 15 Pro Max and run the RoomMakeover scheme. If signing requires a unique bundle ID, adjust the generated project's identifier locally.
3. Import a clear living room, an exterior, a person-centred photo and a dark or blurry room at the default 768 pixels to test the Apple image model. For each photo, open **Testing tools**, explicitly select **Vision baseline**, and use **Analyse Selected Photo Again** to compare the same photo. Enable Apple Intelligence and allow the on-device model to download before recording an unavailable result as a defect.
4. Export the benchmark CSV for an input-by-input comparison. For additional diagnostics, copy the Xcode console lines containing `RoomMakeover model` into a text file. The Debug build records model, size, verdict, status and elapsed time, plus Vision’s top labels or the error domain and code when available. Each analysis has a random run ID to link its result and diagnostics. Images, paths and filenames are excluded from these console lines. Record hardware model, iOS version and Apple Intelligence availability with the export. Keep personal photos off GitHub. Simulator UI tests use deterministic verdicts. A simulator integration test sends an encoded JPEG through ImageIO and Vision. Another checks that batch processing exports all six method and size combinations even when input is corrupt. These checks run without the target phone. A physical iPhone test covers the Photos library flow, Apple image model availability and inference, and accuracy and timing on the intended hardware.

## Benchmark design

Use the interactive build for initial smoke checks. For the holdout, put labelled HEIC, JPEG or PNG files into a dataset folder with subfolders named `usable`, `unsupported` and `retake`. In a Debug build, open **Testing tools**, select **Photo Benchmark**, then **Choose Dataset Folder** once. The app runs both local methods at all three sizes and exports one CSV row per photo, method and size:

```csv
photo_id,expected,method,long_edge_px,verdict,model_status,elapsed_ms
```

Record low-quality and ambiguous inputs separately from clear rooms and clear negatives. Track unavailable and failed runs independently inside the result counts. Use the [architecture acceptance criteria](architecture/README.md) to choose the input size and whether local validation is sufficient.

Use `python3 scripts/summarize-benchmark.py room-photo-benchmark.csv` on the Mac to summarize acceptance, false accepts, retakes, status counts and percentile timing. Use generic filenames before sharing the CSV. Record the iOS version and whether the model was already downloaded alongside the results.
