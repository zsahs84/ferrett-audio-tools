import Foundation

// MARK: - Data the Python engine reports (stem_engine.py list / catalog)

struct PipelineStep: Codable, Hashable {
    var label: String?
    var model: String
    var input: String?
    var engine: String?
    var downloaded: Bool?

    var title: String { label ?? model }
    var inputName: String { input ?? "source" }
}

struct Pipeline: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var category: String?
    var icon: String?
    var description: String?
    var steps: [PipelineStep]

    var needsDownload: Bool { steps.contains { $0.downloaded == false } }
}

struct EngineInfo: Codable {
    var python: String
    var executable: String
    var has_separator: Bool
    var has_demucs: Bool
    var has_ffmpeg: Bool
    var model_dir: String
    var pipelines_file: String
    var pipelines: [Pipeline]
}

struct CatalogModel: Codable, Identifiable, Hashable {
    var arch: String
    var name: String
    var filename: String
    var stems: [String]
    var downloaded: Bool
    var engine: String?
    var id: String { filename }
}

/// One "@@{json}" line from `stem_engine.py run`.
struct EngineEvent: Decodable {
    struct PlanStep: Decodable { let label: String; let model: String }
    let type: String
    let index: Int?
    let label: String?
    let model: String?
    let reason: String?
    let message: String?
    let path: String?
    let stem: String?
    let seconds: Double?
    let downloading: Bool?
    let output_dir: String?
    let steps: [PlanStep]?
}

struct EngineError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

// MARK: - Where things live

enum AppPaths {
    static let support = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Stem Splitter", isDirectory: true)

    static var userPipelines: URL { support.appendingPathComponent("pipelines.json") }
    static var fallbackModels: URL { support.appendingPathComponent("Models", isDirectory: true) }

    static var engine: URL? {
        Bundle.main.url(forResource: "stem_engine", withExtension: "py", subdirectory: "engine")
    }
    static var bundledPipelines: URL? {
        Bundle.main.url(forResource: "pipelines", withExtension: "json", subdirectory: "engine")
    }
    /// Your edited copy wins over the one baked into the app.
    static var activePipelines: URL? {
        FileManager.default.fileExists(atPath: userPipelines.path) ? userPipelines : bundledPipelines
    }
}

// MARK: - Launching Python

enum Engine {
    /// A Finder-launched app inherits a bare PATH, so put Homebrew back (ffmpeg lives there).
    static var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = ["/opt/homebrew/bin", "/usr/local/bin", env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"]
            .joined(separator: ":")
        env["PYTHONUNBUFFERED"] = "1"
        env["PYTHONIOENCODING"] = "utf-8"
        return env
    }

    /// Run the engine to completion off the main thread; hands stdout back on main.
    static func capture(python: String, args: [String], completion: @escaping (Result<Data, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: python)
            p.arguments = args
            p.environment = environment
            p.currentDirectoryURL = FileManager.default.temporaryDirectory
            let out = Pipe(), err = Pipe()
            p.standardOutput = out
            p.standardError = err
            p.standardInput = FileHandle.nullDevice
            do {
                try p.run()
            } catch {
                let msg = "Couldn't start Python at \(python). Set the right interpreter in Settings. (\(error.localizedDescription))"
                DispatchQueue.main.async { completion(.failure(EngineError(message: msg))) }
                return
            }
            // Drain both pipes at once so a chatty stderr can't fill its buffer and deadlock us.
            var errData = Data()
            let group = DispatchGroup()
            group.enter()
            DispatchQueue.global().async {
                errData = err.fileHandleForReading.readDataToEndOfFile()
                group.leave()
            }
            let outData = out.fileHandleForReading.readDataToEndOfFile()
            group.wait()
            p.waitUntilExit()

            let result: Result<Data, Error>
            if p.terminationStatus == 0 {
                result = .success(outData)
            } else {
                let tail = String(decoding: errData, as: UTF8.self)
                    .split(separator: "\n").suffix(4).joined(separator: "\n")
                result = .failure(EngineError(message: "The engine failed (exit \(p.terminationStatus)):\n\(tail)"))
            }
            DispatchQueue.main.async { completion(result) }
        }
    }
}
