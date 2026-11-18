import Foundation
import AppKit
import AVFoundation
import UniformTypeIdentifiers

// MARK: - Persisted preferences

final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    @Published var pythonPath: String { didSet { d.set(pythonPath, forKey: "pythonPath") } }
    @Published var modelDir: String { didSet { d.set(modelDir, forKey: "modelDir") } }
    @Published var useCustomOutput: Bool { didSet { d.set(useCustomOutput, forKey: "useCustomOutput") } }
    @Published var customOutputDir: String { didSet { d.set(customOutputDir, forKey: "customOutputDir") } }
    @Published var format: String { didSet { d.set(format, forKey: "format") } }
    @Published var revealWhenDone: Bool { didSet { d.set(revealWhenDone, forKey: "revealWhenDone") } }
    @Published var playSound: Bool { didSet { d.set(playSound, forKey: "playSound") } }

    /// Written into the bundle by build.sh: the python and models folder found at build time.
    static let buildDefaults: [String: String] = {
        guard let url = Bundle.main.url(forResource: "defaults", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return [:] }
        return obj
    }()

    init() {
        pythonPath = d.string(forKey: "pythonPath") ?? Self.detectPython()
        modelDir = d.string(forKey: "modelDir") ?? Self.buildDefaults["modelDir"] ?? AppPaths.fallbackModels.path
        useCustomOutput = d.bool(forKey: "useCustomOutput")
        customOutputDir = d.string(forKey: "customOutputDir") ?? ""
        format = d.string(forKey: "format") ?? "WAV"
        revealWhenDone = d.bool(forKey: "revealWhenDone")
        playSound = d.object(forKey: "playSound") as? Bool ?? true
    }

    static func detectPython() -> String {
        var candidates: [String] = []
        if let p = buildDefaults["pythonPath"] { candidates.append(p) }
        candidates += ["/opt/homebrew/opt/python@3.11/bin/python3.11", "~/uvr-env-311/bin/python",
                       "/opt/homebrew/bin/python3.11", "/usr/local/bin/python3.11", "/opt/homebrew/bin/python3"]
        let expanded = candidates.map { ($0 as NSString).expandingTildeInPath }
        return expanded.first { FileManager.default.isExecutableFile(atPath: $0) } ?? expanded[0]
    }
}

// MARK: - Audio preview

final class PreviewPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playing: String?
    private var player: AVAudioPlayer?

    func toggle(_ path: String) {
        if playing == path { stop(); return }
        stop()
        guard let p = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path)) else { NSSound.beep(); return }
        p.delegate = self
        p.play()
        player = p
        playing = path
    }

    func stop() {
        player?.stop()
        player = nil
        playing = nil
    }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.player = nil; self.playing = nil }
    }
}

// MARK: - App state

final class AppState: ObservableObject {
    static let shared = AppState()
    static let singleID = "__single__"
    static let audioExtensions: Set<String> = ["wav", "wave", "aif", "aiff", "aifc", "flac", "mp3", "m4a", "ogg", "opus", "caf"]

    let settings = AppSettings()
    let runner = JobRunner()
    let player = PreviewPlayer()

    @Published var info: EngineInfo?
    @Published var loadError: String?
    @Published var loading = false
    @Published var selection: String? = nil { didSet { UserDefaults.standard.set(selection, forKey: "lastPipeline") } }
    @Published var files: [URL] = []
    @Published var fileDetails: [URL: String] = [:]
    @Published var catalog: [CatalogModel] = []
    @Published var catalogLoading = false
    @Published var catalogError: String?
    @Published var singleModel: String? = nil { didSet { UserDefaults.standard.set(singleModel, forKey: "singleModel") } }

    init() {
        selection = UserDefaults.standard.string(forKey: "lastPipeline") ?? "full_pipeline"
        singleModel = UserDefaults.standard.string(forKey: "singleModel")
    }

    var pipelines: [Pipeline] { info?.pipelines ?? [] }
    var selectedPipeline: Pipeline? { pipelines.first { $0.id == selection } }
    var usingCustomPipelines: Bool { FileManager.default.fileExists(atPath: AppPaths.userPipelines.path) }

    /// Sidebar sections, in the order categories first appear in pipelines.json.
    var categories: [(name: String, pipelines: [Pipeline])] {
        var order: [String] = []
        var map: [String: [Pipeline]] = [:]
        for p in pipelines {
            let c = p.category ?? "Other"
            if map[c] == nil { order.append(c) }
            map[c, default: []].append(p)
        }
        return order.map { ($0, map[$0]!) }
    }

    var envProblem: String? {
        if let e = loadError { return e }
        guard let i = info else { return nil }
        var missing: [String] = []
        if !i.has_separator { missing.append("audio-separator") }
        if !i.has_demucs { missing.append("demucs") }
        if !missing.isEmpty {
            return "Python \(i.python) (\(i.executable)) is missing \(missing.joined(separator: " and ")). "
                + "Install with:  \(i.executable) -m pip install audio-separator demucs   or choose another Python in Settings."
        }
        if !i.has_ffmpeg { return "ffmpeg wasn't found. Install it with:  brew install ffmpeg" }
        return nil
    }

    var canStart: Bool {
        guard !files.isEmpty, info != nil, envProblem == nil, !runner.isRunning else { return false }
        return selection == Self.singleID ? singleModel != nil : selectedPipeline != nil
    }

    // MARK: engine queries

    func reload() {
        guard let engine = AppPaths.engine?.path, let pf = AppPaths.activePipelines?.path else {
            loadError = "This app bundle is missing its engine. Rebuild it with Stem_Splitter/build.sh."
            return
        }
        loading = true
        Engine.capture(python: settings.pythonPath,
                       args: [engine, "list", "--pipelines", pf, "--model-dir", settings.modelDir]) { [weak self] result in
            guard let self else { return }
            self.loading = false
            switch result {
            case .success(let data):
                do {
                    let info = try JSONDecoder().decode(EngineInfo.self, from: data)
                    self.info = info
                    self.loadError = nil
                    if self.selection != Self.singleID, !info.pipelines.contains(where: { $0.id == self.selection }) {
                        self.selection = info.pipelines.first?.id
                    }
                } catch {
                    self.loadError = "Couldn't understand \(pf): \(error.localizedDescription)"
                }
            case .failure(let e):
                self.info = nil
                self.loadError = e.localizedDescription
            }
        }
        catalog = []  // model download status may have changed
    }

    func loadCatalog() {
        guard !catalogLoading, let engine = AppPaths.engine?.path else { return }
        catalogLoading = true
        catalogError = nil
        Engine.capture(python: settings.pythonPath, args: [engine, "catalog", "--model-dir", settings.modelDir]) { [weak self] result in
            guard let self else { return }
            self.catalogLoading = false
            switch result {
            case .success(let data):
                do { self.catalog = try JSONDecoder().decode([CatalogModel].self, from: data) }
                catch { self.catalogError = "Couldn't read the model catalog: \(error.localizedDescription)" }
            case .failure(let e):
                self.catalogError = e.localizedDescription
            }
        }
    }

    // MARK: files

    static func isAudio(_ url: URL) -> Bool { audioExtensions.contains(url.pathExtension.lowercased()) }

    func addFiles(_ urls: [URL]) {
        var found: [URL] = []
        for u in urls {
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: u.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let items = (try? FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: nil,
                                                                          options: [.skipsHiddenFiles])) ?? []
                found += items.filter(Self.isAudio)
                    .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            } else if Self.isAudio(u) {
                found.append(u)
            }
        }
        guard !found.isEmpty else { NSSound.beep(); return }
        NSApp.activate(ignoringOtherApps: true)

        if runner.isRunning { runner.enqueue(found); return }
        if runner.phase == .finished { player.stop(); runner.reset() }
        let existing = Set(files)
        let new = found.filter { !existing.contains($0) }
        files += new
        new.forEach(describe)
    }

    func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []
        for p in providers where p.canLoadObject(ofClass: URL.self) {
            group.enter()
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url { lock.lock(); urls.append(url); lock.unlock() }
                group.leave()
            }
        }
        group.notify(queue: .main) { self.addFiles(urls) }
        return true
    }

    private func describe(_ url: URL) {
        DispatchQueue.global(qos: .utility).async {
            guard let f = try? AVAudioFile(forReading: url) else { return }
            let fmt = f.fileFormat
            let secs = Double(f.length) / max(fmt.sampleRate, 1)
            let chans = fmt.channelCount == 1 ? "mono" : fmt.channelCount == 2 ? "stereo" : "\(fmt.channelCount) ch"
            let text = String(format: "%d:%02d  ·  %.1f kHz  ·  %@", Int(secs) / 60, Int(secs) % 60, fmt.sampleRate / 1000, chans)
            DispatchQueue.main.async { self.fileDetails[url] = text }
        }
    }

    func openPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.audio, .folder]
        panel.message = "Choose audio files (or a folder of them) to split"
        if panel.runModal() == .OK { addFiles(panel.urls) }
    }

    func chooseOutputFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Use Folder"
        if panel.runModal() == .OK, let url = panel.url {
            settings.customOutputDir = url.path
            settings.useCustomOutput = true
        }
    }

    // MARK: running

    func startSplit() {
        guard canStart, let engine = AppPaths.engine?.path, let pf = AppPaths.activePipelines?.path else { return }
        let single = selection == Self.singleID
        let template: [(label: String, model: String)]
        let title: String
        if single, let m = singleModel {
            title = catalog.first { $0.filename == m }?.name ?? m
            template = [(label: "Run \(m)", model: m)]
        } else if let p = selectedPipeline {
            title = p.name
            template = p.steps.map { ($0.title, $0.model) }
        } else { return }

        player.stop()
        let req = JobRunner.Request(
            python: settings.pythonPath, engine: engine, pipelinesFile: pf, modelDir: settings.modelDir,
            pipelineID: single ? nil : selection, model: single ? singleModel : nil,
            title: title, stepTemplate: template,
            outputDir: settings.useCustomOutput && !settings.customOutputDir.isEmpty ? settings.customOutputDir : nil,
            format: settings.format, revealWhenDone: settings.revealWhenDone, playSound: settings.playSound)
        runner.start(files: files, request: req)
        files = []
    }

    func revealAll() {
        let outs = runner.allOutputs.map(\.url)
        if outs.isEmpty {
            for d in Set(runner.jobs.compactMap(\.outputDir)) { NSWorkspace.shared.open(URL(fileURLWithPath: d)) }
        } else {
            NSWorkspace.shared.activateFileViewerSelecting(outs)
        }
    }

    // MARK: pipelines file

    func customizePipelines() {
        let fm = FileManager.default
        let dest = AppPaths.userPipelines
        if !fm.fileExists(atPath: dest.path), let src = AppPaths.bundledPipelines {
            try? fm.createDirectory(at: AppPaths.support, withIntermediateDirectories: true)
            try? fm.copyItem(at: src, to: dest)
        }
        if !NSWorkspace.shared.open(dest) {
            NSWorkspace.shared.open([dest], withApplicationAt: URL(fileURLWithPath: "/System/Applications/TextEdit.app"),
                                    configuration: NSWorkspace.OpenConfiguration())
        }
        reload()
    }

    func resetPipelines() {
        try? FileManager.default.trashItem(at: AppPaths.userPipelines, resultingItemURL: nil)
        reload()
    }
}
