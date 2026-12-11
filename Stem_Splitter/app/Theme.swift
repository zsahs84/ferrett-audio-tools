import SwiftUI

/// Shared "SAHS STUDIO RACK" Vintage Analog Hardware palette.
/// Mirrors `drum-to-midi/frontend/src/style.css` so Stem Splitter (Unit 01)
/// and Audio-to-MIDI Studio (Unit 02) look and feel like sibling rack units.
enum StudioTheme {
    static let chassisBg       = Color(hex: 0x11100E)
    static let panelFace       = Color(hex: 0x1B1A17)
    static let panelBay        = Color(hex: 0x23211D)
    static let lcdGlass        = Color(hex: 0x0C0C0A)
    static let borderHairline  = Color(hex: 0x322F29)
    static let borderBevel     = Color(hex: 0x4A453C)
    static let silkscreen      = Color(hex: 0xEDE7DB)
    static let silkscreenMuted = Color(hex: 0xA69D8E)

    static let amber           = Color(hex: 0xF09A36)
    static let amberBright     = Color(hex: 0xFFB85C)
    static let amberDeep       = Color(hex: 0xC46E1A)
    static let phosphorGreen   = Color(hex: 0x5BD68A)
    static let phosphorDim     = Color(hex: 0x1D4D31)
    static let padRed          = Color(hex: 0xDF5444)
    static let brassMuted      = Color(hex: 0xC4974C)

    static let walnutDark      = Color(hex: 0x2E1F14)
    static let walnutMid       = Color(hex: 0x4F3420)
    static let walnutDeep      = Color(hex: 0x1F140C)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Perforated hardware speaker / acoustic vent grille motif.
struct SpeakerGrille: View {
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 5
            let radius: CGFloat = 1.15
            var y: CGFloat = 3
            while y < size.height - 2 {
                var x: CGFloat = 3
                while x < size.width - 2 {
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0x3A352E)))
                    x += step
                }
                y += step
            }
        }
        .frame(width: 42, height: 28)
        .background(RoundedRectangle(cornerRadius: 4).fill(StudioTheme.lcdGlass))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(StudioTheme.borderHairline, lineWidth: 1))
    }
}

/// Top hardware rack header shared across Unit 01 (Stem Splitter) & Unit 02 (Audio-to-MIDI).
struct StudioRackHeader: View {
    let isRunning: Bool
    let pipelineCount: Int
    let onOpenAudioToMidi: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            // Walnut side accent bar
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(
                    colors: [StudioTheme.walnutDark, StudioTheme.walnutMid, StudioTheme.walnutDeep],
                    startPoint: .top, endPoint: .bottom
                ))
                .frame(width: 6, height: 34)

            SpeakerGrille()

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("SAHS STUDIO RACK")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(StudioTheme.amberBright)
                    Text("·")
                        .foregroundStyle(StudioTheme.borderBevel)
                    Text("UNIT 01")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(StudioTheme.silkscreenMuted)
                }
                Text("STEM SPLITTER")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(StudioTheme.silkscreen)
            }

            Spacer()

            // LCD telemetry readout
            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isRunning ? StudioTheme.amberBright : StudioTheme.phosphorGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: (isRunning ? StudioTheme.amberBright : StudioTheme.phosphorGreen).opacity(0.75), radius: 4)
                    Text(isRunning ? "PROCESSING" : "READY")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(isRunning ? StudioTheme.amberBright : StudioTheme.phosphorGreen)
                }
                Text("|")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(StudioTheme.borderBevel)
                Text("\(pipelineCount) RECIPES")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(StudioTheme.silkscreenMuted)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 6).fill(StudioTheme.lcdGlass))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(StudioTheme.borderBevel, lineWidth: 1))

            Button(action: onOpenAudioToMidi) {
                HStack(spacing: 6) {
                    Image(systemName: "pianokeys")
                        .font(.system(size: 11, weight: .semibold))
                    Text("UNIT 02 · AUDIO-TO-MIDI")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(StudioTheme.amberBright)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 6).fill(StudioTheme.panelBay))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(StudioTheme.amberDeep.opacity(0.8), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Open Audio-to-MIDI Studio (Unit 02)")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(StudioTheme.panelFace)
        .overlay(alignment: .bottom) {
            Rectangle().fill(StudioTheme.borderHairline).frame(height: 1)
        }
    }
}
