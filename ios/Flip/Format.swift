import Foundation

/// JavaScript's Math.round (halves round up, toward +∞).
func jsRound(_ x: Double) -> Double { (x + 0.5).rounded(.down) }

private func trimNum(_ s: String) -> String {
    guard s.contains(".") else { return s }
    var t = s
    while t.hasSuffix("0") { t.removeLast() }
    if t.hasSuffix(".") { t.removeLast() }
    return t
}

/// Short money: $850, $165K, $1.2M (same rules as the website).
func fmt(_ n: Double?) -> String {
    guard let n = n, n.isFinite else { return "$0" }
    let a = abs(n)
    let sign = n < 0 ? "-" : ""
    if a >= 999_500 {
        return sign + "$" + trimNum(String(format: "%.2f", a / 1e6)) + "M"
    }
    if a >= 1000 {
        let k = a / 1000
        return sign + "$" + trimNum(String(format: "%.1f", jsRound(k * 10) / 10)) + "K"
    }
    return sign + "$" + String(Int(jsRound(a)))
}

private let groupedFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "en_US")
    f.numberStyle = .decimal
    f.maximumFractionDigits = 0
    return f
}()

/// Full money with commas: $165,000.
func fmtFull(_ n: Double?) -> String {
    guard let n = n, n.isFinite else { return "" }
    let whole = abs(jsRound(n))
    let digits = groupedFormatter.string(from: NSNumber(value: whole)) ?? String(Int(whole))
    return (n < 0 ? "-$" : "$") + digits
}

/// Whole percent: 21%.
func pct(_ v: Double) -> String {
    guard v.isFinite else { return "0%" }
    return String(Int(jsRound(v))) + "%"
}

/// The website's parseFloat(v) || 0 for the keypad's digit strings.
func num(_ s: String) -> Double { Double(s) ?? 0 }
