import SwiftUI

enum PearlPalette {
    static let ink = Color(red: 0.06, green: 0.24, blue: 0.18)
    static let gradient = LinearGradient(
        stops: [
            .init(color: Color(red: 0.94, green: 1, blue: 0.96), location: 0),
            .init(color: Color(red: 0.71, green: 0.89, blue: 0.79), location: 0.55),
            .init(color: Color(red: 0.53, green: 0.77, blue: 0.65), location: 1)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct PearlButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(PearlPalette.ink)
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(PearlPalette.gradient, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.65)).allowsHitTesting(false) }
            .opacity(enabled ? (configuration.isPressed ? 0.77 : 1) : 0.48)
    }
}

struct ECGLessonCard: View {
    @Environment(\.scenePhase) private var phase
    @State private var deck = ArraySlice(ECGLessonCatalog.all.shuffled())
    @State private var paused = false

    var body: some View {
        if let lesson = deck.first {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Label("Enseñanza de ECG", systemImage: "book.closed")
                        .font(.subheadline.bold())
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        paused.toggle()
                    } label: {
                        Image(systemName: paused ? "play.fill" : "pause.fill")
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(paused ? "Reanudar lecciones" : "Pausar lecciones")
                }
                Link(destination: lesson.source) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lesson.title).font(.headline)
                        Text(lesson.text).font(.subheadline)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("Fuente · \(lesson.sourceTitle)").font(.footnote.weight(.semibold))
                            Image(systemName: "arrow.up.right").font(.caption2.bold()).accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Abre la publicación original")
            }
            .padding(15)
            .foregroundStyle(PearlPalette.ink)
            .background(PearlPalette.gradient, in: RoundedRectangle(cornerRadius: 17))
            .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(.white.opacity(0.7)).allowsHitTesting(false) }
            .task(id: paused || phase != .active) {
                guard !paused, phase == .active else { return }
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(5)) }
                    catch { return }
                    guard !Task.isCancelled else { return }
                    advance()
                }
            }
        }
    }

    private func advance() {
        if deck.count > 1 {
            deck = deck.dropFirst()
            return
        }
        let previous = deck.first?.title
        var next = ECGLessonCatalog.all.shuffled()
        if next.count > 1, next[0].title == previous { next.swapAt(0, 1) }
        deck = ArraySlice(next)
    }
}
