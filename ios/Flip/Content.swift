import Foundation
import SwiftUI

enum Mode: String, CaseIterable, Codable, Identifiable {
    case flip, cost, sell, budget
    var id: String { rawValue }

    var title: String {
        switch self {
        case .flip: return "Flip 70%"
        case .cost: return "By House Price"
        case .sell: return "Sell Price"
        case .budget: return "Repair Budget"
        }
    }

    /// The numbers you type on this tab (the website's INPUTS).
    var inputs: [String] {
        switch self {
        case .flip: return ["arv", "askingPrice", "repairs"]
        case .cost: return ["cost"]
        case .sell: return ["buyPrice", "materials"]
        case .budget: return ["buyPrice", "salePrice"]
        }
    }

    /// What the big number shows after Calculate.
    var resultKey: String {
        switch self {
        case .flip: return "maxOffer"
        case .cost: return "repairs"
        case .sell: return "sell30"
        case .budget: return "maxMat"
        }
    }

    var intro: (question: String, rest: String) {
        switch self {
        case .flip: return ("What is the most I should pay?", "Enter the value after repairs and the repair cost.")
        case .cost: return ("I know the price of the house. What does the rest look like?", "Enter the price and pick the damage.")
        case .sell: return ("What price should I sell for?", "Enter what you paid and what you spent fixing it.")
        case .budget: return ("How much can I spend fixing it and still make my profit?", "Enter what you paid, what it will sell for, and the profit you want.")
        }
    }

    var savedName: String { title }
}

enum StripType { case info, spend, earn }

struct Strip: Identifiable {
    let key: String
    let label: String
    let color: Color
    let type: StripType
    var id: String { key }
}

enum Strips {
    static let flip: [Strip] = [
        Strip(key: "arv", label: "ARV", color: Color(hex: 0x3B8C8C), type: .info),
        Strip(key: "askingPrice", label: "Asking", color: Color(hex: 0x6B62C7), type: .info),
        Strip(key: "repairs", label: "Repairs", color: Color(hex: 0x9A5BB0), type: .spend),
        Strip(key: "maxOffer", label: "Max Offer", color: Color(hex: 0x8F6209), type: .info),
        Strip(key: "spread", label: "Spread", color: Color(hex: 0xC4623E), type: .info),
        Strip(key: "closing", label: "Closing", color: Color(hex: 0xB8435E), type: .spend),
        Strip(key: "holding", label: "Holding", color: Color(hex: 0x3F7FB0), type: .spend),
        Strip(key: "profit", label: "Profit", color: Color(hex: 0x1F7A3D), type: .earn),
        Strip(key: "margin", label: "Profit %", color: Color(hex: 0x6E8F2B), type: .earn),
    ]
    static let cost: [Strip] = [
        Strip(key: "cost", label: "Price", color: Color(hex: 0xC4623E), type: .spend),
        Strip(key: "repairs", label: "Repairs", color: Color(hex: 0x9A5BB0), type: .spend),
        Strip(key: "sellFor", label: "Sell For", color: Color(hex: 0x3B8C8C), type: .info),
        Strip(key: "closing", label: "Closing", color: Color(hex: 0xB8435E), type: .spend),
        Strip(key: "holding", label: "Holding", color: Color(hex: 0x3F7FB0), type: .spend),
        Strip(key: "profit", label: "Profit", color: Color(hex: 0x1F7A3D), type: .earn),
        Strip(key: "margin", label: "Profit %", color: Color(hex: 0x6E8F2B), type: .earn),
    ]
    static let sell: [Strip] = [
        Strip(key: "buyPrice", label: "Paid", color: Color(hex: 0xC4623E), type: .spend),
        Strip(key: "materials", label: "Materials", color: Color(hex: 0x9A5BB0), type: .spend),
        Strip(key: "breakEven", label: "Break Even", color: Color(hex: 0x3F7FB0), type: .info),
        Strip(key: "sell20", label: "Sell 20%", color: Color(hex: 0x3B8C8C), type: .earn),
        Strip(key: "sell30", label: "Sell 30%", color: Color(hex: 0x8F6209), type: .earn),
        Strip(key: "sell40", label: "Sell 40%", color: Color(hex: 0x1F7A3D), type: .earn),
    ]
    static let budget: [Strip] = [
        Strip(key: "buyPrice", label: "Paid", color: Color(hex: 0xC4623E), type: .spend),
        Strip(key: "salePrice", label: "Sale", color: Color(hex: 0x3B8C8C), type: .info),
        Strip(key: "spread", label: "Spread", color: Color(hex: 0x8F6209), type: .info),
        Strip(key: "closing", label: "Closing", color: Color(hex: 0xB8435E), type: .spend),
        Strip(key: "holding", label: "Holding", color: Color(hex: 0x3F7FB0), type: .spend),
        Strip(key: "profit", label: "Profit", color: Color(hex: 0x1F7A3D), type: .earn),
        Strip(key: "maxMat", label: "Budget", color: Color(hex: 0x9A5BB0), type: .info),
    ]

    static func forMode(_ m: Mode) -> [Strip] {
        switch m {
        case .flip: return flip
        case .cost: return cost
        case .sell: return sell
        case .budget: return budget
        }
    }
}

/// The help text under the results (the website's INFO).
let infoTexts: [String: (title: String, text: String)] = [
    "arv": ("After Repair Value (ARV)", "What the property will sell for after all renovations are complete. Estimate it from similar sold homes nearby."),
    "askingPrice": ("Asking Price", "What the seller wants. FlipCalc compares it to your Max Offer and shows what you would make if you paid it."),
    "repairs": ("Repair Cost", "Total labor and materials to renovate. Tap a Renovation Type to fill a quick estimate, or type your own number. Underestimating repairs is the #1 mistake in flipping."),
    "maxOffer": ("Max Offer — 70% Rule", "The most you should pay. Formula: ARV × 70% − Repairs. Never go above this number or your margin disappears."),
    "spread": ("Gross Spread", "Sale price minus purchase and repairs, before selling costs. At your max offer this is always 30% of ARV."),
    "closing": ("Closing Costs (6%)", "Agent commissions and closing fees when you sell. Figured as 6% of the sale price."),
    "holding": ("Holding Costs (3%)", "Taxes, insurance, utilities and loan interest while you own it. Figured as 3% of the sale price. The longer the job takes, the higher this gets."),
    "profit": ("Profit at Max Offer", "What you take home if you buy at your Max Offer, after repairs, closing and holding. With the 70% rule this is always about 21% of ARV. Enter an Asking Price to see your profit at their price."),
    "roi": ("Return on Investment (ROI)", "Profit as a percentage of the money you put in (purchase + repairs). Shown as extra info; the main Profit % is on the sale price."),
    "margin": ("Profit % of Sale Price", "Profit divided by the sale price (ARV). This is the same Profit % the Sell Price and Repair Budget tabs use. With the 70% rule it is about 21%."),
    "buyPrice": ("Purchase Price", "What you paid for the property, before any renovation work."),
    "materials": ("Labor & Materials", "Total renovation spend, from demo to finishing touches."),
    "breakEven": ("Break-Even Sale Price", "The lowest price that gets your money back after closing (6%) and holding (3%) costs. Selling below this loses money."),
    "sell20": ("Sale Price for 20% Profit", "List at this price so your profit is 20% of the sale price, after closing and holding costs."),
    "sell30": ("Sale Price for 30% Profit", "Your sweet spot: profit is 30% of the sale price, after all costs. It leaves room for surprises."),
    "sell40": ("Sale Price for 40% Profit", "Aggressive target: profit is 40% of the sale price. Possible in strong markets or with low repair costs."),
    "cost": ("Price of the House", "What you pay for the house. FlipCalc works out the repair budget, the price it needs to sell for and your profit, using the 70% rule."),
    "sellFor": ("It Needs to Sell For", "The lowest after-repair value that makes this price fit the 70% rule. If similar fixed-up homes nearby sell for less, the price is too high."),
    "repairs_c": ("Repairs & Materials Budget", "How much you can spend fixing it, based on the damage level: Cosmetic 12%, Moderate 17.5% or Major 25% of the sale price. It is also shown as a % of what you paid."),
    "salePrice": ("Sale Price After Repairs", "What you expect to sell for. The higher this is compared to your purchase price, the more you can spend on labor and materials."),
    "maxMat": ("Labor & Materials Budget", "The most you can spend fixing the house and still make your target profit. Every dollar over comes out of your profit."),
    "profit_b": ("Your Profit", "What you take home after buying, renovating, closing and holding, if you spend the full material budget."),
    "spread_b": ("Gross Spread", "Sale price minus purchase price, before any costs. This is the total pool of money you have to work with."),
]

/// Names shown above the keypad.
let fieldNames: [String: String] = [
    "cost": "Price of the House", "arv": "After Repair Value", "askingPrice": "Asking Price",
    "repairs": "Repairs", "buyPrice": "I Paid", "materials": "Labor & Materials", "salePrice": "I Can Sell For",
]

/// Renovation levels: % of ARV (Flip tab) and damage levels (By House Price tab).
struct RenoLevel: Identifiable {
    let pct: Double
    let name: String
    let flipHint: String
    let costHint: String
    let longName: String
    var id: Double { pct }
}

let renoLevels: [RenoLevel] = [
    RenoLevel(pct: 0.12, name: "Cosmetic", flipHint: "10–15% ARV", costHint: "paint, floors", longName: "Cosmetic — paint, floors, fixtures"),
    RenoLevel(pct: 0.175, name: "Moderate", flipHint: "15–20% ARV", costHint: "kitchen, bath", longName: "Moderate — kitchen, bath, appliances"),
    RenoLevel(pct: 0.25, name: "Major", flipHint: "20–30% ARV", costHint: "roof, HVAC", longName: "Major — roof, HVAC, structural"),
]
