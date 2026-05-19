//
//  StockListView.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import SwiftUI

// MARK: - StockListView

struct StockListView: View {
    
    @StateObject private var viewModel = StockListViewModel()
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                switch viewModel.loadState {
                case .loading where viewModel.stocks.isEmpty:
                    LoadingView()
                    
                case .error(let msg) where viewModel.stocks.isEmpty:
                    ErrorView(message: msg) {
                        Task { await viewModel.refresh() }
                    }
                    
                default:
                    stockList
                }
            }
            .navigationTitle("Markets")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if viewModel.isLoading && !viewModel.stocks.isEmpty {
                        ProgressView().scaleEffect(0.8)
                    }
                }
            }
            .searchable(
                text: $viewModel.searchQuery,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search stocks"
            )
        }
        .onAppear { viewModel.onAppear() }
        .onDisappear { viewModel.cancelRefresh() }
    }
    
    // MARK: - Stock List
    
    @ViewBuilder
    private var stockList: some View {
        List {
            if !viewModel.lastUpdatedText.isEmpty {
                Section {
                    EmptyView()
                } header: {
                    HStack {
                        Spacer()
                        Text(viewModel.lastUpdatedText)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .textCase(nil)
                    .listRowInsets(.init())
                }
            }
            
            Section {
                if viewModel.filteredStocks.isEmpty && !viewModel.searchQuery.isEmpty {
                    noResultsRow
                } else {
                    ForEach(viewModel.filteredStocks) { stock in
                        NavigationLink(destination: stockDetailDestination(stock)) {
                            StockRowView(stock: stock)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                        .listRowBackground(Color(.secondarySystemGroupedBackground))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await viewModel.refresh()
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.filteredStocks.map(\.id))
    }
    
    @ViewBuilder
    private var noResultsRow: some View {
        HStack {
            Spacer()
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("No results for \(viewModel.searchQuery)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 24)
            Spacer()
        }
    }
    
    @ViewBuilder
    private func stockDetailDestination(_ stock: Stock) -> some View {
        StockDetailView(stock: stock)
    }
}

// MARK: - StockRowView

struct StockRowView: View {
    
    let stock: Stock
    
    var body: some View {
        HStack(spacing: 12) {
            symbolBadge
            
            VStack(alignment: .leading, spacing: 2) {
                Text(stock.symbol)
                    .font(.system(.body, design: .monospaced, weight: .semibold))
                Text(stock.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(stock.priceFormatted)
                    .font(.system(.body, design: .monospaced, weight: .medium))
                
                changeTag
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
    
    @ViewBuilder
    private var symbolBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(stock.isPositive ? Color.green.opacity(0.12) : Color.red.opacity(0.12))
                .frame(width: 42, height: 42)
            
            Text(String(stock.symbol.prefix(2)))
                .font(.system(.callout, design: .rounded, weight: .bold))
                .foregroundStyle(stock.isPositive ? .green : .red)
        }
    }
    
    @ViewBuilder
    private var changeTag: some View {
        Text(stock.changePercentFormatted)
            .font(.system(.caption, design: .monospaced, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                Capsule().fill(stock.isPositive ? Color.green : Color.red)
            )
    }
}

// MARK: - Loading View

struct LoadingView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.3)
            Text("Loading markets…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Error View

struct ErrorView: View {
    let message: String
    let retry: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 52))
                .foregroundStyle(.secondary)
            
            Text("Unable to load")
                .font(.title3.bold())
            
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            Button(action: retry) {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .fontWeight(.semibold)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Previews

#Preview("List - Loaded") {
    StockListView()
}

#Preview("Row") {
    List {
        StockRowView(stock: MockData.stocks[0])
        StockRowView(stock: MockData.stocks[1])
    }
}
