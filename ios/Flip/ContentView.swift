import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var m = FlipModel()
    @State private var showSaved = false
    @State private var showNamePrompt = false
    @State private var dealName = ""
    @State private var justSaved = false

    var body: some View {
        HStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        header
                        tabs.padding(.top, 14)
                        intro.padding(.top, 10)
                        heroView.padding(.top, 18)
                        fields.padding(.top, 16)
                        calcButton.padding(.top, 12)
                        if m.showsResults {
                            ResultsView(m: m).padding(.top, 14)
                            saveButton.padding(.top, 10)
                        }
                        if let info = m.info {
                            InfoPanel(title: info.title, text: info.text).padding(.top, 14)
                        }
                    }
                    .padding(.leading, 20)
                    .padding(.trailing, 14)
                    .padding(.bottom, 24)
                }
                .onChange(of: m.editing) { _, field in
                    if let field {
                        withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(field, anchor: .center) }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    if m.editing != nil {
                        KeypadView(m: m)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 4)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            StripsColumn(m: m)
                .frame(width: 76)
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(.easeOut(duration: 0.2), value: m.editing)
        .sheet(isPresented: $showSaved) {
            SavedDealsView(m: m, isPresented: $showSaved)
        }
        .alert("Name this Deal", isPresented: $showNamePrompt) {
            TextField("e.g. Oak St House, Deal #1...", text: $dealName)
            Button("Cancel", role: .cancel) { }
            Button("Save") { confirmSave() }
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Lumila Holdings")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.ink2)
                (Text("Flip").foregroundColor(Theme.ink) + Text("Calc").foregroundColor(Theme.gold))
                    .font(.system(size: 24, weight: .heavy))
            }
            Spacer()
            HStack(spacing: 6) {
                if m.showsReset {
                    PillButton(title: "Reset") { m.reset() }
                }
                PillButton(title: "Saved") { showSaved = true }
            }
        }
        .padding(.top, 20)
    }

    private var tabs: some View {
        HStack(spacing: 6) {
            ForEach(Mode.allCases) { mode in
                let on = m.mode == mode
                Button {
                    if mode != m.mode { m.switchMode(mode) }
                } label: {
                    Text(mode.title)
                        .font(.system(size: 12, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(on ? Color.white : Theme.ink2)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 3)
                        .background(RoundedRectangle(cornerRadius: 12).fill(on ? Theme.dark : Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Theme.dark : Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var intro: some View {
        let i = m.mode.intro
        return (Text(i.question).bold().foregroundColor(Theme.ink) + Text(" " + i.rest).foregroundColor(Theme.ink2))
            .font(.system(size: 15))
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var heroView: some View {
        let h = m.hero(m.active)
        return VStack(alignment: .leading, spacing: 2) {
            Text(h.label).capsLabel()
            Text(h.isPct ? pct(h.value) : fmt(h.value))
                .font(.system(size: 60, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(h.tone.color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(h.isPct || h.value == 0 ? " " : fmtFull(h.value))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.ink2)
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 0) {
        switch m.mode {
        case .flip:
            FieldRow(m: m, key: "arv", label: "After Repair Value")
            FieldRow(m: m, key: "askingPrice", label: "Asking Price — what they want", optional: true)
            VStack(alignment: .leading, spacing: 8) {
                Text("Renovation Type").capsLabel()
                HStack(spacing: 6) {
                    ForEach(renoLevels) { level in
                        RenoButton(name: level.name, hint: level.flipHint, selected: m.reno == level.pct) {
                            m.pickReno(level)
                        }
                    }
                }
                if let ri = m.renoInfo {
                    Text(ri).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 12)
            FieldRow(m: m, key: "repairs", label: "Repairs — estimated cost")
        case .cost:
            FieldRow(m: m, key: "cost", label: "Price of the house — what I pay")
            VStack(alignment: .leading, spacing: 8) {
                Text("How much damage?").capsLabel()
                HStack(spacing: 6) {
                    ForEach(renoLevels) { level in
                        RenoButton(name: level.name, hint: level.costHint, selected: m.costReno == level.pct) {
                            m.setCostReno(level.pct)
                        }
                    }
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 4)
        case .sell:
            FieldRow(m: m, key: "buyPrice", label: "I Paid")
            FieldRow(m: m, key: "materials", label: "Labor & Materials")
        case .budget:
            FieldRow(m: m, key: "buyPrice", label: "I Paid")
            FieldRow(m: m, key: "salePrice", label: "I Can Sell For — after repairs")
            ProfitSlider(m: m).padding(.top, 6)
        }
        }
    }

    private var calcButton: some View {
        Button {
            m.calculate()
        } label: {
            Text(m.calcButtonTitle)
                .font(.system(size: 16, weight: .bold))
                .tracking(1.3)
                .textCase(.uppercase)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.dark))
        }
        .buttonStyle(PressScale())
        .modifier(Shake(animatableData: CGFloat(m.shakeCount)))
        .animation(.linear(duration: 0.4), value: m.shakeCount)
    }

    private var saveButton: some View {
        Button {
            dealName = ""
            showNamePrompt = true
        } label: {
            Text(justSaved ? "✓  Deal Saved!" : "Save this Deal")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private func confirmSave() {
        guard m.saveDeal(named: dealName) else { return }
        justSaved = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { justSaved = false }
    }
}

// MARK: - Small views

struct PillButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .padding(.vertical, 7)
                .padding(.horizontal, 12)
                .background(Capsule().fill(Theme.card))
                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct FieldRow: View {
    @ObservedObject var m: FlipModel
    let key: String
    let label: String
    var optional = false

    var body: some View {
        let n = m.number(key)
        let selected = (m.editing ?? m.active) == key
        Button {
            m.openKeypad(key)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).capsLabel()
                Group {
                    if n != 0 {
                        Text(fmtFull(n))
                            .font(.system(size: 24, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.ink)
                    } else {
                        Text(optional ? "tap to enter (optional)" : "tap to enter")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.ink3)
                    }
                }
                .frame(minHeight: 30, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .cardStyle(selected: selected)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .id(key)
        .padding(.bottom, 8)
    }
}

struct RenoButton: View {
    let name: String
    let hint: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(name).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
                Text(hint).font(.system(size: 11)).foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 12).fill(selected ? Theme.goldSoft : Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Theme.gold : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct ProfitSlider: View {
    @ObservedObject var m: FlipModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Target Profit").capsLabel()
                Spacer()
                Text("\(m.profitPct)%")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Theme.ink)
            }
            Slider(value: Binding(get: { Double(m.profitPct) },
                                  set: { m.setProfitPct(Int($0.rounded())) }),
                   in: 5...40, step: 1)
                .tint(Theme.gold)
            Text("Profit as a % of the sale price")
                .font(.system(size: 12))
                .foregroundStyle(Theme.ink2)
        }
        .padding(12)
        .cardStyle()
    }
}

struct InfoPanel: View {
    let title: String
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .tracking(0.5)
                .textCase(.uppercase)
                .foregroundStyle(Theme.gold)
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(Theme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .cardStyle()
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Side-to-side shake when Calculate is tapped with nothing to calculate.
struct Shake: GeometryEffect {
    var amount: CGFloat = 6
    var shakes: CGFloat = 2
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakes * 2), y: 0))
    }
}

#Preview {
    ContentView()
}
