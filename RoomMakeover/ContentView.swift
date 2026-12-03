import Foundation
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

struct ContentView: View {
    private struct AnalysisRequest: Equatable {
        let id = UUID()
        let item: PhotosPickerItem
        let longEdge: Int
        let mode: RoomPhotoMode
    }

    private enum PhotoState {
        case idle
        case loading
        case result(RoomPhotoAssessment, UIImage?, AnalysisRequest?)
        case importFailed
    }

    @State private var selection: PhotosPickerItem?
    @State private var longEdge = RoomPhotoAnalyzer.defaultLongEdge
    @State private var mode = RoomPhotoMode.vision
    @State private var request: AnalysisRequest?
    @State private var photoState: PhotoState

    init() {
        _photoState = State(initialValue: Self.initialState())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Choose a living room photo that shows the furniture and some of the surrounding space.")
                        .font(.body)

                    VStack(alignment: .leading, spacing: 12) {
                        Picker("Analysis method", selection: $mode) {
                            ForEach(RoomPhotoMode.allCases) { option in
                                Text(label(for: option)).tag(option)
                            }
                        }
                        Picker("Processing size", selection: $longEdge) {
                            ForEach([384, 768, 1280], id: \.self) { size in
                                Text("\(size) px").tag(size)
                            }
                        }
                        Text("Processing size is the maximum length of the photo’s longest side during analysis.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    PhotosPicker(
                        selection: $selection,
                        matching: .images,
                        preferredItemEncoding: .current
                    ) {
                        Label("Choose Photo", systemImage: "photo")
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("room-photo-picker")

                    if let selection {
                        Button("Analyse Selected Photo Again") {
                            startAnalysis(of: selection)
                        }
                    }

                    photoStatus

                    #if DEBUG
                    NavigationLink("Photo Benchmark") {
                        PhotoBenchmarkView()
                    }
                    #endif
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("Room Makeover")
        }
        .onChange(of: selection) { _, item in
            if let item {
                startAnalysis(of: item)
            } else {
                request = nil
                photoState = .idle
            }
        }
        .task(id: request) { [request] in
            if let request {
                await inspect(request)
            }
        }
    }

    @ViewBuilder
    private var photoStatus: some View {
        switch photoState {
        case .idle:
            EmptyView()
        case .loading:
            ProgressView("Checking your photo")
        case let .result(assessment, preview, completedRequest):
            if let preview {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 280)
                    .clipShape(.rect(cornerRadius: 16))
                    .accessibilityLabel("Selected photo")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(title(for: assessment.verdict))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("room-photo-verdict")
                Text(assessment.detail)
                if let completedRequest {
                    Text("\(label(for: completedRequest.mode)) · Up to \(completedRequest.longEdge) px")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Text("Analysis time: \(assessment.elapsedMilliseconds) ms")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        case .importFailed:
            VStack(alignment: .leading, spacing: 8) {
                Text("Couldn’t open this photo")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("room-photo-verdict")
                Text("Choose another photo or try again if it is still downloading from iCloud.")
            }
        }
    }

    private func title(for verdict: RoomPhotoVerdict) -> LocalizedStringKey {
        switch verdict {
        case .usable: "Living room photo looks usable"
        case .retake: "Try a clearer photo"
        case .unsupported: "Choose a living room photo"
        }
    }

    private func label(for option: RoomPhotoMode) -> String {
        switch option {
        case .vision: "Vision baseline"
        case .foundationModels: "Apple image model"
        }
    }

    private func startAnalysis(of item: PhotosPickerItem) {
        request = AnalysisRequest(item: item, longEdge: longEdge, mode: mode)
        photoState = .loading
    }

    private func inspect(_ currentRequest: AnalysisRequest) async {
        guard !Task.isCancelled, request == currentRequest else { return }
        do {
            guard let data = try await currentRequest.item.loadTransferable(type: Data.self) else {
                setState(.importFailed, for: currentRequest)
                return
            }
            try Task.checkCancellation()
            let assessment = await RoomPhotoAnalyzer.analyze(
                data, longEdge: currentRequest.longEdge, mode: currentRequest.mode
            )
            try Task.checkCancellation()
            guard request == currentRequest, selection == currentRequest.item else { return }
            let thumbnail = await Self.loadThumbnail(from: data)
            let preview = thumbnail.map { UIImage(cgImage: $0) }
            setState(.result(assessment, preview, currentRequest), for: currentRequest)
        } catch {
            setState(.importFailed, for: currentRequest)
        }
    }

    private func setState(_ state: PhotoState, for completedRequest: AnalysisRequest) {
        guard !Task.isCancelled, request == completedRequest, selection == completedRequest.item else { return }
        photoState = state
    }

    nonisolated private static func loadThumbnail(from data: Data) async -> CGImage? {
        let task = Task.detached(priority: .userInitiated) {
            thumbnail(from: data)
        }
        return await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    nonisolated private static func thumbnail(from data: Data) -> CGImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard !Task.isCancelled,
              data.count <= RoomPhotoAnalyzer.maximumSourceBytes,
              let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let width = properties[kCGImagePropertyPixelWidth as String] as? Int,
              let height = properties[kCGImagePropertyPixelHeight as String] as? Int,
              width > 0,
              height > 0,
              width <= RoomPhotoAnalyzer.maximumSourcePixels / height
        else {
            return nil
        }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 900
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary)
    }

    private static func initialState() -> PhotoState {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let fixtures: [(String, RoomPhotoVerdict, String)] = [
            ("--fixture-usable", .usable, "The main furniture and surrounding room are visible."),
            ("--fixture-retake", .retake, "Try a brighter photo taken from farther back."),
            ("--fixture-unsupported", .unsupported, "This photo does not show a living room.")
        ]
        if let fixture = fixtures.first(where: { arguments.contains($0.0) }) {
            return .result(
                RoomPhotoAssessment(verdict: fixture.1, detail: fixture.2, elapsedMilliseconds: 123),
                nil,
                nil
            )
        }
        #endif
        return .idle
    }
}
