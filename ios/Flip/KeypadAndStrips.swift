import SwiftUI
import UIKit

/// The custom number pad (with the × 1,000 key) from the website.
struct KeypadView: View {
    @ObservedObject var m: FlipModel
    let haptic = UIImpactFeedbackGenerator(style: .light)
    let cols = Array(repeating: GridItem(.flexible(), spacing: 5), count: 3)
    let keys = ["7", "8", "9", "4", "5", "6", "1", "2", "3", "C", "0", "X"]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Typing: " + (fieldNames[m.editing ?? ""] ?? ""))
                .capsLabel()
                .padding(.horizontal, 4)
                .padding(.top, 2)
            HStack(spacing: 6) {
                Button { press("K") } label: {
                    Text("× 1,000 (K)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.goldSoft))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold, lineWidth: 1))
                }
                .buttonStyle(.plain)
                Button { m.closeKeypad() } label: {
                    Text("Done")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.vertical, 9)
                        .padding(.horizontal, 18)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.dark))
                }
                .buttonStyle(.plain)
            }
            LazyVGrid(columns: cols, spacing: 5) {
                ForEach(keys, id: \.self) { key in
                    Button { press(key) } label: {
                        keyLabel(key)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.keyBg))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(KeyPress())
                }
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
        .shadow(color: Theme.dark.opacity(0.25), radius: 15, x: 0, y: 8)
    }

    @ViewBuilder
    private func keyLabel(_ key: String) -> some View {
        switch key {
        case "C":
            Text("CLR").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.bad)
        case "X":
            Image(systemName: "delete.left").font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.ink2)
        default:
            Text(key).font(.system(size: 22, weight: .semibold)).foregroundStyle(Theme.ink)
        }
    }

    private func press(_ key: String) {
        haptic.impactOccurred()
        m.keypadPress(key)
    }
}

struct KeyPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The right-hand summary column. Tap a typed number to edit it, tap a result to see it big.
struct StripsColumn: View {
    @ObservedObject var m: FlipModel

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(Strips.forMode(m.mode).enumerated()), id: \.element.id) { index, s in
                let val = m.stripValue(s.key)
                Button { m.tapStrip(s.key) } label: {
                    VStack(spacing: 2) {
                        Text(s.label)
                            .font(.system(size: 10, weight: .bold))
                            .textCase(.uppercase)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Theme.ink2)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        Text(val ?? "—")
                            .font(.system(size: (val?.count ?? 0) > 5 ? 12 : 14, weight: val == nil ? .semibold : .heavy))
                            .monospacedDigit()
                            .foregroundStyle(color(for: s, hasValue: val != nil))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(m.active == s.key ? Theme.goldSoft : Theme.card)
                    .overlay(alignment: .leading) { Rectangle().fill(s.color).frame(width: 4) }
                    .overlay(alignment: .top) {
                        if index > 0 { Rectangle().fill(Theme.line).frame(height: 1) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxHeight: .infinity)
        .background(Theme.card.ignoresSafeArea())
        .overlay(alignment: .leading) { Rectangle().fill(Theme.line).frame(width: 1).ignoresSafeArea() }
    }

    private func color(for s: Strip, hasValue: Bool) -> Color {
        guard hasValue else { return Theme.ink3 }
        switch s.type {
        case .earn: return Theme.good
        case .spend: return Theme.bad
        case .info: return Theme.ink
        }
    }
}
