//
//  StockDetailView.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import SwiftUI

// MARK: - StockDetailView

struct StockDetailView: View {
    
    private let symbol: String
    private let previewStock: Stock
    
    @StateObject private var viewModel: StockDetailViewModel
    
    init(stock: Stock) {
        self.symbol = stock.symbol
        self.previewStock = stock
        _viewModel = StateObject(wrappedValue: StockDetailViewModel(
            symbol: stock.symbol,
            previewStock: stock
        ))
    }
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            
            switch viewModel.loadState {
            case .loading:
                detailSkeleton
                
            case .error(let msg):
                ErrorView(message: msg) { viewModel.reload() }
                
            case .loaded(let detail):
                ScrollView {
                    VStack(spacing: 20) {
                        priceHeader(detail: detail)
                        statisticsSection(detail: detail)
                        analystSection(detail: detail)
                        growthSection(detail: detail)
                        if detail.description != "No description available." {
                            descriptionSection(detail: detail)
                        }
                        companySection(detail: detail)
                    }
                    .padding()
                }
            }
        }
        .navigationTitle(viewModel.symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .onAppear { viewModel.onAppear() }
    }
    
    // MARK: - Price Header
    
    @ViewBuilder
    private func priceHeader(detail: StockDetail) -> some View {
        let stock = detail.stock
        
        VStack(spacing: 4) {
            Text(stock.name)
                .font(.headline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Text(stock.priceFormatted)
                .font(.system(size: 48, weight: .bold, design: .monospaced))
            
            HStack(spacing: 12) {
                Text(stock.changeFormatted)
                Text(stock.changePercentFormatted)
            }
            .font(.system(.title3, design: .monospaced, weight: .medium))
            .foregroundStyle(stock.isPositive ? .green : .red)
            
            HStack(spacing: 8) {
                Image(systemName: "building.columns")
                    .imageScale(.small)
                Text(stock.exchange)
                    .font(.caption)
                Text("·")
                    .font(.caption)
                Text(stock.currency)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(stock.isPositive ? Color.green.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Statistics Section
    
    @ViewBuilder
    private func statisticsSection(detail: StockDetail) -> some View {
        let stock = detail.stock
        SectionCard(title: "Trading Statistics") {
            let rows: [(String, String, String, String)] = [
                ("Open",       stock.openFormatted,          "Prev. Close", stock.previousCloseFormatted),
                ("Day High",   stock.highFormatted,          "Day Low",     stock.lowFormatted),
                ("52W High",   detail.week52High,            "52W Low",     detail.week52Low),
                ("Market Cap", stock.marketCapFormatted ?? "--", "Beta",    detail.beta),
                ("P/E Ratio",  detail.peRatio,               "Div. Yield",  detail.dividendYield),
            ]
            
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                    StatRow(label1: row.0, value1: row.1, label2: row.2, value2: row.3)
                    if idx < rows.count - 1 {
                        Divider().padding(.horizontal, -16)
                    }
                }
            }
        }
    }
    
    // MARK: - Analyst Section
    
    @ViewBuilder
    private func analystSection(detail: StockDetail) -> some View {
        let total = max(detail.buyCount + detail.holdCount + detail.sellCount, 1)
        SectionCard(title: "Analyst Consensus") {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rating")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(detail.analystRating)
                        .font(.title2.bold())
                        .foregroundStyle(ratingColor(detail.analystRating))
                    Text("\(total) analysts")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(spacing: 4) {
                    analystChip("Buy \(detail.buyCount)",  color: .green)
                    analystChip("Hold \(detail.holdCount)", color: .orange)
                    analystChip("Sell \(detail.sellCount)", color: .red)
                }
            }
            .padding(.vertical, 4)
        }
    }
    
    @ViewBuilder
    private func analystChip(_ label: String, color: Color) -> some View {
        Text(label)
            .font(.caption.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12), in: Capsule())
    }
    
    // MARK: - Growth Section
    
    @ViewBuilder
    private func growthSection(detail: StockDetail) -> some View {
        SectionCard(title: "Financials") {
            VStack(spacing: 0) {
                StatRow(label1: "EPS Growth (3Y)",      value1: detail.epsGrowth,       label2: "Revenue Growth (3Y)", value2: detail.revenueGrowth)
                Divider().padding(.horizontal, -16)
                StatRow(label1: "Gross Margin",         value1: detail.grossMargin,     label2: "Operating Margin",    value2: detail.operatingMargin)
                Divider().padding(.horizontal, -16)
                StatRow(label1: "Return on Equity",     value1: detail.roe,             label2: "",                    value2: "")
            }
        }
    }
    
    // MARK: - Description Section
    
    @ViewBuilder
    private func descriptionSection(detail: StockDetail) -> some View {
        SectionCard(title: "About \(detail.stock.symbol)") {
            Text(detail.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
        }
    }
    
    // MARK: - Company Section
    
    @ViewBuilder
    private func companySection(detail: StockDetail) -> some View {
        SectionCard(title: "Company Info") {
            VStack(spacing: 0) {
                StatRow(label1: "Sector", value1: detail.sector, label2: "Industry", value2: detail.industry)
                Divider().padding(.horizontal, -16)
                StatRow(label1: "Country", value1: detail.country, label2: "", value2: "")
                if detail.website != "--" {
                    Divider().padding(.horizontal, -16)
                    HStack {
                        Text("Website")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Link(detail.website.replacingOccurrences(of: "https://", with: ""),
                             destination: URL(string: detail.website) ?? URL(string: "https://finnhub.io")!)
                            .font(.caption.weight(.medium))
                            .tint(.accentColor)
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }
    
    // MARK: - Skeleton Loading
    
    @ViewBuilder
    private var detailSkeleton: some View {
        ScrollView {
            VStack(spacing: 20) {
                SkeletonView(height: 160, cornerRadius: 16)
                SkeletonView(height: 280, cornerRadius: 12)
                SkeletonView(height: 80, cornerRadius: 12)
            }
            .padding()
        }
    }
    
    // MARK: - Helpers
    
    private func ratingColor(_ rating: String) -> Color {
        switch rating.lowercased() {
        case "buy", "strong buy": return .green
        case "sell", "strong sell": return .red
        default: return .orange
        }
    }
}

// MARK: - Supporting Views

struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .padding(.bottom, 2)
            content()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatRow: View {
    let label1: String
    let value1: String
    let label2: String
    let value2: String
    
    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label1)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value1)
                    .font(.system(.subheadline, design: .monospaced, weight: .medium))
            }
            
            Spacer()
            
            if !label2.isEmpty {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(label2)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(value2)
                        .font(.system(.subheadline, design: .monospaced, weight: .medium))
                }
            }
        }
        .padding(.vertical, 8)
    }
}

struct SkeletonView: View {
    let height: CGFloat
    let cornerRadius: CGFloat
    
    @State private var animating = false
    
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(
                LinearGradient(
                    colors: [Color(.systemGray5), Color(.systemGray4), Color(.systemGray5)],
                    startPoint: animating ? .leading : .trailing,
                    endPoint: animating ? .trailing : .leading
                )
            )
            .frame(height: height)
            .onAppear {
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                    animating = true
                }
            }
    }
}

// MARK: - Previews

#Preview("Detail - Loaded") {
    NavigationStack {
        StockDetailView(stock: MockData.stocks[0])
    }
}

#Preview("Detail - Loading") {
    NavigationStack {
        StockDetailView(stock: MockData.stocks[0])
    }
}
