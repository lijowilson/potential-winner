#if DEBUG
import CoreTransferable
import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct PhotoBenchmarkView: View {
    private struct RunRequest: Equatable {
        let id = UUID()
        let folder: URL
    }

    private struct Report: Transferable {
        let csv: String

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .commaSeparatedText) { report in
                Data(report.csv.utf8)
            }
            .suggestedFileName("room-photo-benchmark.csv")
        }
    }

    private enum Status {
        case idle
        case running(completed: Int, total: Int)
        case ready(Report)
        case cancelled
        case failed(String)
    }

    @State private var choosingFolder = false
    @State private var request: RunRequest?
    @State private var status: Status = .idle

    var body: some View {
        List {
            Section {
                Text("Choose a folder in Files containing photos in the usable, unsupported and retake subfolders.")
                if case .running = status {
                    Button("Cancel Benchmark", role: .cancel) {
                        request = nil
                        status = .cancelled
                    }
                } else {
                    Button("Choose Dataset Folder") {
                        choosingFolder = true
                    }
                }
            }
            switch status {
            case .idle:
                EmptyView()
            case let .running(completed, total):
                if total > 0 {
                    ProgressView(value: Double(completed), total: Double(total)) {
                        Text("Benchmark in progress")
                    } currentValueLabel: {
                        Text("\(completed) of \(total) analyses")
                    }
                } else {
                    ProgressView("Preparing the benchmark")
                }
            case let .ready(report):
                ShareLink(
                    item: report,
                    preview: SharePreview("Room photo benchmark", image: Image(systemName: "doc.text"))
                ) {
                    Label("Share Benchmark CSV", systemImage: "square.and.arrow.up")
                }
            case .cancelled:
                Text("Benchmark cancelled.")
            case let .failed(message):
                Label {
                    Text(message)
                } icon: {
                    Image(systemName: "exclamationmark.circle")
                }
            }
        }
        .navigationTitle("Photo Benchmark")
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            switch result {
            case let .success(folder):
                request = RunRequest(folder: folder)
                status = .running(completed: 0, total: 0)
            case let .failure(error):
                status = .failed(error.localizedDescription)
            }
        }
        .task(id: request) { [request] in
            if let request {
                await runBenchmark(request)
            }
        }
    }

    private func runBenchmark(_ currentRequest: RunRequest) async {
        guard !Task.isCancelled, request == currentRequest else { return }

        do {
            let csv = try await PhotoBenchmark.run(folder: currentRequest.folder) { completed, total in
                await MainActor.run {
                    guard !Task.isCancelled, request == currentRequest else { return }
                    status = .running(completed: completed, total: total)
                }
            }
            guard !Task.isCancelled, request == currentRequest else { return }
            status = .ready(Report(csv: csv))
        } catch {
            guard !Task.isCancelled, request == currentRequest else { return }
            status = .failed(error.localizedDescription)
        }
    }
}
#endif
