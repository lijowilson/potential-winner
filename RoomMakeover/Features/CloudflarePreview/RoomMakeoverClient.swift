#if DEBUG
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct RoomMakeoverClient {
    let baseURL: URL
    let previewToken: String

    static func configuredPreview() -> Self? {
        guard let token = ProcessInfo.processInfo.environment["ROOM_MAKEOVER_PREVIEW_TOKEN"],
              !token.isEmpty,
              let url = URL(string: "https://room-makeover-worker.lijo-k-wilson.workers.dev") else {
            return nil
        }
        return Self(baseURL: url, previewToken: token)
    }

    enum ClientError: Error {
        case invalidPhoto
        case invalidResponse
        case server(statusCode: Int, message: String)
    }

    private struct EditResponse: Decodable {
        let imageBase64: Data
    }

    private struct ErrorResponse: Decodable {
        let error: String
    }

    static func uploadJPEG(from photoData: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(photoData as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let width = properties[kCGImagePropertyPixelWidth as String] as? Int,
              let height = properties[kCGImagePropertyPixelHeight as String] as? Int,
              width > 0, height > 0 else {
            throw ClientError.invalidPhoto
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: min(511, max(width, height)),
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              max(thumbnail.width, thumbnail.height) <= 511 else {
            throw ClientError.invalidPhoto
        }

        let jpeg = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            jpeg as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil
        ) else {
            throw ClientError.invalidPhoto
        }
        let compression = [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary
        CGImageDestinationAddImage(destination, thumbnail, compression)
        guard CGImageDestinationFinalize(destination) else { throw ClientError.invalidPhoto }
        return jpeg as Data
    }

    func edit(photoData: Data) async throws -> Data {
        try Task.checkCancellation()
        let jpeg = try Self.uploadJPEG(from: photoData)
        let prompt = """
        Create a visibly redesigned layout using the furniture and decor in this photo.
        Make at least two visible placement changes. Reposition one larger piece, such as an existing
        armchair or coffee table, to improve seating and circulation. Then realign the rug or move
        an existing plant or accessory to balance the room. Choose only moves that fit this room.
        Keep walkways and door access clear. Preserve the room, camera angle, and the appearance
        of the existing pieces. Clear loose laundry if needed, but prioritise the layout changes.
        """
        let boundary = UUID().uuidString
        var request = URLRequest(url: baseURL.appendingPathComponent("v1").appendingPathComponent("makeover"))
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("Bearer \(previewToken)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"image\"; filename=\"room.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8)
        body.append(jpeg)
        body.append(Data("\r\n--\(boundary)\r\nContent-Disposition: form-data; name=\"prompt\"\r\n\r\n".utf8))
        body.append(Data(prompt.utf8))
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))

        try Task.checkCancellation()
        let (data, response) = try await URLSession.shared.upload(for: request, from: body)
        guard let http = response as? HTTPURLResponse else { throw ClientError.invalidResponse }
        if http.statusCode != 200 {
            let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.error
            throw ClientError.server(statusCode: http.statusCode, message: message ?? "Request failed.")
        }
        return try JSONDecoder().decode(EditResponse.self, from: data).imageBase64
    }
}
#endif
