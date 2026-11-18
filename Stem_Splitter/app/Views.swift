import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// SF Symbol name from pipelines.json, falling back if it doesn't exist on this macOS.
func symbol(_ name: String?) -> String {
    if let n = name, NSImage(systemSymbolName: n, accessibilityDescription: nil) != nil { return n }
    return "waveform"
}

func stemColor(_ stem: String) -> Color {
    let s = stem.lowercased()
    if s.contains("reverb") && !s.contains("no") || s.contains("noise") || s.contains("crowd") && !s.contains("no") { return .gray }
    if s.contains("vocal") || s.contains("lead") || s.contains("backing") { return .pink }
    if ["drum", "kick", "snare", "tom", "hh", "ride", "crash"].contains(where: s.contains) { return .blue }
    if s.contains("bass") { return .green }
    if s.contains("guitar") { return .yellow }
    if s.contains("piano") { return .purple }
    if s.contains("instrumental") { return .orange }
    return .teal
}

func duration(_ secs: Double) -> String {
    let s = Int(secs.rounded())
    return s >= 60 ? "\(s / 60)m \(s % 60)s" : "\(s)s"
}

struct Pill: View {
    let text: String
    var color: Color = .accentColor
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}

// MARK: - Window

struct ContentView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var runner: JobRunner
    @State private var dropTargeted = false

    var body: some View {
        NavigationSplitView {
            SidebarView(runner: runner)
                .navigationSplitViewColumnWidth(min: 230, ideal: 265, max: 340)
        } detail: {
            Group {
                if runner.phase == .idle {
                    SetupView(settings: state.settings)
                } else {
                    RunView(runner: runner, player: state.player)
                }
            }
            .frame(minWidth: 560, minHeight: 560)
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $dropTargeted) { state.handleDrop($0) }
        .overlay { if dropTargeted { DropOverlay(running: runner.isRunning) } }
        .toolbar {
            ToolbarItemGroup {
                if state.loading { ProgressView().controlSize(.small) }
                Button { state.openPanel() } label: { Label("Add Files", systemImage: "plus") }
                    .help("Add audio files (⌘O)")
                Button { state.reload() } label: { Label("Reload", systemImage: "arrow.clockwise") }
                    .help("Reload pipelines and model status (⌘R)")
            }
        }
        .navigationTitle("Stem Splitter")
        .onAppear { if state.info == nil && state.loadError == nil { state.reload() } }
        .onChange(of: state.selection) { _, _ in
            if runner.phase == .finished { state.player.stop(); runner.reset() }
        }
    }
}

struct DropOverlay: View {
    let running: Bool
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18).fill(Color.accentColor.opacity(0.10))
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 3, dash: [10, 6]))
            VStack(spacing: 10) {
                Image(systemName: "arrow.down.doc.fill").font(.system(size: 46))
                Text(running ? "Add to the queue" : "Drop to add").font(.title2.bold())
            }
            .foregroundStyle(.tint)
        }
        .padding(10)
        .allowsHitTesting(false)
    }
}

// MARK: - Sidebar

struct SidebarView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var runner: JobRunner

    var body: some View {
        List(selection: $state.selection) {
            ForEach(state.categories, id: \.name) { group in
                Section(group.name) {
                    ForEach(group.pipelines) { p in
                        PipelineRow(pipeline: p).tag(p.id as String?)
                    }
                }
            }
            if state.info != nil {
                Section("Advanced") {
                    Label("Single Model…", systemImage: "cpu").tag(AppState.singleID as String?)
                }
            }
        }
        .listStyle(.sidebar)
        .disabled(runner.isRunning)
        .overlay {
            if state.info == nil && state.loading { ProgressView("Loading pipelines…") }
        }
    }
}

struct PipelineRow: View {
    let pipeline: Pipeline
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol(pipeline.icon))
                .foregroundStyle(.tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(pipeline.name).lineLimit(1)
                Text(pipeline.steps.count == 1 ? "1 step" : "\(pipeline.steps.count) steps")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if pipeline.needsDownload {
                Image(systemName: "arrow.down.circle")
                    .foregroundStyle(.secondary)
                    .help("Downloads a model the first time it runs")
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Setup (choose files + method)

struct SetupView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            if let problem = state.envProblem { EnvBanner(message: problem) }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    DropZone()
                    if state.selection == AppState.singleID {
                        SingleModelView()
                    } else if let p = state.selectedPipeline {
                        PipelineDetail(pipeline: p)
                    }
                }
                .padding(24)
                .frame(maxWidth: 780, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            Divider()
            ActionBar(settings: settings)
        }
    }
}

struct EnvBanner: View {
    let message: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text(message)
                .font(.callout)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            SettingsLink { Text("Settings…") }
        }
        .padding(12)
        .background(Color.yellow.opacity(0.12))
    }
}

struct DropZone: View {
    @EnvironmentObject var state: AppState
    @State private var hover = false

    var body: some View {
        if state.files.isEmpty {
            Button { state.openPanel() } label: {
                VStack(spacing: 10) {
                    Image(systemName: "waveform.badge.plus")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(.tint)
                    Text("Drop audio here").font(.title3.weight(.semibold))
                    Text("or click to choose  ·  WAV, AIFF, FLAC, MP3, M4A  ·  folders work too")
                        .font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 170)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.accentColor.opacity(hover ? 0.09 : 0.04)))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.accentColor.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [7, 5]))
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hover = $0 }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(state.files.count == 1 ? "1 file" : "\(state.files.count) files").font(.headline)
                    Spacer()
                    Button("Add…") { state.openPanel() }
                    Button("Clear") { state.files.removeAll() }
                }
                VStack(spacing: 0) {
                    ForEach(state.files, id: \.self) { url in
                        FileRow(url: url, detail: state.fileDetails[url]) {
                            state.files.removeAll { $0 == url }
                        }
                        if url != state.files.last { Divider().padding(.leading, 40) }
                    }
                }
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(nsColor: .separatorColor)))
            }
        }
    }
}

struct FileRow: View {
    let url: URL
    let detail: String?
    let remove: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform").font(.title3).foregroundStyle(.tint).frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                Text(detail ?? (url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            Spacer()
            Button(action: remove) { Image(systemName: "xmark.circle.fill") }
                .buttonStyle(.plain)
                .foregroundStyle(.tertiary)
                .help("Remove")
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
    }
}

struct PipelineDetail: View {
    let pipeline: Pipeline
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: symbol(pipeline.icon))
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 12).fill(
                            LinearGradient(colors: [.accentColor, .accentColor.opacity(0.6)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(pipeline.name).font(.title2.weight(.bold))
                    if let c = pipeline.category {
                        Text(c.uppercased()).font(.caption.weight(.semibold)).tracking(0.6).foregroundStyle(.secondary)
                    }
                }
            }
            if let d = pipeline.description {
                Text(d).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(pipeline.steps.enumerated()), id: \.offset) { i, step in
                    StepPreviewRow(index: i, step: step, isLast: i == pipeline.steps.count - 1)
                }
            }
            .padding(.top, 4)
        }
    }
}

struct StepPreviewRow: View {
    let index: Int
    let step: PipelineStep
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(index + 1)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tint)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.accentColor.opacity(0.14)))
            VStack(alignment: .leading, spacing: 4) {
                Text(step.title).font(.body.weight(.medium))
                HStack(spacing: 6) {
                    Pill(text: step.inputName == "source" ? "your file" : "← \(step.inputName)",
                         color: step.inputName == "source" ? .secondary : .accentColor)
                    Text(step.model)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.middle)
                }
            }
            .padding(.top, 3)
            Spacer(minLength: 8)
            if step.downloaded == false {
                Label("Downloads on first run", systemImage: "arrow.down.circle")
                    .font(.caption).foregroundStyle(.orange).padding(.top, 5)
            }
        }
        .padding(.bottom, isLast ? 0 : 16)
        .background(alignment: .topLeading) {
            if !isLast {
                Rectangle()
                    .fill(Color.accentColor.opacity(0.25))
                    .frame(width: 2)
                    .padding(.top, 30)
                    .padding(.leading, 12)
            }
        }
    }
}

struct SingleModelView: View {
    @EnvironmentObject var state: AppState
    @State private var query = ""
    @State private var downloadedOnly = false

    var filtered: [CatalogModel] {
        state.catalog.filter { m in
            (!downloadedOnly || m.downloaded) &&
            (query.isEmpty || m.name.localizedCaseInsensitiveContains(query)
                || m.filename.localizedCaseInsensitiveContains(query)
                || m.stems.joined(separator: " ").localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: "cpu")
                    .font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Single Model").font(.title2.weight(.bold))
                    Text("ADVANCED").font(.caption.weight(.semibold)).tracking(0.6).foregroundStyle(.secondary)
                }
            }
            Text("Run any one model from the UVR / audio-separator catalog\(state.catalog.isEmpty ? "" : " (\(state.catalog.count) models)") on your file. Models download the first time you use them.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)

            HStack {
                TextField("Search: karaoke, reverb, drum, guitar, crowd…", text: $query)
                    .textFieldStyle(.roundedBorder)
                Toggle("Downloaded only", isOn: $downloadedOnly).toggleStyle(.checkbox)
            }
            if state.catalogLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Reading the model catalog…").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            } else if let e = state.catalogError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(e).foregroundStyle(.red).textSelection(.enabled)
                    Button("Try Again") { state.loadCatalog() }
                }
            } else {
                List(filtered, selection: $state.singleModel) { m in ModelRow(model: m) }
                    .listStyle(.bordered(alternatesRowBackgrounds: true))
                    .frame(height: 340)
            }
        }
        .onAppear { if state.catalog.isEmpty { state.loadCatalog() } }
    }
}

struct ModelRow: View {
    let model: CatalogModel
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.name.replacingOccurrences(of: "Roformer Model: ", with: "")).lineLimit(1)
                Text(model.filename).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if !model.stems.isEmpty {
                Text(model.stems.joined(separator: " / ")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Pill(text: model.arch, color: .secondary)
            Image(systemName: model.downloaded ? "checkmark.circle.fill" : "arrow.down.circle")
                .foregroundStyle(model.downloaded ? Color.green : Color.secondary)
                .help(model.downloaded ? "Downloaded" : "Downloads on first use")
        }
        .padding(.vertical, 2)
    }
}

struct ActionBar: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var settings: AppSettings

    var body: some View {
        HStack(spacing: 14) {
            Menu {
                Button("Next to each file  ›  Stems/UVR") { settings.useCustomOutput = false }
                Button("Choose Folder…") { state.chooseOutputFolder() }
            } label: {
                Label(outputLabel, systemImage: "folder")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("Where stems are written")

            Picker("Format", selection: $settings.format) {
                Text("WAV").tag("WAV")
                Text("FLAC").tag("FLAC")
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 110)

            Spacer()

            Button { state.startSplit() } label: {
                Label(state.files.count > 1 ? "Split \(state.files.count) Files" : "Split", systemImage: "scissors")
                    .frame(minWidth: 110)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!state.canStart)
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(.bar)
    }

    var outputLabel: String {
        settings.useCustomOutput && !settings.customOutputDir.isEmpty
            ? (settings.customOutputDir as NSString).abbreviatingWithTildeInPath
            : "Next to each file  ›  Stems/UVR"
    }
}

// MARK: - Running / results

struct RunView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var runner: JobRunner
    @ObservedObject var player: PreviewPlayer
    @State private var showLog = false

    var body: some View {
        VStack(spacing: 0) {
            RunHeader(runner: runner).padding(20)
            Divider()
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(runner.jobs) { job in
                        JobCard(job: job, live: job.state == .running ? runner.stepFraction : 0, player: player)
                    }
                }
                .padding(20)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            if showLog {
                Divider()
                LogView(lines: runner.log).frame(height: 190)
            }
            Divider()
            HStack(spacing: 10) {
                Toggle(isOn: $showLog) { Label("Log", systemImage: "terminal") }
                    .toggleStyle(.button)
                Spacer()
                if runner.isRunning {
                    Button(role: .destructive) { runner.cancel() } label: {
                        Label("Cancel", systemImage: "stop.fill")
                    }
                    .controlSize(.large)
                    .keyboardShortcut(".", modifiers: .command)
                } else {
                    Button { state.revealAll() } label: { Label("Show in Finder", systemImage: "folder") }
                        .controlSize(.large)
                    Button { player.stop(); runner.reset() } label: {
                        Label("Split More", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.return, modifiers: .command)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(.bar)
        }
    }
}

struct RunHeader: View {
    @ObservedObject var runner: JobRunner

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(headline).font(.title3.weight(.semibold))
                Spacer()
                if let start = runner.startedAt {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        let end = runner.isRunning ? ctx.date : (runner.endedAt ?? ctx.date)
                        Text(duration(end.timeIntervalSince(start)))
                            .monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            }
            ProgressView(value: runner.overallFraction)
                .tint(runner.wasCancelled ? .gray : .accentColor)
            Text(runner.statusLine.isEmpty ? " " : runner.statusLine)
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }

    var headline: String {
        switch runner.phase {
        case .running: return "Splitting with \(runner.title)…"
        case .finished: return runner.wasCancelled ? "Cancelled" : "Done: \(runner.title)"
        case .idle: return ""
        }
    }
}

struct JobCard: View {
    let job: FileJob
    let live: Double
    @ObservedObject var player: PreviewPlayer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "waveform").foregroundStyle(.tint)
                Text(job.url.lastPathComponent).font(.headline).lineLimit(1).truncationMode(.middle)
                Spacer()
                badge
            }
            if job.state == .queued {
                Text("Waiting in the queue").font(.callout).foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(job.steps) { s in StepRunRow(step: s, fraction: live) }
                }
            }
            if case .failed(let msg) = job.state {
                Text(msg).font(.callout).foregroundStyle(.red).textSelection(.enabled)
            }
            if !job.outputs.isEmpty {
                Divider()
                VStack(spacing: 1) {
                    ForEach(job.outputs) { o in OutputRow(file: o, player: player) }
                }
                Text("Tip: drag any stem straight into REAPER.")
                    .font(.caption).foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: .separatorColor)))
    }

    @ViewBuilder var badge: some View {
        switch job.state {
        case .queued: Pill(text: "QUEUED", color: .secondary)
        case .running: Pill(text: "RUNNING", color: .accentColor)
        case .done: Pill(text: "\(job.outputs.count) STEMS", color: .green)
        case .failed: Pill(text: "FAILED", color: .red)
        case .cancelled: Pill(text: "CANCELLED", color: .secondary)
        }
    }
}

struct StepRunRow: View {
    let step: StepStatus
    let fraction: Double

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            icon.frame(width: 18, height: 18)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(step.label).foregroundStyle(step.state == .pending ? .secondary : .primary)
                    if step.downloading && step.state == .running {
                        Pill(text: "DOWNLOADING MODEL", color: .orange)
                    }
                }
                if step.state == .running {
                    ProgressView(value: fraction).frame(maxWidth: 360)
                }
                if let n = step.note, step.state == .skipped || step.state == .failed {
                    Text(n).font(.caption).foregroundStyle(step.state == .failed ? Color.red : Color.secondary)
                        .textSelection(.enabled)
                }
            }
            Spacer()
            if let s = step.seconds {
                Text(duration(s)).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder var icon: some View {
        switch step.state {
        case .pending: Image(systemName: "circle").foregroundStyle(.tertiary)
        case .running: ProgressView().controlSize(.small)
        case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .skipped: Image(systemName: "arrow.turn.down.right").foregroundStyle(.secondary)
        case .failed: Image(systemName: "xmark.octagon.fill").foregroundStyle(.red)
        }
    }
}

struct OutputRow: View {
    let file: OutputFile
    @ObservedObject var player: PreviewPlayer
    @State private var hover = false

    var body: some View {
        HStack(spacing: 10) {
            Button { player.toggle(file.path) } label: {
                Image(systemName: player.playing == file.path ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .help(player.playing == file.path ? "Stop" : "Preview")

            Pill(text: file.stem.uppercased(), color: stemColor(file.stem))
                .frame(width: 104, alignment: .leading)
            Text(file.name)
                .font(.callout).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.middle)
            Spacer()
            Button { NSWorkspace.shared.activateFileViewerSelecting([file.url]) } label: {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless)
            .help("Show in Finder")
            .opacity(hover ? 1 : 0.4)
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.tertiary)
                .help("Drag into REAPER or Finder")
        }
        .padding(.vertical, 4).padding(.horizontal, 6)
        .background(RoundedRectangle(cornerRadius: 6).fill(hover ? Color.primary.opacity(0.05) : Color.clear))
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .onDrag { NSItemProvider(contentsOf: file.url) ?? NSItemProvider() }
    }
}

struct LogView: View {
    let lines: [JobRunner.LogLine]
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(lines) { l in
                        Text(l.text)
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(l.id)
                    }
                }
                .padding(10)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .onChange(of: lines.last?.id) { _, id in if let id { proxy.scrollTo(id, anchor: .bottom) } }
            .onAppear { if let id = lines.last?.id { proxy.scrollTo(id, anchor: .bottom) } }
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var settings: AppSettings

    var body: some View {
        Form {
            Section {
                HStack {
                    TextField("Interpreter", text: $settings.pythonPath)
                        .onSubmit { state.reload() }
                    Button("Choose…") {
                        if let p = pick(file: true) { settings.pythonPath = p; state.reload() }
                    }
                }
                EnvStatus()
            } header: {
                Text("Python")
            } footer: {
                Text("The Python that has audio-separator and demucs installed. Press Return after editing to re-check.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    TextField("Folder", text: $settings.modelDir)
                        .onSubmit { state.reload() }
                    Button("Choose…") {
                        if let p = pick(file: false) { settings.modelDir = p; state.reload() }
                    }
                    Button("Reveal") { NSWorkspace.shared.open(URL(fileURLWithPath: settings.modelDir)) }
                }
            } header: {
                Text("Models")
            } footer: {
                Text("Models download here the first time a pipeline needs them (roughly 60 MB to 900 MB each).")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                LabeledContent("Using", value: state.usingCustomPipelines ? "Your customized pipelines.json" : "Built-in pipelines")
                HStack {
                    Button("Customize Pipelines…") { state.customizePipelines() }
                    Button("Show File") { NSWorkspace.shared.activateFileViewerSelecting([AppPaths.userPipelines]) }
                        .disabled(!state.usingCustomPipelines)
                    Spacer()
                    Button("Restore Built-in") { state.resetPipelines() }
                        .disabled(!state.usingCustomPipelines)
                }
            } header: {
                Text("Pipelines")
            } footer: {
                Text("Pipelines are plain JSON: a list of steps, each running one model on a stem from an earlier step. After editing, use File › Reload Pipelines (⌘R).")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("When a split finishes") {
                Toggle("Play a sound", isOn: $settings.playSound)
                Toggle("Open the output folder", isOn: $settings.revealWhenDone)
            }
        }
        .formStyle(.grouped)
        .frame(width: 600)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func pick(file: Bool) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = file
        panel.canChooseDirectories = !file
        panel.canCreateDirectories = !file
        panel.showsHiddenFiles = file
        if file { panel.directoryURL = URL(fileURLWithPath: "/opt/homebrew/bin") }
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
}

struct EnvStatus: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        if state.loading {
            HStack { ProgressView().controlSize(.small); Text("Checking…").foregroundStyle(.secondary) }
        } else if let i = state.info {
            HStack(spacing: 14) {
                Text("Python \(i.python)").foregroundStyle(.secondary)
                check("audio-separator", i.has_separator)
                check("demucs", i.has_demucs)
                check("ffmpeg", i.has_ffmpeg)
            }
            .font(.callout)
        } else if let e = state.loadError {
            Text(e).font(.callout).foregroundStyle(.red).textSelection(.enabled)
        }
    }

    func check(_ name: String, _ ok: Bool) -> some View {
        Label(name, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
            .foregroundStyle(ok ? Color.green : Color.red)
    }
}
