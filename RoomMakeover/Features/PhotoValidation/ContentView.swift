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
    @State private var request: AnalysisRequest?
    @State private var photoState: PhotoState
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 44
    #if DEBUG
    @State private var showingTestingTools = false
    @State private var comparisonMode = RoomPhotoMode.foundationModels
    #endif

    init() {
        _photoState = State(initialValue: Self.initialState())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Room Makeover")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RoomDesign.secondaryInk)
                    photoStatus

                    #if DEBUG
                    Button {
                        showingTestingTools = true
                    } label: {
                        Label("Testing tools", systemImage: "slider.horizontal.3")
                            .font(.footnote.weight(.medium))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(RoomDesign.secondaryInk)
                    .accessibilityIdentifier("testing-tools-link")
                    #endif
                }
                .frame(maxWidth: 540, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(RoomDesign.canvas.ignoresSafeArea())
            .foregroundStyle(RoomDesign.ink)
            .toolbar(.hidden, for: .navigationBar)
        }
        #if DEBUG
        .sheet(isPresented: $showingTestingTools) {
            NavigationStack {
                testingTools
            }
        }
        .preferredColorScheme(Self.debugAppearance)
        #endif
        .onChange(of: selection) { _, item in
            if let item {
                startAnalysis(of: item, mode: .foundationModels)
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
            Text("Start with a room photo")
                .font(.system(size: titleSize, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            examplePhoto
            Text("Choose a photo that shows the main furniture and the space around it.")
                .foregroundStyle(RoomDesign.secondaryInk)
            photoPicker("Choose Photo")
            Label("Your photo is analysed on this iPhone.", systemImage: "lock")
                .font(.footnote)
                .foregroundStyle(RoomDesign.secondaryInk)
        case .loading:
            ProgressView("Checking your photo")
                .tint(RoomDesign.brass)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(RoomDesign.surface, in: .rect(cornerRadius: 20))
            photoPicker("Choose Another Photo")
        case let .result(assessment, preview, completedRequest):
            verdictHeading(title(for: assessment))
            if let preview {
                selectedPhoto(Image(uiImage: preview), blur: 0)
            }
            #if DEBUG
            if completedRequest == nil {
                selectedPhoto(
                    Image(assessment.verdict == .unsupported ? "ExampleOutdoor" : "ExampleLivingRoom"),
                    blur: assessment.verdict == .retake ? 5 : 0
                )
            }
            #endif
            statusHelp(
                detail: assessment.detail,
                symbol: symbol(for: assessment),
                needsAction: assessment.verdict != .usable
            )
            #if DEBUG
            if assessment.verdict == .usable {
                if let completedRequest, completedRequest.item == selection {
                    cloudflarePreview(for: completedRequest)
                        .id(completedRequest.id)
                } else if completedRequest == nil, let fixture = Self.cloudflareFixture {
                    CloudflarePreviewView(generate: fixture)
                }
            }
            #endif
            photoPicker("Choose Another Photo")
        case .importFailed:
            verdictHeading("Couldn’t open this photo")
            statusHelp(
                detail: "Choose another photo or try again if it is still downloading from iCloud.",
                symbol: "exclamationmark",
                needsAction: true
            )
            photoPicker("Choose Another Photo")
        }
    }

    private var examplePhoto: some View {
        Color.clear
            .aspectRatio(1.55, contentMode: .fit)
            .overlay {
                Image("ExampleLivingRoom")
                    .resizable()
                    .scaledToFill()
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .bottomLeading) {
                Text("Example photo")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RoomDesign.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(RoomDesign.canvas, in: .capsule)
                    .padding(12)
            }
            .clipShape(.rect(cornerRadius: 20))
    }

    private func selectedPhoto(_ image: Image, blur: CGFloat) -> some View {
        image.resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity, maxHeight: 300)
            .blur(radius: blur)
            .background(RoomDesign.surface)
            .clipShape(.rect(cornerRadius: 20))
            .accessibilityLabel("Selected photo")
    }

    private func photoPicker(_ label: LocalizedStringKey) -> some View {
        PhotosPicker(selection: $selection, matching: .images, preferredItemEncoding: .current) {
            Label(label, systemImage: "photo")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(RoomDesign.actionInk)
                .frame(maxWidth: .infinity, minHeight: 54)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(RoomDesign.actionBackground, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("room-photo-picker")
    }

    private func verdictHeading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.system(size: titleSize, weight: .bold))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("room-photo-verdict")
    }

    private func statusHelp(detail: String, symbol: String, needsAction: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(needsAction ? RoomDesign.clay : RoomDesign.brass)
                .padding(12)
                .background(needsAction ? RoomDesign.claySurface : RoomDesign.brassSurface, in: .circle)
                .accessibilityHidden(true)
            Text(detail)
                .foregroundStyle(RoomDesign.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(RoomDesign.surface, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(RoomDesign.outline)
                .allowsHitTesting(false)
        }
    }

    private func symbol(for assessment: RoomPhotoAssessment) -> String {
        if assessment.status == .modelUnavailable || assessment.status == .inferenceFailed {
            return "exclamationmark"
        }
        return switch assessment.verdict {
        case .usable: "checkmark"
        case .retake: "camera"
        case .unsupported: "photo"
        }
    }

    #if DEBUG
    private func cloudflarePreview(for request: AnalysisRequest) -> CloudflarePreviewView {
        let generate = RoomMakeoverClient.configuredPreview().map { client in
            { () async throws -> Data in
                guard let data = try await request.item.loadTransferable(type: Data.self) else {
                    throw RoomMakeoverClient.ClientError.invalidPhoto
                }
                try Task.checkCancellation()
                return try await client.edit(photoData: data)
            }
        }
        return CloudflarePreviewView(generate: generate)
    }

    private static var cloudflareFixture: (() async throws -> Data)? {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--fixture-cloudflare-failure") {
            return { throw URLError(.notConnectedToInternet) }
        }
        if arguments.contains("--fixture-cloudflare-success") {
            return {
                guard let image = UIImage(named: "ExampleLivingRoom")?.jpegData(compressionQuality: 0.8) else {
                    throw RoomMakeoverClient.ClientError.invalidResponse
                }
                return image
            }
        }
        return nil
    }

    private var testingTools: some View {
        Form {
            Section("Photo analysis") {
                Picker("Analysis method", selection: $comparisonMode) {
                    ForEach(RoomPhotoMode.allCases) { option in
                        Text(label(for: option)).tag(option)
                    }
                }
                Picker("Processing size", selection: $longEdge) {
                    ForEach([384, 768, 1280], id: \.self) { size in
                        Text("\(size) px").tag(size)
                    }
                }
                if let selection {
                    Button("Analyse Selected Photo Again") {
                        showingTestingTools = false
                        startAnalysis(of: selection, mode: comparisonMode)
                    }
                }
            }
            if case let .result(assessment, _, completedRequest) = photoState, let completedRequest {
                Section("Last analysis") {
                    LabeledContent("Method", value: label(for: completedRequest.mode))
                    LabeledContent("Processing size", value: "\(completedRequest.longEdge) px")
                    LabeledContent("Analysis time", value: "\(assessment.elapsedMilliseconds) ms")
                }
            }
            Section {
                NavigationLink("Photo Benchmark") {
                    PhotoBenchmarkView()
                }
                .accessibilityIdentifier("photo-benchmark-link")
            }
        }
        .navigationTitle("Testing tools")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { showingTestingTools = false }
            }
        }
    }

    private static var debugAppearance: ColorScheme? {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--appearance-dark") { return .dark }
        if arguments.contains("--appearance-light") { return .light }
        return nil
    }
    #endif

    private func title(for assessment: RoomPhotoAssessment) -> LocalizedStringKey {
        if assessment.status == .modelUnavailable { return "Apple image model unavailable" }
        if assessment.status == .inferenceFailed { return "Photo analysis couldn’t finish" }
        return switch assessment.verdict {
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

    private func startAnalysis(of item: PhotosPickerItem, mode: RoomPhotoMode) {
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
