import ScreenHelperCore
import SwiftUI

/// One overlay. `screenDisplayIDs` are this screen's own display ID plus any mirror members.
struct OverlayView: View {
    let screenDisplayIDs: [UInt32]
    @ObservedObject var state: FixerState

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.8)
                ScrollView(.vertical) {
                    card.frame(maxWidth: min(900, geo.size.width * 0.9))
                        .frame(minHeight: geo.size.height, alignment: .center)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var screenDisplays: [DisplayInfo] {
        screenDisplayIDs.compactMap { state.model.display(forID: $0) }
    }

    private var card: some View {
        let model = state.model
        let mine = screenDisplays
        let letters = mine.map { String($0.letter) }.joined(separator: " + ")
        return VStack(spacing: 16) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 4) {
                    Text(letters + (mine.count > 1 ? " (mirrored)" : ""))
                        .font(.system(size: 180, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                    Text("This screen: \(mine.first?.name ?? "Unknown")")
                        .font(.title2)
                }
                .frame(maxWidth: .infinity)
                Button {
                    state.send(.close)
                } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 28))
                }
                .buttonStyle(.plain)
                .help("Close (Esc)")
            }

            VStack(spacing: 8) {
                ForEach(model.displays, id: \.persistentKey) { display in
                    row(display, model: model)
                }
            }

            if let text = model.banner.text {
                Text(text)
                    .font(.headline)
                    .foregroundColor(model.banner.isError ? .red : .primary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 12) {
                Button("Apply (Return)") { state.send(.apply) }
                    .buttonStyle(.borderedProminent)
                Button("Close (Esc)") { state.send(.close) }
            }
            .controlSize(.large)

            Text("↑↓ or A–Z: choose screen · M/1, 2, 3… or ←→: set its role · Return: apply · Esc or ⌃⌥⌘D: close")
                .font(.footnote)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(nsColor: .windowBackgroundColor)))
        .padding(.vertical, 24)
    }

    private func row(_ display: DisplayInfo, model: FixerModel) -> some View {
        let highlighted = display.persistentKey == model.highlightKey
        let role = model.role(forKey: display.persistentKey)
        return HStack(spacing: 12) {
            Text(String(display.letter))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.accentColor))
            VStack(alignment: .leading, spacing: 2) {
                Text(display.name).font(.headline)
                let status = model.statusLine(for: display)
                if !status.isEmpty {
                    Text(status).font(.subheadline).foregroundColor(.secondary)
                }
            }
            Spacer(minLength: 8)
            HStack(spacing: 0) {
                ForEach(1...max(model.displays.count, 1), id: \.self) { n in
                    Button {
                        state.send(.highlightLetter(display.letter))
                        state.send(.setRole(n))
                    } label: {
                        Text(FixerModel.roleLabel(n))
                            .frame(minWidth: 44, minHeight: 30)
                            .background(n == role ? Color.accentColor : Color.gray.opacity(0.2))
                            .foregroundColor(n == role ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.1)))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor, lineWidth: highlighted ? 3 : 0))
        .contentShape(Rectangle())
        .onTapGesture { state.send(.highlightLetter(display.letter)) }
    }
}
