import Foundation
import AppKit

struct OutputFile: Identifiable, Hashable {
    let path: String
    let stem: String
    var id: String { path }
    var url: URL { URL(fileURLWithPath: path) }
    var name: String { url.lastPathComponent }
}

struct StepStatus: Identifiable {
    enum State { case pending, running, done, skipped, failed }
    let id: Int
    var label: String
    var model: String
    var state: State = .pending
    var note: String? = nil
    var downloading = false
    var seconds: Double? = nil
}

struct FileJob: Identifiable {
    enum State: Equatable { case queued, running, done, failed(String), cancelled }
    let id = UUID()
    let url: URL
    var state: State = .queued
    var steps: [StepStatus]
    var outputs: [OutputFile] = []
    var outputDir: String? = nil
    var errorMessage: String? = nil
}

/// Runs `stem_engine.py run` once per file, sequentially, and turns its
/// stdout events + stderr tqdm bars into published state for the UI.
/// All mutation happens on the main queue.
final class JobRunner: ObservableObject {
    enum Phase { case idle, running, finished }

    struct Request {
        var python: String
        var engine: String
        var pipelinesFile: String
        var modelDir: String
        var pipelineID: String?
        var model: String?
        var chainJSON: String? = nil
        var title: String
        var stepTemplate: [(label: String, model: String)]
        var outputDir: String?
        var format: String
        var revealWhenDone: Bool
        var playSound: Bool
    }

    struct LogLine: Identifiable { let id: Int; let text: String }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var jobs: [FileJob] = []
    @Published private(set) var currentIndex: Int?
    @Published private(set) var stepFraction: Double = 0
    @Published private(set) var statusLine = ""
    @Published private(set) var log: [LogLine] = []
    @Published private(set) var title = ""
    @Published private(set) var startedAt: Date?
    @Published private(set) var endedAt: Date?

    private var request: Request?
    private var process: Process?
    private var cancelRequested = false
    private var outBuffer = Data()
    private var errBuffer = Data()
    private var openStreams = 0
    private var exited = false
    private var exitStatus: Int32 = 0
    private var runToken = UUID()
    private var logCounter = 0

    private let percent = try! Regex(#"(\d{1,3})%\|"#)
    private let eta = try! Regex(#"\[([\d:]+)<([\d:?]+)"#)

    var isRunning: Bool { phase == .running }
    var allOutputs: [OutputFile] { jobs.flatMap(\.outputs) }
    var wasCancelled: Bool { jobs.contains { $0.state == .cancelled } }

    var overallFraction: Double {
        guard !jobs.isEmpty else { return 0 }
        return jobs.map(fraction(of:)).reduce(0, +) / Double(jobs.count)
    }

    private func fraction(of job: FileJob) -> Double {
        switch job.state {
        case .done, .failed, .cancelled: return 1
        case .queued: return 0
        case .running:
            let finished = job.steps.filter { $0.state == .done || $0.state == .skipped || $0.state == .failed }.count
            let live = job.steps.contains { $0.state == .running } ? stepFraction : 0
            return min(1, (Double(finished) + live) / Double(max(job.steps.count, 1)))
        }
    }

    private static func steps(from r: Request) -> [StepStatus] {
        r.stepTemplate.enumerated().map { StepStatus(id: $0.offset, label: $0.element.label, model: $0.element.model) }
    }

    // MARK: control

    func start(files: [URL], request: Request) {
        guard !isRunning, !files.isEmpty else { return }
        self.request = request
        title = request.title
        jobs = files.map { FileJob(url: $0, steps: Self.steps(from: request)) }
        log = []
        logCounter = 0
        cancelRequested = false
        startedAt = Date()
        endedAt = nil
        phase = .running
        runNext()
    }

    /// Files dropped mid-run join the queue with the same pipeline.
    func enqueue(_ files: [URL]) {
        guard isRunning, let r = request else { return }
        let existing = Set(jobs.map(\.url))
        jobs += files.filter { !existing.contains($0) }.map { FileJob(url: $0, steps: Self.steps(from: r)) }
    }

    func reset() {
        guard !isRunning else { return }
        phase = .idle
        jobs = []
        currentIndex = nil
        log = []
        statusLine = ""
        startedAt = nil
    }

    func cancel() {
        guard isRunning else { return }
        cancelRequested = true
        statusLine = "Stopping…"
        for i in jobs.indices where jobs[i].state == .queued { jobs[i].state = .cancelled }
        guard let p = process, p.isRunning else { return }
        let pid = p.processIdentifier
        // The engine leads its own process group, so -pid also reaches a running demucs child.
        if kill(-pid, SIGTERM) != 0 { p.terminate() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if p.isRunning { kill(-pid, SIGKILL); kill(pid, SIGKILL) }
        }
    }

    /// Used on quit - no grace period.
    func killNow() {
        guard let p = process, p.isRunning else { return }
        kill(-p.processIdentifier, SIGKILL)
        kill(p.processIdentifier, SIGKILL)
    }

    // MARK: process lifecycle

    private func runNext() {
        guard let r = request else { return }
        guard !cancelRequested, let i = jobs.firstIndex(where: { $0.state == .queued }) else {
            allDone()
            return
        }
        currentIndex = i
        jobs[i].state = .running
        stepFraction = 0
        statusLine = "Starting Python…"
        appendLog("━━━━ \(jobs[i].url.lastPathComponent)")

        var args = ["-u", r.engine, "run",
                    "--pipelines", r.pipelinesFile,
                    "--model-dir", r.modelDir,
                    "--input", jobs[i].url.path,
                    "--format", r.format]
        if let cj = r.chainJSON { args += ["--chain-json", cj] }
        else if let id = r.pipelineID { args += ["--pipeline", id] }
        else if let m = r.model { args += ["--model", m] }
        if let o = r.outputDir { args += ["--output-dir", o] }

        let p = Process()
        p.executableURL = URL(fileURLWithPath: r.python)
        p.arguments = args
        p.environment = Engine.environment
        p.currentDirectoryURL = FileManager.default.temporaryDirectory
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        p.standardInput = FileHandle.nullDevice

        let token = UUID()
        runToken = token
        outBuffer = Data()
        errBuffer = Data()
        openStreams = 2
        exited = false

        out.fileHandleForReading.readabilityHandler = { [weak self] h in
            let d = h.availableData
            if d.isEmpty { h.readabilityHandler = nil }
            DispatchQueue.main.async { self?.receive(d, isStdout: true, token: token) }
        }
        err.fileHandleForReading.readabilityHandler = { [weak self] h in
            let d = h.availableData
            if d.isEmpty { h.readabilityHandler = nil }
            DispatchQueue.main.async { self?.receive(d, isStdout: false, token: token) }
        }
        p.terminationHandler = { [weak self] proc in
            let status = proc.terminationStatus
            DispatchQueue.main.async { self?.processExited(status, token: token) }
        }

        do {
            try p.run()
            process = p
        } catch {
            out.fileHandleForReading.readabilityHandler = nil
            err.fileHandleForReading.readabilityHandler = nil
            jobs[i].state = .failed("Couldn't start Python at \(r.python): \(error.localizedDescription)")
            DispatchQueue.main.async { self.runNext() }
        }
    }

    private func receive(_ data: Data, isStdout: Bool, token: UUID) {
        guard token == runToken else { return }
        if data.isEmpty {
            flush(isStdout: isStdout)
            openStreams -= 1
            maybeFinish(token: token)
            return
        }
        if isStdout {
            outBuffer.append(data)
            while let nl = outBuffer.firstIndex(of: 0x0A) {
                let line = outBuffer[outBuffer.startIndex..<nl]
                outBuffer.removeSubrange(outBuffer.startIndex...nl)
                stdoutLine(String(decoding: line, as: UTF8.self))
            }
        } else {
            errBuffer.append(data)
            // tqdm redraws with \r, so treat it as a line break too.
            while let nl = errBuffer.firstIndex(where: { $0 == 0x0A || $0 == 0x0D }) {
                let line = errBuffer[errBuffer.startIndex..<nl]
                errBuffer.removeSubrange(errBuffer.startIndex...nl)
                stderrLine(String(decoding: line, as: UTF8.self))
            }
        }
    }

    private func flush(isStdout: Bool) {
        if isStdout, !outBuffer.isEmpty {
            stdoutLine(String(decoding: outBuffer, as: UTF8.self)); outBuffer = Data()
        } else if !isStdout, !errBuffer.isEmpty {
            stderrLine(String(decoding: errBuffer, as: UTF8.self)); errBuffer = Data()
        }
    }

    private func processExited(_ status: Int32, token: UUID) {
        guard token == runToken else { return }
        exited = true
        exitStatus = status
        maybeFinish(token: token)
        // If something still holds the pipes open, don't wait on it forever.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, token == self.runToken, self.process != nil else { return }
            self.openStreams = 0
            self.maybeFinish(token: token)
        }
    }

    private func maybeFinish(token: UUID) {
        guard token == runToken, exited, openStreams <= 0, process != nil, let i = currentIndex else { return }
        process = nil
        for s in jobs[i].steps.indices where jobs[i].steps[s].state == .running {
            jobs[i].steps[s].state = cancelRequested ? .skipped : .failed
            jobs[i].steps[s].note = cancelRequested ? "Cancelled" : "Stopped unexpectedly"
        }
        if cancelRequested {
            jobs[i].state = .cancelled
        } else if exitStatus == 0 {
            jobs[i].state = .done
        } else {
            let why = jobs[i].errorMessage
                ?? (exitStatus == 1 ? "No stems were produced. Open the log for details."
                                    : "The engine stopped with code \(exitStatus). Open the log for details.")
            jobs[i].state = .failed(why)
        }
        stepFraction = 0
        runNext()
    }

    private func allDone() {
        currentIndex = nil
        endedAt = Date()
        phase = .finished
        let n = allOutputs.count
        statusLine = wasCancelled ? "Cancelled. \(n) stem\(n == 1 ? "" : "s") were written before stopping."
                                  : "\(n) stem\(n == 1 ? "" : "s") written."
        guard let r = request, !wasCancelled else { return }
        if r.playSound { NSSound(named: "Glass")?.play() }
        NSApp.requestUserAttention(.informationalRequest)
        if r.revealWhenDone {
            for dir in Set(jobs.compactMap(\.outputDir)) { NSWorkspace.shared.open(URL(fileURLWithPath: dir)) }
        }
    }

    // MARK: parsing

    private func stdoutLine(_ line: String) {
        guard line.hasPrefix("@@") else {
            if !line.trimmingCharacters(in: .whitespaces).isEmpty { appendLog(line) }
            return
        }
        guard let data = line.dropFirst(2).data(using: .utf8),
              let e = try? JSONDecoder().decode(EngineEvent.self, from: data) else {
            appendLog(line); return
        }
        handle(e)
    }

    private func stderrLine(_ raw: String) {
        let line = raw.trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty else { return }
        if let m = line.firstMatch(of: percent), let pct = Double(m.output[1].substring ?? "") {
            stepFraction = min(1, pct / 100)
            if let t = line.firstMatch(of: eta), let left = t.output[2].substring, left != "?" {
                statusLine = "\(Int(pct))%  ·  about \(left) left in this step"
            } else {
                statusLine = "\(Int(pct))%"
            }
            return  // keep progress bars out of the log
        }
        appendLog(line)
    }

    private func handle(_ e: EngineEvent) {
        guard let j = currentIndex else { return }
        let i = e.index ?? -1
        let valid = jobs[j].steps.indices.contains(i)
        switch e.type {
        case "plan":
            if let s = e.steps {
                jobs[j].steps = s.enumerated().map { StepStatus(id: $0.offset, label: $0.element.label, model: $0.element.model) }
            }
            jobs[j].outputDir = e.output_dir
        case "step":
            if valid {
                jobs[j].steps[i].state = .running
                jobs[j].steps[i].downloading = e.downloading ?? false
            }
            stepFraction = 0
            statusLine = (e.downloading ?? false) ? "Downloading \(e.model ?? "model")…" : (e.label ?? "")
        case "skip":
            if valid { jobs[j].steps[i].state = .skipped; jobs[j].steps[i].note = e.reason }
        case "step_failed":
            if valid { jobs[j].steps[i].state = .failed; jobs[j].steps[i].note = e.message }
            appendLog("✖ \(e.message ?? "step failed")")
        case "step_done":
            if valid {
                jobs[j].steps[i].state = .done
                jobs[j].steps[i].seconds = e.seconds
                jobs[j].steps[i].downloading = false
            }
        case "output":
            if let p = e.path { jobs[j].outputs.append(OutputFile(path: p, stem: e.stem ?? "")) }
        case "done":
            if let d = e.output_dir { jobs[j].outputDir = d }
        case "error":
            jobs[j].errorMessage = e.message
            appendLog("✖ \(e.message ?? "error")")
        default:
            break
        }
    }

    private func appendLog(_ text: String) {
        logCounter += 1
        log.append(LogLine(id: logCounter, text: text))
        if log.count > 3000 { log.removeFirst(500) }
    }
}
