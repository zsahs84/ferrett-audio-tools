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
    if s.contains("reverb") && !s.contains("no") || s.contains("noise") || s.contains("crowd") && !s.contains("no") {
        return StudioTheme.silkscreenMuted
    }
    if s.contains("vocal") || s.contains("lead") || s.contains("backing") || s.contains("harmony") || s.contains("singer") {
        return Color(hex: 0xE87A90)
    }
    if ["drum", "kick", "snare", "tom", "hh", "hat", "ride", "crash"].contains(where: s.contains) {
        return StudioTheme.amberBright
    }
    if s.contains("bass") || s.contains("sub") { return StudioTheme.phosphorGreen }
    if s.contains("guitar") { return StudioTheme.brassMuted }
    if s.contains("piano") || s.contains("synth") { return Color(hex: 0xB892FF) }
    if s.contains("sax") || s.contains("wind") || s.contains("horn") || s.contains("brass") { return StudioTheme.amber }
    if s.contains("violin") || s.contains("string") { return Color(hex: 0x62C9D6) }
    if s.contains("instrumental") { return StudioTheme.amberDeep }
    return Color(hex: 0x62C9D6)
}

func duration(_ secs: Double) -> String {
    let s = Int(secs.rounded())
    return s >= 60 ? "\(s / 60)m \(s % 60)s" : "\(s)s"
}

struct Pill: View {
    let text: String
    var color: Color = StudioTheme.amber
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.16)))
            .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 0.75))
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
                .navigationSplitViewColumnWidth(min: 250, ideal: 280, max: 350)
        } detail: {
            VStack(spacing: 0) {
                StudioRackHeader(
                    isRunning: runner.isRunning,
                    pipelineCount: state.pipelines.count,
                    onOpenAudioToMidi: { state.openAudioToMidi() }
                )
                if let msg = state.bridgeStatus {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(msg)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(StudioTheme.amberBright)
                        Spacer()
                        Button("Dismiss") { state.bridgeStatus = nil }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(StudioTheme.silkscreenMuted)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 7)
                    .background(StudioTheme.lcdGlass)
                    .overlay(alignment: .bottom) { Rectangle().fill(StudioTheme.amberDeep.opacity(0.5)).frame(height: 1) }
                }
                Group {
                    if runner.phase == .idle {
                        SetupView(settings: state.settings)
                    } else {
                        RunView(runner: runner, player: state.player)
                    }
                }
                .frame(minWidth: 600, minHeight: 540)
            }
            .background(StudioTheme.chassisBg)
        }
        .preferredColorScheme(.dark)
        .tint(StudioTheme.amber)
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
        .navigationTitle("SAHS Studio · Stem Splitter")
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
            RoundedRectangle(cornerRadius: 16).fill(StudioTheme.amber.opacity(0.12))
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(StudioTheme.amberBright, style: StrokeStyle(lineWidth: 2.5, dash: [10, 6]))
            VStack(spacing: 10) {
                Image(systemName: "arrow.down.doc.fill").font(.system(size: 46))
                Text(running ? "ADD TO QUEUE" : "DROP AUDIO TO LOAD")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .tracking(1.2)
            }
            .foregroundStyle(StudioTheme.amberBright)
        }
        .padding(12)
        .allowsHitTesting(false)
    }
}

// MARK: - Sidebar

struct SidebarView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var runner: JobRunner

    var body: some View {
        List(selection: $state.selection) {
            if state.info != nil {
                Section("Studio Tools") {
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Custom Chain Builder").fontWeight(.semibold)
                            Text("\(state.customChainSteps.count) stage\(state.customChainSteps.count == 1 ? "" : "s") · Neural + DSP")
                                .font(.caption2).foregroundStyle(StudioTheme.silkscreenMuted)
                        }
                    } icon: {
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                            .foregroundStyle(StudioTheme.amberBright)
                    }
                    .tag(AppState.chainBuilderID as String?)

                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Single Model / DSP…").fontWeight(.medium)
                            Text("160+ UVR models & local DSP")
                                .font(.caption2).foregroundStyle(StudioTheme.silkscreenMuted)
                        }
                    } icon: {
                        Image(systemName: "cpu").foregroundStyle(StudioTheme.brassMuted)
                    }
                    .tag(AppState.singleID as String?)
                }
            }

            ForEach(state.categories, id: \.name) { group in
                Section(group.name) {
                    ForEach(group.pipelines) { p in
                        PipelineRow(pipeline: p).tag(p.id as String?)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(StudioTheme.panelFace)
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
                .foregroundStyle(StudioTheme.amber)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(pipeline.name)
                    .foregroundStyle(StudioTheme.silkscreen)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(pipeline.steps.count == 1 ? "1 STAGE" : "\(pipeline.steps.count) STAGES")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(StudioTheme.silkscreenMuted)
                    if pipeline.steps.contains(where: { $0.engine == "dsp_processor" }) {
                        Text("DSP")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(StudioTheme.phosphorGreen)
                    }
                }
            }
            Spacer(minLength: 4)
            if pipeline.needsDownload {
                Image(systemName: "arrow.down.circle")
                    .font(.caption)
                    .foregroundStyle(StudioTheme.silkscreenMuted)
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
                VStack(alignment: .leading, spacing: 22) {
                    DropZone()
                    if state.selection == AppState.chainBuilderID {
                        CustomChainView()
                    } else if state.selection == AppState.singleID {
                        SingleModelView()
                    } else if let p = state.selectedPipeline {
                        PipelineDetail(pipeline: p)
                    }
                }
                .padding(22)
                .frame(maxWidth: 820, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
            ActionBar(settings: settings)
        }
        .background(StudioTheme.chassisBg)
    }
}

struct EnvBanner: View {
    let message: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(StudioTheme.amberBright)
            Text(message)
                .font(.callout)
                .foregroundStyle(StudioTheme.silkscreen)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            SettingsLink { Text("Settings…") }
        }
        .padding(12)
        .background(StudioTheme.amberDeep.opacity(0.22))
        .overlay(alignment: .bottom) { Rectangle().fill(StudioTheme.amberDeep.opacity(0.6)).frame(height: 1) }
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
                        .font(.system(size: 38, weight: .light))
                        .foregroundStyle(StudioTheme.amberBright)
                    Text("DROP AUDIO FILES OR FOLDERS HERE")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(StudioTheme.silkscreen)
                    Text("Click to browse  ·  WAV, AIFF, FLAC, MP3, M4A  ·  or drop onto Dock icon")
                        .font(.callout).foregroundStyle(StudioTheme.silkscreenMuted)
                }
                .frame(maxWidth: .infinity, minHeight: 150)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(hover ? StudioTheme.panelBay : StudioTheme.lcdGlass)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(
                            hover ? StudioTheme.amberBright : StudioTheme.borderBevel,
                            style: StrokeStyle(lineWidth: 1.5, dash: [7, 5])
                        )
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hover = $0 }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(state.files.count == 1 ? "INPUT BAY · 1 FILE" : "INPUT BAY · \(state.files.count) FILES")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(StudioTheme.amberBright)
                    Spacer()
                    Button("Add…") { state.openPanel() }
                    Button("Clear") { state.files.removeAll() }
                }
                VStack(spacing: 0) {
                    ForEach(state.files, id: \.self) { url in
                        FileRow(url: url, detail: state.fileDetails[url]) {
                            state.files.removeAll { $0 == url }
                        }
                        if url != state.files.last {
                            Rectangle().fill(StudioTheme.borderHairline).frame(height: 1).padding(.leading, 40)
                        }
                    }
                }
                .background(RoundedRectangle(cornerRadius: 10).fill(StudioTheme.panelFace))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(StudioTheme.borderBevel))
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
            Image(systemName: "waveform").font(.title3).foregroundStyle(StudioTheme.amber).frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(url.lastPathComponent).foregroundStyle(StudioTheme.silkscreen).lineLimit(1).truncationMode(.middle)
                Text(detail ?? (url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(StudioTheme.silkscreenMuted)
                    .lineLimit(1).truncationMode(.middle)
            }
            Spacer()
            Button(action: remove) { Image(systemName: "xmark.circle.fill") }
                .buttonStyle(.plain)
                .foregroundStyle(StudioTheme.silkscreenMuted)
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
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(StudioTheme.lcdGlass)
                    .frame(width: 50, height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 10).fill(
                            LinearGradient(colors: [StudioTheme.amberBright, StudioTheme.amberDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(pipeline.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(StudioTheme.silkscreen)
                    if let c = pipeline.category {
                        Text(c.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .tracking(1.0)
                            .foregroundStyle(StudioTheme.amber)
                    }
                }
            }
            if let d = pipeline.description {
                Text(d)
                    .foregroundStyle(StudioTheme.silkscreenMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(pipeline.steps.enumerated()), id: \.offset) { i, step in
                    StepPreviewRow(index: i, step: step, isLast: i == pipeline.steps.count - 1)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 10).fill(StudioTheme.panelFace))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(StudioTheme.borderHairline))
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
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(StudioTheme.amberBright)
                .frame(width: 24, height: 24)
                .background(Circle().fill(StudioTheme.lcdGlass))
                .overlay(Circle().strokeBorder(StudioTheme.amberDeep, lineWidth: 1))
            VStack(alignment: .leading, spacing: 4) {
                Text(step.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(StudioTheme.silkscreen)
                HStack(spacing: 6) {
                    Pill(text: step.inputName == "source" ? "SOURCE MIX" : "← \(step.inputName.uppercased())",
                         color: step.inputName == "source" ? StudioTheme.silkscreenMuted : StudioTheme.amberBright)
                    if step.engine == "dsp_processor" {
                        Pill(text: "LOCAL DSP", color: StudioTheme.phosphorGreen)
                    } else if step.engine == "ensemble_preset" {
                        Pill(text: "ENSEMBLE", color: StudioTheme.brassMuted)
                    }
                    Text(step.model)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(StudioTheme.silkscreenMuted)
                        .lineLimit(1).truncationMode(.middle)
                }
            }
            .padding(.top, 2)
            Spacer(minLength: 8)
            if step.downloaded == false {
                Label("Downloads on first run", systemImage: "arrow.down.circle")
                    .font(.caption).foregroundStyle(StudioTheme.amber).padding(.top, 4)
            }
        }
        .padding(.bottom, isLast ? 0 : 14)
        .background(alignment: .topLeading) {
            if !isLast {
                Rectangle()
                    .fill(StudioTheme.borderBevel)
                    .frame(width: 1.5)
                    .padding(.top, 26)
                    .padding(.leading, 11.25)
            }
        }
    }
}

// MARK: - Custom Chain Builder

struct CustomChainView: View {
    @EnvironmentObject var state: AppState
    @State private var newModel: String = "BS-Roformer-SW.ckpt"
    @State private var newLabel: String = ""
    @State private var newInput: String = "source"
    @State private var saveName: String = ""
    @State private var showSaveSheet = false
    @State private var catalogQuery = ""

    private let quickModels: [(title: String, model: String, input: String, engine: String?)] = [
        ("BS-RoFormer SW (6-Stem)", "BS-Roformer-SW.ckpt", "source", nil),
        ("Mel-RoFormer Inst V1e+", "melband_roformer_inst_v1e_plus.ckpt", "source", nil),
        ("BS-RoFormer Vocals Resurrection", "bs_roformer_vocals_resurrection_unwa.ckpt", "source", nil),
        ("Mel-RoFormer Karaoke (Lead/Back)", "mel_band_roformer_karaoke_aufr33_viperx_sdr_10.1956.ckpt", "vocals", nil),
        ("BS-RoFormer Male/Female Chorus", "model_chorus_bs_roformer_ep_267_sdr_24.1275.ckpt", "vocals", nil),
        ("Mel-RoFormer De-Reverb", "dereverb_mel_band_roformer_anvuew_sdr_19.1729.ckpt", "vocals", nil),
        ("UVR De-Echo Normal", "UVR-De-Echo-Normal.pth", "noreverb", nil),
        ("17_HP-Wind_Inst (Sax/Woodwinds)", "17_HP-Wind_Inst-UVR.pth", "other", nil),
        ("MDX23C DrumSep (6-Piece Kit)", "MDX23C-DrumSep-aufr33-jarredou.ckpt", "drums", nil),
        ("DSP: 4-Role Synth Split", "dsp_synth_layers_4", "other", "dsp_processor"),
        ("DSP: 4-Voice NMF Synth Split", "dsp_synth_nmf_4", "other", "dsp_processor"),
        ("DSP: Violin/Strings vs Horns", "dsp_strings_vs_horns", "no woodwinds", "dsp_processor"),
        ("DSP: 3-Part Vocal Harmonies", "dsp_vocal_parts_3", "instrumental", "dsp_processor"),
        ("Ensemble: Instrumental Clean", "ensemble:instrumental_clean", "source", "ensemble_preset"),
    ]

    private let commonInputs = ["source", "vocals", "instrumental", "drums", "other", "noreverb", "no echo", "no woodwinds", "dry", "snare"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(StudioTheme.lcdGlass)
                    .frame(width: 50, height: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 10).fill(
                            LinearGradient(colors: [StudioTheme.amberBright, StudioTheme.amberDeep],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text("Custom Multi-Stage Chain Builder")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(StudioTheme.silkscreen)
                    Text("CHAIN NEURAL MODELS, ENSEMBLES & LOCAL DSP PROCESSORS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(StudioTheme.amber)
                }
                Spacer()
                Button {
                    showSaveSheet = true
                } label: {
                    Label("Save Recipe…", systemImage: "square.and.arrow.down")
                }
                .disabled(state.customChainSteps.isEmpty)
            }

            // Active chain stages
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("ACTIVE CHAIN (\(state.customChainSteps.count) STAGES)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(StudioTheme.amberBright)
                    Spacer()
                    if !state.customChainSteps.isEmpty {
                        Button("Clear Chain") { state.customChainSteps.removeAll() }
                            .font(.caption)
                    }
                }

                if state.customChainSteps.isEmpty {
                    Text("No stages yet. Click a Quick Stage below or pick any model from the catalog.")
                        .font(.callout)
                        .foregroundStyle(StudioTheme.silkscreenMuted)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(StudioTheme.lcdGlass))
                } else {
                    VStack(spacing: 6) {
                        ForEach(Array(state.customChainSteps.enumerated()), id: \.element.id) { idx, step in
                            HStack(spacing: 10) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(StudioTheme.amberBright)
                                    .frame(width: 24, height: 24)
                                    .background(Circle().fill(StudioTheme.lcdGlass))
                                    .overlay(Circle().strokeBorder(StudioTheme.amberDeep, lineWidth: 1))

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(step.label.isEmpty ? step.model : step.label)
                                        .font(.callout.weight(.semibold))
                                        .foregroundStyle(StudioTheme.silkscreen)
                                    Text(step.model)
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundStyle(StudioTheme.silkscreenMuted)
                                }

                                Spacer()

                                Picker("Input", selection: Binding(
                                    get: { state.customChainSteps[idx].input },
                                    set: { state.customChainSteps[idx].input = $0 }
                                )) {
                                    ForEach(commonInputs, id: \.self) { inp in
                                        Text(inp == "source" ? "← source" : "← \(inp)").tag(inp)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 145)

                                Button {
                                    if idx > 0 { state.customChainSteps.swapAt(idx, idx - 1) }
                                } label: { Image(systemName: "arrow.up") }
                                .buttonStyle(.borderless)
                                .disabled(idx == 0)

                                Button {
                                    if idx < state.customChainSteps.count - 1 { state.customChainSteps.swapAt(idx, idx + 1) }
                                } label: { Image(systemName: "arrow.down") }
                                .buttonStyle(.borderless)
                                .disabled(idx == state.customChainSteps.count - 1)

                                Button {
                                    state.customChainSteps.remove(at: idx)
                                } label: { Image(systemName: "trash").foregroundStyle(StudioTheme.padRed) }
                                .buttonStyle(.borderless)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(StudioTheme.panelBay))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(StudioTheme.borderHairline))
                        }
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 10).fill(StudioTheme.panelFace))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(StudioTheme.borderBevel))

            // Quick-add studio stages
            VStack(alignment: .leading, spacing: 8) {
                Text("QUICK-ADD STUDIO STAGES")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(StudioTheme.brassMuted)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 8)], spacing: 8) {
                    ForEach(quickModels, id: \.model) { item in
                        Button {
                            let defaultInput = state.customChainSteps.isEmpty ? "source" : item.input
                            state.customChainSteps.append(CustomChainStep(
                                label: item.title,
                                model: item.model,
                                input: defaultInput,
                                engine: item.engine
                            ))
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(item.engine == "dsp_processor" ? StudioTheme.phosphorGreen : StudioTheme.amber)
                                Text(item.title)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(StudioTheme.silkscreen)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 7).fill(StudioTheme.panelFace))
                            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(StudioTheme.borderHairline))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Custom manual model entry
            HStack(spacing: 8) {
                TextField("Any catalog model filename or dsp_* ID…", text: $newModel)
                    .textFieldStyle(.roundedBorder)
                Picker("Input", selection: $newInput) {
                    ForEach(commonInputs, id: \.self) { Text("← \($0)").tag($0) }
                }
                .labelsHidden()
                .frame(width: 140)
                Button("Add Stage") {
                    let m = newModel.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !m.isEmpty else { return }
                    let eng: String? = m.hasPrefix("dsp_") ? "dsp_processor" : (m.hasPrefix("ensemble:") ? "ensemble_preset" : nil)
                    state.customChainSteps.append(CustomChainStep(
                        label: newLabel.isEmpty ? m : newLabel,
                        model: m,
                        input: newInput,
                        engine: eng
                    ))
                    newLabel = ""
                }
            }
        }
        .sheet(isPresented: $showSaveSheet) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Save Custom Chain to Sidebar")
                    .font(.headline)
                TextField("Recipe Name (e.g. Jazz Horns + Synth Split)", text: $saveName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 340)
                HStack {
                    Spacer()
                    Button("Cancel") { showSaveSheet = false }
                    Button("Save") {
                        state.saveCustomChain(name: saveName)
                        saveName = ""
                        showSaveSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(saveName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(20)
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
                    .font(.system(size: 22, weight: .semibold)).foregroundStyle(StudioTheme.lcdGlass)
                    .frame(width: 50, height: 50)
                    .background(RoundedRectangle(cornerRadius: 10).fill(StudioTheme.brassMuted))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Single Model or DSP Processor").font(.title3.weight(.bold)).foregroundStyle(StudioTheme.silkscreen)
                    Text("FULL UVR + LOCAL DSP CATALOG").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(0.8).foregroundStyle(StudioTheme.amber)
                }
            }
            Text("Run any one model from the UVR / audio-separator catalog or built-in DSP splitters\(state.catalog.isEmpty ? "" : " (\(state.catalog.count) entries)") on your file.")
                .foregroundStyle(StudioTheme.silkscreenMuted).fixedSize(horizontal: false, vertical: true)

            HStack {
                TextField("Search: karaoke, reverb, drum, guitar, sax, synth, dsp…", text: $query)
                    .textFieldStyle(.roundedBorder)
                Toggle("Ready locally", isOn: $downloadedOnly).toggleStyle(.checkbox)
            }
            if state.catalogLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Reading the model catalog…").foregroundStyle(StudioTheme.silkscreenMuted)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            } else if let e = state.catalogError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(e).foregroundStyle(StudioTheme.padRed).textSelection(.enabled)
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
                Text(model.filename).font(.caption.monospaced()).foregroundStyle(StudioTheme.silkscreenMuted).lineLimit(1)
            }
            Spacer()
            if !model.stems.isEmpty {
                Text(model.stems.joined(separator: " / ")).font(.caption).foregroundStyle(StudioTheme.silkscreenMuted).lineLimit(1)
            }
            Pill(text: model.arch, color: model.engine == "dsp_processor" ? StudioTheme.phosphorGreen : StudioTheme.brassMuted)
            Image(systemName: model.downloaded ? "checkmark.circle.fill" : "arrow.down.circle")
                .foregroundStyle(model.downloaded ? StudioTheme.phosphorGreen : StudioTheme.silkscreenMuted)
                .help(model.downloaded ? "Ready locally" : "Downloads on first use")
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
                Label(state.files.count > 1 ? "Split \(state.files.count) Files" : "Split Audio", systemImage: "scissors")
                    .font(.system(size: 13, weight: .bold))
                    .frame(minWidth: 124)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!state.canStart)
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(StudioTheme.panelFace)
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
            Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(runner.jobs) { job in
                        JobCard(job: job, live: job.state == .running ? runner.stepFraction : 0, player: player)
                    }
                }
                .padding(20)
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity)
            }
            if showLog {
                Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
                LogView(lines: runner.log).frame(height: 190)
            }
            Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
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
                    if let firstOutDir = runner.jobs.compactMap(\.outputDir).first {
                        Button {
                            state.openAudioToMidi(importPath: firstOutDir, stemHint: "drums")
                        } label: {
                            Label("Send Stems → MIDI", systemImage: "pianokeys")
                        }
                        .controlSize(.large)
                        .help("Open this stems folder in Unit 02 (Audio-to-MIDI Studio)")
                    }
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
            .background(StudioTheme.panelFace)
        }
        .background(StudioTheme.chassisBg)
    }
}

struct RunHeader: View {
    @ObservedObject var runner: JobRunner

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(headline).font(.title3.weight(.semibold)).foregroundStyle(StudioTheme.silkscreen)
                Spacer()
                if let start = runner.startedAt {
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        let end = runner.isRunning ? ctx.date : (runner.endedAt ?? ctx.date)
                        Text(duration(end.timeIntervalSince(start)))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(StudioTheme.amberBright)
                    }
                }
            }
            ProgressView(value: runner.overallFraction)
                .tint(runner.wasCancelled ? StudioTheme.silkscreenMuted : StudioTheme.amberBright)
            Text(runner.statusLine.isEmpty ? " " : runner.statusLine)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(StudioTheme.silkscreenMuted)
                .lineLimit(1)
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
                Image(systemName: "waveform").foregroundStyle(StudioTheme.amber)
                Text(job.url.lastPathComponent).font(.headline).foregroundStyle(StudioTheme.silkscreen).lineLimit(1).truncationMode(.middle)
                Spacer()
                badge
            }
            if job.state == .queued {
                Text("Waiting in the queue").font(.callout).foregroundStyle(StudioTheme.silkscreenMuted)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(job.steps) { s in StepRunRow(step: s, fraction: live) }
                }
            }
            if case .failed(let msg) = job.state {
                Text(msg).font(.callout).foregroundStyle(StudioTheme.padRed).textSelection(.enabled)
            }
            if !job.outputs.isEmpty {
                Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
                VStack(spacing: 2) {
                    ForEach(job.outputs) { o in OutputRow(file: o, player: player) }
                }
                Text("Tip: drag any stem straight into REAPER, or click → MIDI to convert in Unit 02.")
                    .font(.caption).foregroundStyle(StudioTheme.silkscreenMuted)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(StudioTheme.panelFace))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(StudioTheme.borderBevel))
    }

    @ViewBuilder var badge: some View {
        switch job.state {
        case .queued: Pill(text: "QUEUED", color: StudioTheme.silkscreenMuted)
        case .running: Pill(text: "RUNNING", color: StudioTheme.amberBright)
        case .done: Pill(text: "\(job.outputs.count) STEMS", color: StudioTheme.phosphorGreen)
        case .failed: Pill(text: "FAILED", color: StudioTheme.padRed)
        case .cancelled: Pill(text: "CANCELLED", color: StudioTheme.silkscreenMuted)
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
                    Text(step.label).foregroundStyle(step.state == .pending ? StudioTheme.silkscreenMuted : StudioTheme.silkscreen)
                    if step.downloading && step.state == .running {
                        Pill(text: "DOWNLOADING MODEL", color: StudioTheme.amberBright)
                    }
                }
                if step.state == .running {
                    ProgressView(value: fraction).frame(maxWidth: 360).tint(StudioTheme.amberBright)
                }
                if let n = step.note, step.state == .skipped || step.state == .failed {
                    Text(n).font(.caption).foregroundStyle(step.state == .failed ? StudioTheme.padRed : StudioTheme.silkscreenMuted)
                        .textSelection(.enabled)
                }
            }
            Spacer()
            if let s = step.seconds {
                Text(duration(s)).font(.system(size: 11, design: .monospaced)).foregroundStyle(StudioTheme.silkscreenMuted)
            }
        }
    }

    @ViewBuilder var icon: some View {
        switch step.state {
        case .pending: Image(systemName: "circle").foregroundStyle(StudioTheme.borderBevel)
        case .running: ProgressView().controlSize(.small)
        case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(StudioTheme.phosphorGreen)
        case .skipped: Image(systemName: "arrow.turn.down.right").foregroundStyle(StudioTheme.silkscreenMuted)
        case .failed: Image(systemName: "xmark.octagon.fill").foregroundStyle(StudioTheme.padRed)
        }
    }
}

struct OutputRow: View {
    @EnvironmentObject var state: AppState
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
            .foregroundStyle(player.playing == file.path ? StudioTheme.phosphorGreen : StudioTheme.amber)
            .help(player.playing == file.path ? "Stop" : "Preview")

            Pill(text: file.stem.uppercased(), color: stemColor(file.stem))
                .frame(minWidth: 110, alignment: .leading)
            Text(file.name)
                .font(.callout).foregroundStyle(StudioTheme.silkscreenMuted)
                .lineLimit(1).truncationMode(.middle)
            Spacer()

            Button {
                state.openAudioToMidi(importPath: file.path, stemHint: file.stem)
            } label: {
                Text("→ MIDI")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(StudioTheme.amberBright)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 5).fill(StudioTheme.lcdGlass))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(StudioTheme.amberDeep, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Send this stem directly to Unit 02 (Audio-to-MIDI Studio)")

            Button { NSWorkspace.shared.activateFileViewerSelecting([file.url]) } label: {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless)
            .help("Show in Finder")
            .opacity(hover ? 1 : 0.45)

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(StudioTheme.silkscreenMuted.opacity(0.6))
                .help("Drag into REAPER or Finder")
        }
        .padding(.vertical, 5).padding(.horizontal, 6)
        .background(RoundedRectangle(cornerRadius: 6).fill(hover ? StudioTheme.panelBay : Color.clear))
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
                            .foregroundStyle(StudioTheme.silkscreenMuted)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(l.id)
                    }
                }
                .padding(10)
            }
            .background(StudioTheme.lcdGlass)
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
                Text("The Python that has audio-separator, demucs, and librosa installed. Press Return after editing to re-check.")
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
                HStack {
                    TextField("Audio-to-MIDI Folder", text: $settings.audioToMidiDir)
                    Button("Choose…") {
                        if let p = pick(file: false) { settings.audioToMidiDir = p }
                    }
                }
            } header: {
                Text("Unit 02 · Audio-to-MIDI Studio Bridge")
            } footer: {
                Text("Used by '→ MIDI' buttons to launch and send separated stems directly to Audio-to-MIDI Studio.")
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
                Text("Pipelines are plain JSON: a list of steps, each running one model, ensemble, or DSP processor. After editing, press ⌘R.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("When a split finishes") {
                Toggle("Play a sound", isOn: $settings.playSound)
                Toggle("Open the output folder", isOn: $settings.revealWhenDone)
            }
        }
        .formStyle(.grouped)
        .preferredColorScheme(.dark)
        .frame(width: 620)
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
            Text(e).font(.callout).foregroundStyle(StudioTheme.padRed).textSelection(.enabled)
        }
    }

    func check(_ name: String, _ ok: Bool) -> some View {
        Label(name, systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
            .foregroundStyle(ok ? StudioTheme.phosphorGreen : StudioTheme.padRed)
    }
}
