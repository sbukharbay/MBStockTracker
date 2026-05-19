//
//  StockDetailViewModel.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import Foundation
import Combine

// MARK: - StockDetailViewModel

@MainActor
final class StockDetailViewModel: ObservableObject {
    
    // MARK: - State
    
    enum LoadState {
        case loading
        case loaded(StockDetail)
        case error(String)
    }
    
    @Published private(set) var loadState: LoadState = .loading
    
    // MARK: - Dependencies
    
    private let service: StockServiceProtocol
    let symbol: String
    let previewStock: Stock  // Used for instant header display
    
    // MARK: - Init
    
    init(symbol: String, previewStock: Stock, service: StockServiceProtocol = StockService()) {
        self.symbol = symbol
        self.previewStock = previewStock
        self.service = service
    }
    
    // MARK: - Public API
    
    /// Called by the View — fire-and-forget, updates @Published state when done.
    func onAppear() {
        Task { await load() }
    }
    
    /// Called by the View refresh button — resets state then fire-and-forget.
    func reload() {
        loadState = .loading
        Task { await load() }
    }
    
    /// Awaitable version for direct use in unit tests — no detached Task wrapper.
    @discardableResult
    func loadForTesting() async -> LoadState {
        await load()
        return loadState
    }
    
    // MARK: - Private
    
    private func load() async {
        do {
            let detail = try await service.fetchStockDetail(symbol: symbol)
            loadState = .loaded(detail)
        } catch {
            loadState = .error(error.localizedDescription)
        }
    }
    
    // MARK: - Computed
    
    var detail: StockDetail? {
        if case .loaded(let d) = loadState { return d }
        return nil
    }
    
    var isLoading: Bool {
        if case .loading = loadState { return true }
        return false
    }
    
    var errorMessage: String? {
        if case .error(let msg) = loadState { return msg }
        return nil
    }
}
