import Foundation
import FoundationModels
import ImageIO
import os
import Vision

enum RoomPhotoMode: String, CaseIterable, Identifiable, Sendable {
    case vision
    case foundationModels

    var id: Self { self }
}

enum RoomPhotoVerdict: String, Sendable {
    case usable
    case retake
    case unsupported
}

struct RoomPhotoAssessment: Sendable {
    let verdict: RoomPhotoVerdict
    let detail: String
    let elapsedMilliseconds: Int
    var status: Status = .classified

    enum Status: String, Sendable {
        case classified
        case invalidInput
        case modelUnavailable
        case inferenceFailed
    }
}

enum RoomPhotoAnalyzer {
    #if DEBUG
    private static let modelLogger = Logger(subsystem: "com.lijowilson.roommakeover", category: "PhotoModel")
    #endif

    // Starting inputs for the feasibility comparison, subject to device benchmarking.
    static let defaultLongEdge = 768
    static let minimumShortEdge = 240
    static let maximumSourceBytes = 30 * 1024 * 1024
    static let maximumSourcePixels = 60_000_000

    static func analyze(
        _ data: Data,
        longEdge: Int = defaultLongEdge,
        mode: RoomPhotoMode = .foundationModels
    ) async -> RoomPhotoAssessment {
        let task = Task.detached(priority: .userInitiated) {
            await assess(data, longEdge: longEdge, mode: mode)
        }
        return await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private static func assess(_ data: Data, longEdge: Int, mode: RoomPhotoMode) async -> RoomPhotoAssessment {
        let start = DispatchTime.now().uptimeNanoseconds
        #if DEBUG
        let runID = UUID().uuidString
        #endif

        func result(
            _ verdict: RoomPhotoVerdict,
            _ detail: String,
            status: RoomPhotoAssessment.Status = .classified
        ) -> RoomPhotoAssessment {
            let elapsedMilliseconds = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
            #if DEBUG
            modelLogger.notice(
                "RoomMakeover model run=\(runID, privacy: .public) method=\(mode.rawValue, privacy: .public) size=\(longEdge) status=\(status.rawValue, privacy: .public) verdict=\(verdict.rawValue, privacy: .public) ms=\(elapsedMilliseconds)"
            )
            #endif
            return RoomPhotoAssessment(
                verdict: verdict, detail: detail, elapsedMilliseconds: elapsedMilliseconds, status: status
            )
        }

        guard (384...1280).contains(longEdge),
              data.count <= maximumSourceBytes,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let width = properties[kCGImagePropertyPixelWidth as String] as? Int,
              let height = properties[kCGImagePropertyPixelHeight as String] as? Int,
              width >= minimumShortEdge,
              height >= minimumShortEdge,
              width <= maximumSourcePixels / height
        else {
            return result(.retake, "Choose a clear, full-size photo from Photos.", status: .invalidInput)
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longEdge
        ]
        guard !Task.isCancelled,
              let photo = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else {
            return result(.retake, "Choose another photo and try again.", status: .invalidInput)
        }

        do {
            let verdict: RoomPhotoVerdict
            switch mode {
            case .vision:
                let request = VNClassifyImageRequest()
                try VNImageRequestHandler(cgImage: photo).perform([request])
                let observations = request.results ?? []
                #if DEBUG
                let labels = observations.prefix(8).map {
                    "\($0.identifier)=\(String(format: "%.3f", $0.confidence))"
                }.joined(separator: ", ")
                modelLogger.notice("RoomMakeover model run=\(runID, privacy: .public) labels=\(labels, privacy: .public)")
                #endif
                verdict = classify(observations.map {
                    (label: $0.identifier, confidence: $0.confidence)
                })
            case .foundationModels:
                guard #available(iOS 27, *), SystemLanguageModel.default.isAvailable else {
                    return result(
                        .retake, "The Apple image model is unavailable. It requires iOS 27 and Apple Intelligence to be enabled and ready.",
                        status: .modelUnavailable
                    )
                }
                verdict = try await classifyWithFoundationModels(photo)
            }
            switch verdict {
            case .usable:
                return result(.usable, "The scene looks like a living room.")
            case .retake:
                return result(.retake, "Take a wider, well-lit photo that shows the main furniture.")
            case .unsupported:
                return result(.unsupported, "Use a wide photo of a living room. Portraits, outdoor scenes and other rooms are outside this prototype.")
            }
        } catch {
            #if DEBUG
            let failure = error as NSError
            modelLogger.error(
                "RoomMakeover model run=\(runID, privacy: .public) errorDomain=\(failure.domain, privacy: .public) errorCode=\(failure.code)"
            )
            #endif
            return result(
                .retake, "Photo analysis was unavailable. Try this photo again or choose another one.",
                status: .inferenceFailed
            )
        }
    }

    @available(iOS 27, *)
    private static func classifyWithFoundationModels(_ image: CGImage) async throws -> RoomPhotoVerdict {
        let session = LanguageModelSession()
        let response = try await session.respond(
            generating: RoomScene.self,
            options: GenerationOptions(samplingMode: .greedy)
        ) {
            """
            Categorize the main subject. A usable living room is a wide view of a
            domestic lounge or sitting room with its furniture and layout visible.
            An incidental person does not disqualify that scene. Use unsupportedScene
            for exteriors, portraits, screenshots, close-ups and other room types.
            Use uncertainOrPoorQuality when darkness, blur or framing hides the scene
            or you cannot confidently distinguish the main subject.
            """
            Attachment(image)
        }

        switch response.content {
        case .usableLivingRoom: return .usable
        case .unsupportedScene: return .unsupported
        case .uncertainOrPoorQuality: return .retake
        }
    }

    static func classify(_ observations: [(label: String, confidence: Float)]) -> RoomPhotoVerdict {
        let livingRooms: Set<String> = ["living room", "livingroom", "sitting room", "family room", "drawing room"]
        let unsupportedScenes: Set<String> = [
            "yard", "garden", "outdoor", "outdoors", "street", "forest", "beach",
            "landscape", "portrait", "selfie", "kitchen", "bathroom", "bedroom"
        ]

        var roomConfidence: Float = 0
        var unsupportedConfidence: Float = 0

        for observation in observations {
            let labels = observation.label.lowercased().split(separator: ",").map {
                $0.replacingOccurrences(of: "_", with: " ").trimmingCharacters(in: .whitespaces)
            }
            if labels.contains(where: livingRooms.contains) {
                roomConfidence = max(roomConfidence, observation.confidence)
            }
            if labels.contains(where: unsupportedScenes.contains) {
                unsupportedConfidence = max(unsupportedConfidence, observation.confidence)
            }
        }

        if roomConfidence >= 0.35, roomConfidence - unsupportedConfidence >= 0.15 {
            return .usable
        }
        if unsupportedConfidence >= 0.50, unsupportedConfidence - roomConfidence >= 0.15 {
            return .unsupported
        }
        return .retake
    }
}

@available(iOS 27, *)
@Generable
private enum RoomScene {
    case usableLivingRoom
    case unsupportedScene
    case uncertainOrPoorQuality
}
