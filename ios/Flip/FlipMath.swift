import Foundation

// The flip math, copied one-to-one from the website (index.html, CALC-START..CALC-END).
// Javier's rules: 70% rule, closing 6% and holding 3% of the sale price,
// renovation % of ARV. Profit % everywhere = profit ÷ sale price.
// ROI (profit ÷ money you put in) is shown as extra info on the Flip tab.

enum Rates {
    static let rule = 0.70
    static let closing = 0.06
    static let holding = 0.03
}

struct FlipResult {
    let maxOffer: Double
    let closing: Double
    let holding: Double
    let spread: Double
    let profit: Double
    let roi: Double
    let margin: Double
    let noOffer: Bool
    let ask: Double
    let askDiff: Double?     // + means asking is under your max offer
    let askProfit: Double?
    let askRoi: Double?
    let askMargin: Double?
}

struct SellResult {
    let allIn: Double
    let breakEven: Double
    let sell20: Double
    let sell30: Double
    let sell40: Double
}

struct BudgetResult {
    let spread: Double
    let closing: Double
    let holding: Double
    let profit: Double
    let maxMat: Double
}

struct CostResult {
    let sellFor: Double
    let repairs: Double
    let repairPctCost: Double
    let closing: Double
    let holding: Double
    let profit: Double
    let margin: Double
    let roi: Double
    let renoPct: Double
}

func calcFlip(arv: Double, repairs: Double, ask: Double) -> FlipResult? {
    if arv == 0 { return nil }
    let closing = arv * Rates.closing
    let holding = arv * Rates.holding
    let maxOffer = arv * Rates.rule - repairs            // 70% rule
    let spread = arv - maxOffer - repairs                // gross spread at max offer
    let profit = spread - closing - holding              // profit if you buy at max offer
    let totalIn = maxOffer + repairs
    let roi = (maxOffer > 0 && totalIn > 0) ? profit / totalIn * 100 : 0
    let margin = profit / arv * 100                      // profit as % of sale price
    var askDiff: Double? = nil
    var askProfit: Double? = nil
    var askRoi: Double? = nil
    var askMargin: Double? = nil
    if ask > 0 {
        askDiff = maxOffer - ask
        let p = arv - ask - repairs - closing - holding
        askProfit = p
        askRoi = (ask + repairs) > 0 ? p / (ask + repairs) * 100 : 0
        askMargin = p / arv * 100
    }
    return FlipResult(maxOffer: maxOffer, closing: closing, holding: holding, spread: spread,
                      profit: profit, roi: roi, margin: margin, noOffer: maxOffer <= 0,
                      ask: max(ask, 0), askDiff: askDiff, askProfit: askProfit,
                      askRoi: askRoi, askMargin: askMargin)
}

func calcSell(buy: Double, materials: Double) -> SellResult? {
    if buy == 0 { return nil }
    let allIn = buy + materials
    let keep = 1 - Rates.closing - Rates.holding        // share of the sale you keep
    func priceFor(_ p: Double) -> Double { allIn / (keep - p) }   // profit = p × sale price
    return SellResult(allIn: allIn, breakEven: priceFor(0), sell20: priceFor(0.20),
                      sell30: priceFor(0.30), sell40: priceFor(0.40))
}

func calcBudget(buy: Double, sale: Double, pct: Double) -> BudgetResult? {
    if buy == 0 || sale == 0 { return nil }
    let p = pct / 100
    let closing = sale * Rates.closing
    let holding = sale * Rates.holding
    let spread = sale - buy
    let net = sale - closing - holding                   // what you keep from the sale
    let target = sale * p                                // profit = p × sale price
    let maxMat = net - target - buy
    let profit = maxMat > 0 ? target : net - buy
    return BudgetResult(spread: spread, closing: closing, holding: holding, profit: profit, maxMat: maxMat)
}

// From the house price only: assume you paid the 70%-rule max offer.
// price = ARV × 70% − repairs, repairs = renovation % × ARV
// → ARV = price ÷ (70% − renovation %). Profit ≈ 21% of the sale price.
func calcCost(cost: Double, renoPct: Double) -> CostResult? {
    if cost == 0 { return nil }
    let arv = cost / (Rates.rule - renoPct)              // sale price needed
    let repairs = arv * renoPct
    let closing = arv * Rates.closing
    let holding = arv * Rates.holding
    let profit = arv - cost - repairs - closing - holding
    return CostResult(sellFor: arv, repairs: repairs, repairPctCost: repairs / cost * 100,
                      closing: closing, holding: holding, profit: profit,
                      margin: profit / arv * 100, roi: profit / (cost + repairs) * 100, renoPct: renoPct)
}

/// One result for whichever tab is open, readable by key like the website's strips.
enum CalcResult {
    case flip(FlipResult)
    case cost(CostResult)
    case sell(SellResult)
    case budget(BudgetResult)

    func value(_ key: String) -> Double? {
        switch self {
        case .flip(let r):
            switch key {
            case "maxOffer": return r.maxOffer
            case "closing": return r.closing
            case "holding": return r.holding
            case "spread": return r.spread
            case "profit": return r.profit
            case "roi": return r.roi
            case "margin": return r.margin
            default: return nil
            }
        case .cost(let r):
            switch key {
            case "sellFor": return r.sellFor
            case "repairs": return r.repairs
            case "closing": return r.closing
            case "holding": return r.holding
            case "profit": return r.profit
            case "margin": return r.margin
            case "roi": return r.roi
            default: return nil
            }
        case .sell(let r):
            switch key {
            case "breakEven": return r.breakEven
            case "sell20": return r.sell20
            case "sell30": return r.sell30
            case "sell40": return r.sell40
            default: return nil
            }
        case .budget(let r):
            switch key {
            case "spread": return r.spread
            case "closing": return r.closing
            case "holding": return r.holding
            case "profit": return r.profit
            case "maxMat": return r.maxMat
            default: return nil
            }
        }
    }
}
