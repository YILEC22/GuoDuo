// 从上游 FCFeedback.swift 抽出的纯工具（红果Plus 不含反馈 UI / API 业务）：
// 电视壁纸 / 壁纸广场仍在用文件大小、字节格式化、multipart 表单构造、相册选视频。
// 符号名保持原样，调用方不用改。
import Foundation
import CoreTransferable
import UniformTypeIdentifiers

enum FCFeedbackDraft {
    nonisolated static func size(_ url: URL) -> Int { ((try? FileManager.default.attributesOfItem(atPath: url.path)[.size]) as? NSNumber)?.intValue ?? 0 }
}

func fcBytes(_ n: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file) }

enum FCFeedbackAPI {
    struct Form {
        private let boundary = "fc-" + UUID().uuidString
        private(set) var body = Data()
        var contentType: String { "multipart/form-data; boundary=\(boundary)" }
        mutating func field(_ name: String, _ value: String) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        mutating func file(_ name: String, _ filename: String, _ type: String, _ data: Data) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\nContent-Type: \(type)\r\n\r\n".utf8))
            body.append(data)
            body.append(Data("\r\n".utf8))
        }
        func finished() -> Data { body + Data("--\(boundary)--\r\n".utf8) }
    }
}

struct FCPickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { SentTransferredFile($0.url) } importing: { r in
            let ext = r.file.pathExtension.isEmpty ? "mov" : r.file.pathExtension
            let dst = FileManager.default.temporaryDirectory.appendingPathComponent("fb-src-\(UUID().uuidString.prefix(8)).\(ext)")
            try FileManager.default.copyItem(at: r.file, to: dst)
            return Self(url: dst)
        }
    }
}
