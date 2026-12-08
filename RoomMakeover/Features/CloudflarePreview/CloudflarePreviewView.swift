#if DEBUG
import SwiftUI
import UIKit

struct CloudflarePreviewView: View {
    private enum PreviewState {
        case ready
        case loading(UUID)
        case result(UIImage)
        case failed(String)
    }

    let generate: (() async throws -> Data)?
    @State private var state = PreviewState.ready

    private var requestID: UUID? {
        if case let .loading(id) = state { return id }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cloudflare preview")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            switch state {
            case .ready:
                Text("Generating a preview sends a resized copy of your photo to Cloudflare.")
                    .foregroundStyle(RoomDesign.secondaryInk)
                if generate == nil {
                    Text("Set ROOM_MAKEOVER_PREVIEW_TOKEN in the Xcode Run scheme to enable this preview.")
                        .font(.footnote)
                        .foregroundStyle(RoomDesign.secondaryInk)
                }
                generateButton("Generate edited preview")
            case .loading:
                ProgressView("Generating preview…")
                    .tint(RoomDesign.brass)
                    .frame(minHeight: 44)
            case let .result(image):
                Text("Edited preview")
                    .font(.subheadline.weight(.semibold))
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 300)
                    .clipShape(.rect(cornerRadius: 12))
                    .accessibilityLabel("Cloudflare edited room photo")
                    .accessibilityIdentifier("cloudflare-preview-image")
            case let .failed(message):
                Text(message)
                    .foregroundStyle(RoomDesign.secondaryInk)
                    .accessibilityIdentifier("cloudflare-preview-error")
                generateButton("Try again")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(RoomDesign.surface, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(RoomDesign.outline)
                .allowsHitTesting(false)
        }
        .task(id: requestID) { [requestID] in
            guard let requestID else { return }
            await loadPreview(for: requestID)
        }
    }

    private func generateButton(_ title: LocalizedStringKey) -> some View {
        Button {
            state = .loading(UUID())
            UIAccessibility.post(notification: .announcement, argument: "Generating preview.")
        } label: {
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .tint(RoomDesign.actionBackground)
        .foregroundStyle(RoomDesign.actionInk)
        .disabled(generate == nil)
        .accessibilityIdentifier("cloudflare-preview-generate")
    }

    private func loadPreview(for id: UUID) async {
        guard let generate, !Task.isCancelled, requestID == id else { return }
        do {
            let bytes = try await generate()
            guard !Task.isCancelled, requestID == id else { return }
            guard let image = UIImage(data: bytes) else {
                throw RoomMakeoverClient.ClientError.invalidResponse
            }
            state = .result(image)
            UIAccessibility.post(notification: .announcement, argument: "Edited preview ready.")
        } catch {
            guard !Task.isCancelled, requestID == id else { return }
            let message = Self.errorMessage(for: error)
            state = .failed(message)
            UIAccessibility.post(notification: .announcement, argument: message)
        }
    }

    private static func errorMessage(for error: Error) -> String {
        if let clientError = error as? RoomMakeoverClient.ClientError {
            switch clientError {
            case .invalidPhoto:
                return "Couldn’t prepare this photo for upload. Choose another photo."
            case .invalidResponse:
                return "Cloudflare returned an unreadable preview."
            case .server(401, _):
                return "The preview token was rejected. Check the Xcode Run scheme."
            case .server(503, _):
                return "The Cloudflare preview is disabled. Check the Worker secret."
            case .server(502, _):
                return "Cloudflare couldn’t generate the image. Check Workers AI usage or try again."
            case .server:
                return "Cloudflare couldn’t complete the preview. Try again."
            }
        }
        if error is URLError {
            return "Couldn’t reach Cloudflare. Check your connection and try again."
        }
        return "Couldn’t read the Cloudflare response. Try again."
    }
}
#endif
