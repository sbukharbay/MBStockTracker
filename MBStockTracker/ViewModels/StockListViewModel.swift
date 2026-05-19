//
//  StockListViewModel.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import Foundation
import Combine

@MainActor
final class StockListViewModel: ObservableObject {

    // MARK: - State

    enum LoadState {
        case idle, loading, loaded, error(String)
    }

    @Published private(set) var stocks: [Stock] = []
    @Published private(set) var filteredStocks: [Stock] = []
    @Published private(set) var loadState: LoadState = .idle
    @Published var searchQuery: String = ""
    @Published private(set) var lastUpdated: Date?

    // MARK: - Dependencies

    private let service: StockServiceProtocol
    private let refreshInterval: TimeInterval

    private var refreshTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init(service: StockServiceProtocol = StockService(), refreshInterval: TimeInterval = 8) {
        self.service = service
        self.refreshInterval = refreshInterval
        setupSearchBinding()
    }

    // MARK: - Public API

    func onAppear() {
        if case .idle = loadState {
            Task { await loadAndSchedule() }
        } else {
            scheduleAutoRefresh()
        }
    }

    func refresh() async {
        await load()
    }

    func cancelRefresh() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    // MARK: - Internal (test-accessible)

    @discardableResult
    func loadForTesting() async -> LoadState {
        await load()
        return loadState
    }

    // MARK: - Private

    private func loadAndSchedule() async {
        await load()
        scheduleAutoRefresh()
    }

    private func load() async {
        if stocks.isEmpty { loadState = .loading }
        do {
            let fetched = try await service.fetchMarketSummary()
            if !fetched.isEmpty {
                stocks = fetched
                applyFilter()
            }
            lastUpdated = Date()
            loadState = .loaded
        } catch {
            loadState = .error(error.localizedDescription)
        }
    }

    private func scheduleAutoRefresh() {
        refreshTask?.cancel()
        refreshTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(refreshInterval * 1_000_000_000))
                guard !Task.isCancelled else { break }
                await load()
            }
        }
    }

    private func setupSearchBinding() {
        $searchQuery
            .debounce(for: .milliseconds(250), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.applyFilter() }
            .store(in: &cancellables)
    }

    private func applyFilter() {
        let q = searchQuery.trimmingCharacters(in: .whitespaces).lowercased()
        filteredStocks = q.isEmpty ? stocks : stocks.filter {
            $0.symbol.lowercased().contains(q) || $0.name.lowercased().contains(q)
        }
    }

    // MARK: - Computed

    var isLoading: Bool {
        if case .loading = loadState { return true }
        return false
    }

    var errorMessage: String? {
        if case .error(let m) = loadState { return m }
        return nil
    }

    var lastUpdatedText: String {
        guard let date = lastUpdated else { return "" }
        let f = DateFormatter()
        f.timeStyle = .medium
        return "Updated \(f.string(from: date))"
    }
}
