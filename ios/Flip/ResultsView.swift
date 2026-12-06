import SwiftUI

/// Everything shown under Calculate, per tab (the website's #results).
struct ResultsView: View {
    @ObservedObject var m: FlipModel

    let grid = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(spacing: 10) {
            switch m.result {
            case .flip(let r)?: flip(r)
            case .cost(let r)?: cost(r)
            case .sell(let r)?: sell(r)
            case .budget(let r)?: budget(r)
            case nil: EmptyView()
            }
        }
    }

    // MARK: Flip 70%

    @ViewBuilder
    private func flip(_ r: FlipResult) -> some View {
        if r.noOffer {
            VerdictBox(good: false, title: "Deal check", main: "Repairs are more than 70% of ARV",
                       sub: "There is no safe offer at these numbers. Lower the repairs or check the ARV.")
        } else if let diff = r.askDiff {
            let works = diff >= 0
            let main = works
                ? "Works — asking is \(fmt(diff)) under your max offer"
                : "Tough — asking is \(fmt(-diff)) over your max offer"
            let tail: String = works ? "" : " Negotiate down to \(fmt(r.maxOffer)) or less."
            let sub: String = "If you pay their \(fmt(r.ask)): profit \(fmtFull(r.askProfit)) (\(pct(r.askMargin ?? 0)) of sale, \(pct(r.askRoi ?? 0)) ROI).\(tail)"
            VerdictBox(good: works, title: "Deal check", main: main, sub: sub)
        }
        LazyVGrid(columns: grid, spacing: 10) {
            ResultItem(label: "Max Offer", value: fmt(r.maxOffer), tone: r.maxOffer > 0 ? .ink : .bad)
            ResultItem(label: "Profit at Max Offer", value: fmt(r.profit), tone: r.profit >= 0 ? .good : .bad)
            ResultItem(label: "Profit % of Sale", value: pct(r.margin), tone: r.margin >= 0 ? .good : .bad)
            ResultItem(label: "ROI", value: pct(r.roi), tone: r.roi >= 0 ? .good : .bad)
        }
    }

    // MARK: By House Price

    @ViewBuilder
    private func cost(_ r: CostResult) -> some View {
        let price = m.number("cost")
        ForEach(renoLevels) { level in
            if let c = calcCost(cost: price, renoPct: level.pct) {
                CostOption(name: level.name, c: c, selected: m.costReno == level.pct) {
                    m.setCostReno(level.pct)
                }
            }
        }
        let name = renoLevels.first(where: { $0.pct == m.costReno })?.name ?? ""
        Breakdown(title: "\(name) — how it adds up",
                  rows: [
                    .init(minus: false, label: "It needs to sell for", value: fmtFull(r.sellFor)),
                    .init(minus: true, label: "− Price of the house", value: fmtFull(price)),
                    .init(minus: true, label: "− Repairs & materials (\(pct(r.repairPctCost)) of price)", value: fmtFull(r.repairs)),
                    .init(minus: true, label: "− Closing costs (6% of sale)", value: fmtFull(r.closing)),
                    .init(minus: true, label: "− Holding costs (3% of sale)", value: fmtFull(r.holding)),
                  ],
                  totalLabel: "= Your profit (\(pct(r.margin)) of sale)",
                  totalValue: fmtFull(r.profit), totalTone: .good,
                  note: "This assumes the house price fits the 70% rule. If fixed-up homes nearby sell for less than \(fmtFull(r.sellFor)), the price is too high.")
    }

    // MARK: Sell Price

    private func sell(_ r: SellResult) -> some View {
        LazyVGrid(columns: grid, spacing: 10) {
            ResultItem(label: "Break Even", value: fmt(r.breakEven), tone: .ink)
            ResultItem(label: "Sell for 20%", value: fmt(r.sell20), tone: .ink)
            ResultItem(label: "Sell for 30%", value: fmt(r.sell30), tone: .gold)
            ResultItem(label: "Sell for 40%", value: fmt(r.sell40), tone: .good)
        }
    }

    // MARK: Repair Budget

    @ViewBuilder
    private func budget(_ r: BudgetResult) -> some View {
        let sale = m.number("salePrice")
        let buy = m.number("buyPrice")
        let ok = r.maxMat > 0
        if !ok {
            let outcome: String = r.profit >= 0 ? "make only \(fmtFull(r.profit))" : "lose \(fmtFull(-r.profit))"
            let subText: String = "Even with $0 in labor and materials you would \(outcome). You need a higher sale price, a lower purchase price, or a lower target."
            VerdictBox(good: false, title: "Budget check", main: "Not enough room for \(m.profitPct)% profit", sub: subText)
        }
        let base: [Breakdown.Row] = [
            .init(minus: false, label: "Sale price", value: fmtFull(sale)),
            .init(minus: true, label: "− What you paid", value: fmtFull(buy)),
            .init(minus: true, label: "− Closing costs (6% of sale)", value: fmtFull(r.closing)),
            .init(minus: true, label: "− Holding costs (3% of sale)", value: fmtFull(r.holding)),
        ]
        if ok {
            Breakdown(title: "How we got your budget",
                      rows: base + [.init(minus: true, label: "− Your profit (\(m.profitPct)%)", value: fmtFull(r.profit))],
                      totalLabel: "= You can spend on labor & materials",
                      totalValue: fmtFull(r.maxMat), totalTone: .good,
                      note: "Your profit is \(m.profitPct)% of the \(fmtFull(sale)) sale price.")
        } else {
            Breakdown(title: "How we got your budget", rows: base,
                      totalLabel: "= Left before any repairs",
                      totalValue: fmtFull(r.profit), totalTone: .bad, note: nil)
        }
    }
}

struct ResultItem: View {
    let label: String
    let value: String
    let tone: Tone
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).capsLabel(size: 11).lineLimit(1).minimumScaleFactor(0.8)
            Text(value)
                .font(.system(size: 26, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(tone.color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .cardStyle()
    }
}

struct VerdictBox: View {
    let good: Bool
    let title: String
    let main: String
    let sub: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).capsLabel(size: 11)
            Text((good ? "✓ " : "✗ ") + main)
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(good ? Theme.good : Theme.bad)
                .fixedSize(horizontal: false, vertical: true)
            if let sub {
                Text(sub)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 12).fill(good ? Theme.goodBg : Theme.badBg))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(good ? Theme.goodBorder : Theme.badBorder, lineWidth: 1))
    }
}

struct CostOption: View {
    let name: String
    let c: CostResult
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(name).font(.system(size: 15, weight: .heavy)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text("repairs \(pct(c.repairPctCost)) of price")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                }
                HStack(alignment: .top, spacing: 6) {
                    cell("Repairs", fmt(c.repairs), Theme.ink)
                    cell("Sell for", fmt(c.sellFor), Theme.ink)
                    cell("Profit", fmt(c.profit), Theme.good)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(selected ? Theme.selectedCard : Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Theme.gold : Theme.line, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? Theme.goldSoft : .clear, lineWidth: 2).padding(-2))
        }
        .buttonStyle(.plain)
    }

    private func cell(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).capsLabel(size: 11)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Step-by-step "how it adds up" box.
struct Breakdown: View {
    struct Row: Identifiable {
        let minus: Bool
        let label: String
        let value: String
        var id: String { label }
    }

    let title: String
    let rows: [Row]
    let totalLabel: String
    let totalValue: String
    let totalTone: Tone
    let note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).capsLabel(size: 11).padding(.bottom, 8)
            ForEach(rows) { row in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(row.label).font(.system(size: 15)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Text(row.value)
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(row.minus ? Theme.bad : Theme.ink)
                        .lineLimit(1)
                        .layoutPriority(1)
                }
                .padding(.vertical, 5)
            }
            Rectangle().fill(Theme.ink).frame(height: 2).padding(.top, 4)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(totalLabel).font(.system(size: 17, weight: .heavy)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Text(totalValue)
                    .font(.system(size: 17, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(totalTone.color)
                    .lineLimit(1)
                    .layoutPriority(1)
            }
            .padding(.top, 8)
            if let note {
                Text(note)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink2)
                    .lineSpacing(2)
                    .padding(.top, 8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .cardStyle()
    }
}
