import SwiftUI

/// Saved deals, kept on this phone. Tap one to open it again.
struct SavedDealsView: View {
    @ObservedObject var m: FlipModel
    @Binding var isPresented: Bool

    var body: some View {
        NavigationStack {
            Group {
                if m.savedDeals.isEmpty {
                    VStack(spacing: 6) {
                        Text("No saved deals yet.")
                        Text("Calculate a deal and tap Save.")
                    }
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.ink2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(Array(m.savedDeals.reversed())) { deal in
                            Button {
                                m.loadDeal(deal)
                                isPresented = false
                            } label: {
                                row(deal)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Theme.bg)
                            .swipeActions {
                                Button(role: .destructive) { m.deleteDeal(deal) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Theme.bg)
            .navigationTitle("Saved Deals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { isPresented = false }
                        .foregroundStyle(Theme.ink)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ deal: SavedDeal) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(deal.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text("\(deal.mode.savedName) · \(deal.ts.formatted(date: .numeric, time: .omitted))")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(fmt(deal.headline))
                    .font(.system(size: 18, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
                Text(deal.headlineLabel)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.ink2)
                if let p = deal.profit {
                    Text((p >= 0 ? "+" : "") + fmt(p) + " profit")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(p >= 0 ? Theme.good : Theme.bad)
                }
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
