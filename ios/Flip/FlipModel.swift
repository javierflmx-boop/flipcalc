import Foundation
import SwiftUI

struct Hero {
    let label: String
    let value: Double
    let tone: Tone
    var isPct: Bool = false
}

struct SavedDeal: Codable, Identifiable {
    var id = UUID()
    let name: String
    let mode: Mode
    let ts: Date
    let arv: String
    let repairs: String
    let askingPrice: String
    let buyPrice: String
    let materials: String
    let salePrice: String
    let profitPct: Int
    let cost: String
    let costReno: Double
    let headline: Double
    let headlineLabel: String
    let profit: Double?
}

/// All of Flip's screen state and actions, ported from the website's script.
final class FlipModel: ObservableObject {
    @Published var mode: Mode = .flip
    @Published var active: String = "arv"          // what the big number shows
    @Published var editing: String? = nil          // which field the keypad types into
    @Published var values: [String: String] = [:]  // typed numbers, as digit strings
    @Published var profitPct: Int = 15
    @Published var costReno: Double = 0.175
    @Published var reno: Double? = nil
    @Published var renoInfo: String? = nil
    @Published var result: CalcResult? = nil
    @Published var hasCalculated = false
    @Published var shakeCount = 0
    @Published var savedDeals: [SavedDeal] = []
    private var repairsFromReno = false

    private let storageKey = "flipcalc_history"

    init() { loadSaved() }

    // MARK: Reading values

    func text(_ key: String) -> String { values[key] ?? "" }
    func number(_ key: String) -> Double { num(text(key)) }

    var calcButtonTitle: String { hasCalculated ? "Recalculate" : "Calculate" }
    var showsReset: Bool { result != nil || mode.inputs.contains { !text($0).isEmpty } }
    var showsResults: Bool { result != nil && hasCalculated }

    func stripValue(_ key: String) -> String? {
        if mode.inputs.contains(key) {
            let v = number(key)
            return v != 0 ? fmt(v) : nil
        }
        guard let r = result, let v = r.value(key) else { return nil }
        if key == "roi" || key == "margin" { return pct(v) }
        return fmt(v)
    }

    func hero(_ key: String) -> Hero {
        let hasResult = result != nil
        func rv(_ k: String) -> Double { result?.value(k) ?? 0 }
        func good(_ v: Double) -> Tone { hasResult ? (v >= 0 ? .good : .bad) : .ink }
        switch key {
        case "arv": return Hero(label: "After Repair Value", value: number("arv"), tone: .ink)
        case "askingPrice": return Hero(label: "Asking Price", value: number("askingPrice"), tone: .ink)
        case "repairs":
            return mode == .cost
                ? Hero(label: "Repairs & Materials Budget", value: rv("repairs"), tone: .ink)
                : Hero(label: "Repair Cost", value: number("repairs"), tone: .ink)
        case "maxOffer": return Hero(label: "Max Offer — 70% Rule", value: rv("maxOffer"), tone: hasResult && rv("maxOffer") <= 0 ? .bad : .ink)
        case "spread": return Hero(label: "Gross Spread", value: rv("spread"), tone: .ink)
        case "closing": return Hero(label: "Closing Costs (6%)", value: rv("closing"), tone: .bad)
        case "holding": return Hero(label: "Holding Costs (3%)", value: rv("holding"), tone: .bad)
        case "profit": return Hero(label: mode == .flip ? "Profit at Max Offer" : "Your Profit", value: rv("profit"), tone: good(rv("profit")))
        case "roi": return Hero(label: "Return on Investment", value: rv("roi"), tone: good(rv("roi")), isPct: true)
        case "margin": return Hero(label: "Profit % of Sale Price", value: rv("margin"), tone: good(rv("margin")), isPct: true)
        case "buyPrice": return Hero(label: "Purchase Price", value: number("buyPrice"), tone: .ink)
        case "materials": return Hero(label: "Labor & Materials", value: number("materials"), tone: .ink)
        case "breakEven": return Hero(label: "Break-Even Sale", value: rv("breakEven"), tone: .ink)
        case "sell20": return Hero(label: "Sale at 20% Profit", value: rv("sell20"), tone: .ink)
        case "sell30": return Hero(label: "Sale at 30% Profit", value: rv("sell30"), tone: .gold)
        case "sell40": return Hero(label: "Sale at 40% Profit", value: rv("sell40"), tone: .good)
        case "cost": return Hero(label: "Price of the House", value: number("cost"), tone: .ink)
        case "sellFor": return Hero(label: "It Needs to Sell For", value: rv("sellFor"), tone: .ink)
        case "salePrice": return Hero(label: "Target Sale Price", value: number("salePrice"), tone: .ink)
        case "maxMat": return Hero(label: "Labor & Materials Budget", value: rv("maxMat"), tone: good(rv("maxMat")))
        default: return hero(mode.inputs[0])
        }
    }

    var info: (title: String, text: String)? {
        var key = active
        if mode == .budget && (active == "profit" || active == "spread") { key = active + "_b" }
        else if mode == .cost && active == "repairs" { key = "repairs_c" }
        return infoTexts[key]
    }

    // MARK: Actions

    func liveCalc() {
        switch mode {
        case .flip: result = calcFlip(arv: number("arv"), repairs: number("repairs"), ask: number("askingPrice")).map { .flip($0) }
        case .cost: result = calcCost(cost: number("cost"), renoPct: costReno).map { .cost($0) }
        case .sell: result = calcSell(buy: number("buyPrice"), materials: number("materials")).map { .sell($0) }
        case .budget: result = calcBudget(buy: number("buyPrice"), sale: number("salePrice"), pct: Double(profitPct)).map { .budget($0) }
        }
        if result == nil { hasCalculated = false }
    }

    private func whole(_ v: Double) -> String { String(Int(jsRound(v))) }

    func switchMode(_ newMode: Mode) {
        let prev = mode
        let r = result

        // Carry numbers between tabs
        if prev == .flip && newMode != .flip {
            if let mo = r?.value("maxOffer"), mo > 0 { values["buyPrice"] = whole(mo) }
            if newMode == .sell && !text("repairs").isEmpty { values["materials"] = text("repairs") }
            if newMode == .budget && !text("arv").isEmpty { values["salePrice"] = text("arv") }
        }
        if prev == .flip && newMode == .cost, let mo = r?.value("maxOffer"), mo > 0 { values["cost"] = whole(mo) }
        if prev == .cost, case .cost(let c)? = r {
            if newMode == .flip {
                values["arv"] = whole(c.sellFor)
                values["repairs"] = whole(c.repairs)
                repairsFromReno = false
            } else {
                values["buyPrice"] = text("cost")
                if newMode == .sell { values["materials"] = whole(c.repairs) }
                if newMode == .budget { values["salePrice"] = whole(c.sellFor) }
            }
        }
        if newMode == .flip {
            if prev == .budget && !text("salePrice").isEmpty { values["arv"] = text("salePrice") }
            if prev == .sell && !text("materials").isEmpty { values["repairs"] = text("materials"); repairsFromReno = false }
        }

        mode = newMode
        result = nil
        hasCalculated = false
        active = newMode.inputs[0]
        editing = nil
        liveCalc()
    }

    func openKeypad(_ field: String) {
        editing = field
        active = field
    }

    func closeKeypad() { editing = nil }

    func tapStrip(_ key: String) {
        if mode.inputs.contains(key) { openKeypad(key) }
        else { active = key; closeKeypad() }
    }

    func keypadPress(_ key: String) {
        guard let field = editing else { return }
        let cur = text(field)
        switch key {
        case "X": setField(field, String(cur.dropLast())); return
        case "C": setField(field, ""); return
        case "K":
            let n = num(cur)
            if n > 0 && n < 1e6 { setField(field, String(Int(n * 1000))) }
            return
        default: break
        }
        if cur.count >= 9 { return }
        if cur.isEmpty && key == "0" { return }
        setField(field, cur + key)
    }

    func setField(_ field: String, _ val: String) {
        values[field] = val
        if field == "repairs" { repairsFromReno = false }
        if field == "arv", let r = reno, repairsFromReno {
            values["repairs"] = num(val) != 0 ? whole(num(val) * r) : ""
        }
        liveCalc()
    }

    func pickReno(_ level: RenoLevel) {
        let a = number("arv")
        reno = level.pct
        repairsFromReno = true
        values["repairs"] = a > 0 ? whole(a * level.pct) : ""
        active = a > 0 ? "repairs" : "arv"
        renoInfo = level.longName + (a > 0 ? "" : ". Enter the ARV and repairs fill in.")
        liveCalc()
    }

    func setCostReno(_ p: Double) {
        costReno = p
        liveCalc()
    }

    func setProfitPct(_ p: Int) {
        profitPct = p
        liveCalc()
    }

    func calculate() {
        liveCalc()
        guard result != nil else { shakeCount += 1; return }
        hasCalculated = true
        active = mode.resultKey
        closeKeypad()
    }

    private func clearReno() {
        reno = nil
        repairsFromReno = false
        renoInfo = nil
    }

    func reset() {
        for k in ["arv", "repairs", "askingPrice", "buyPrice", "materials", "salePrice", "cost"] { values[k] = "" }
        result = nil
        hasCalculated = false
        active = mode.inputs[0]
        clearReno()
        closeKeypad()
    }

    // MARK: Saved deals (kept on the phone)

    private func loadSaved() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let list = try? JSONDecoder().decode([SavedDeal].self, from: data) else { return }
        savedDeals = list
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(savedDeals) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    @discardableResult
    func saveDeal(named raw: String) -> Bool {
        let name = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        guard !name.isEmpty, let r = result else { return false }
        let headline = r.value(mode.resultKey) ?? 0
        let label: String
        switch mode {
        case .flip: label = "max offer"
        case .cost: label = "repair budget"
        case .sell: label = "sell for 30%"
        case .budget: label = "max materials"
        }
        let deal = SavedDeal(name: name, mode: mode, ts: Date(),
                             arv: text("arv"), repairs: text("repairs"), askingPrice: text("askingPrice"),
                             buyPrice: text("buyPrice"), materials: text("materials"), salePrice: text("salePrice"),
                             profitPct: profitPct, cost: text("cost"), costReno: costReno,
                             headline: headline, headlineLabel: label,
                             profit: mode == .sell ? nil : r.value("profit"))
        savedDeals.append(deal)
        persist()
        return true
    }

    func deleteDeal(_ deal: SavedDeal) {
        savedDeals.removeAll { $0.id == deal.id }
        persist()
    }

    func loadDeal(_ deal: SavedDeal) {
        switchMode(deal.mode)
        clearReno()
        values["arv"] = deal.arv
        values["repairs"] = deal.repairs
        values["askingPrice"] = deal.askingPrice
        values["buyPrice"] = deal.buyPrice
        values["materials"] = deal.materials
        values["salePrice"] = deal.salePrice
        profitPct = deal.profitPct == 0 ? 15 : deal.profitPct
        values["cost"] = deal.cost
        setCostReno(deal.costReno)
        calculate()
    }
}
