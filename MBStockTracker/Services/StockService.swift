//
//  StockService.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import Foundation

// MARK: - Network Error

enum NetworkError: LocalizedError {
    case invalidURL
    case noData
    case decodingFailed(Error)
    case serverError(Int)
    case rateLimited
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:           return "Invalid URL"
        case .noData:               return "No data received"
        case .decodingFailed(let e): return "Decode failed: \(e.localizedDescription)"
        case .serverError(let c):   return "Server error (HTTP \(c))"
        case .rateLimited:          return "Rate limited — please wait"
        case .unknown(let e):       return e.localizedDescription
        }
    }
}

// MARK: - Finnhub Configuration

struct APIConfiguration {
    static let finnhubAPIKey = "d8651npr01qmuqqcj8hgd8651npr01qmuqqcj8i0"
    static let baseURL       = "https://finnhub.io/api/v1"

    /// Default watchlist — shown on the market summary screen
    static let defaultSymbols = [
        "AAPL", "MSFT", "GOOGL", "AMZN", "META",
        "NVDA", "TSLA", "JPM", "V", "JNJ"
    ]
}

// MARK: - Service Protocol

protocol StockServiceProtocol {
    /// Fetch quotes + basic profile for the default symbol list
    func fetchMarketSummary() async throws -> [Stock]
    /// Fetch full detail for one symbol
    func fetchStockDetail(symbol: String) async throws -> StockDetail
}

// MARK: - Live Finnhub Service

final class StockService: StockServiceProtocol {

    private let session: URLSession
    private let decoder = JSONDecoder()

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchMarketSummary() async throws -> [Stock] {
        try await withThrowingTaskGroup(of: Stock?.self) { group in
            for symbol in APIConfiguration.defaultSymbols {
                group.addTask { [weak self] in
                    guard let self else { return nil }
                    do {
                        let quote   = try await self.fetchQuote(symbol: symbol)
                        let profile = try? await self.fetchProfile(symbol: symbol)
                        return await Stock.from(symbol: symbol, quote: quote, profile: profile)
                    } catch {
                        return nil   // skip failed symbols instead of aborting all
                    }
                }
            }

            var results: [Stock] = []
            for try await stock in group {
                if let stock { results.append(stock) }
            }
            // preserve original symbol order
            let order = APIConfiguration.defaultSymbols
            return results.sorted { lhs, rhs in
                (order.firstIndex(of: lhs.symbol) ?? 0) <
                (order.firstIndex(of: rhs.symbol) ?? 0)
            }
        }
    }
    
    func fetchStockDetail(symbol: String) async throws -> StockDetail {
        async let quoteReq:   FinnhubQuote              = fetchQuote(symbol: symbol)
        async let profileReq: FinnhubProfile             = fetchProfile(symbol: symbol)
        async let metricsReq: FinnhubMetrics?            = fetchMetrics(symbol: symbol)
        async let recsReq:    [FinnhubRecommendation]    = fetchRecommendations(symbol: symbol)

        let (quote, profile, metrics, recs) = try await (quoteReq, profileReq, metricsReq, recsReq)
        let stock = Stock.from(symbol: symbol, quote: quote, profile: profile)
        return StockDetail.from(stock: stock, profile: profile, metrics: metrics, recommendations: recs)
    }

    // MARK: - Private Endpoint Methods

    private func fetchQuote(symbol: String) async throws -> FinnhubQuote {
        let url = try buildURL(path: "/quote", params: ["symbol": symbol])
        return try await fetch(url: url)
    }

    private func fetchProfile(symbol: String) async throws -> FinnhubProfile {
        let url = try buildURL(path: "/stock/profile2", params: ["symbol": symbol])
        return try await fetch(url: url)
    }

    private func fetchMetrics(symbol: String) async throws -> FinnhubMetrics? {
        let url = try buildURL(path: "/stock/metric", params: ["symbol": symbol, "metric": "all"])
        let response: FinnhubMetricsResponse = try await fetch(url: url)
        return response.metric
    }

    private func fetchRecommendations(symbol: String) async throws -> [FinnhubRecommendation] {
        let url = try buildURL(path: "/stock/recommendation", params: ["symbol": symbol])
        return try await fetch(url: url)
    }

    // MARK: - Helpers

    private func buildURL(path: String, params: [String: String]) throws -> URL {
        guard var components = URLComponents(string: APIConfiguration.baseURL + path) else {
            throw NetworkError.invalidURL
        }
        var items = params.map { URLQueryItem(name: $0.key, value: $0.value) }
        items.append(URLQueryItem(name: "token", value: APIConfiguration.finnhubAPIKey))
        components.queryItems = items
        guard let url = components.url else { throw NetworkError.invalidURL }
        return url
    }

    private func fetch<T: Decodable>(url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw NetworkError.unknown(error)
        }
        if let http = response as? HTTPURLResponse {
            switch http.statusCode {
            case 200...299: break
            case 429: throw NetworkError.rateLimited
            default:  throw NetworkError.serverError(http.statusCode)
            }
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingFailed(error)
        }
    }
}

// MARK: - Mock Service

final class MockStockService: StockServiceProtocol {
    var shouldFail = false
    var delay: TimeInterval = 0.3

    func fetchMarketSummary() async throws -> [Stock] {
        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        if shouldFail { throw NetworkError.serverError(500) }
        return MockData.stocks
    }

    func fetchStockDetail(symbol: String) async throws -> StockDetail {
        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        if shouldFail { throw NetworkError.serverError(500) }
        return MockData.stockDetail(for: symbol)
    }
}
