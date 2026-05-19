//
//  MBStockTrackerTests.swift
//  MBStockTrackerTests
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import XCTest
import Combine
@testable import MoneyBaseStockTracker

// MARK: - StockListViewModel Tests

@MainActor
final class StockListViewModelTests: XCTestCase {

    var sut: StockListViewModel!
    var mockService: MockStockService!
    var cancellables: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        mockService = MockStockService()
        mockService.delay = 0
        sut = StockListViewModel(service: mockService, refreshInterval: 999)
        cancellables = []
    }

    override func tearDown() {
        sut.cancelRefresh()
        sut = nil
        mockService = nil
        cancellables = nil
        super.tearDown()
    }

    func test_initialState_isIdle() {
        if case .idle = sut.loadState { } else {
            XCTFail("Expected idle state, got \(sut.loadState)")
        }
        XCTAssertTrue(sut.stocks.isEmpty)
        XCTAssertTrue(sut.filteredStocks.isEmpty)
        XCTAssertNil(sut.lastUpdated)
        XCTAssertEqual(sut.searchQuery, "")
    }

    func test_refresh_loadsStocks() async {
        await sut.refresh()

        XCTAssertEqual(sut.stocks.count, MockData.stocks.count)
        XCTAssertEqual(sut.filteredStocks.count, MockData.stocks.count)
        if case .loaded = sut.loadState { } else {
            XCTFail("Expected loaded state, got \(sut.loadState)")
        }
        XCTAssertNotNil(sut.lastUpdated)
    }

    func test_refresh_mapsSymbolsCorrectly() async {
        await sut.refresh()

        XCTAssertTrue(sut.stocks.contains(where: { $0.symbol == "AAPL" }))
        XCTAssertTrue(sut.stocks.contains(where: { $0.symbol == "MSFT" }))
        XCTAssertTrue(sut.stocks.contains(where: { $0.symbol == "NVDA" }))
    }

    func test_refresh_onError_setsErrorState() async {
        mockService.shouldFail = true
        await sut.refresh()

        if case .error(_) = sut.loadState { } else {
            XCTFail("Expected error state, got \(sut.loadState)")
        }
    }

    func test_refresh_onError_preservesPreviousStocks() async {
        await sut.refresh()
        let previousCount = sut.stocks.count

        mockService.shouldFail = true
        await sut.refresh()

        XCTAssertEqual(sut.stocks.count, previousCount,
                       "Previously loaded stocks should be preserved on error")
    }

    func test_search_bySymbol_filtersCorrectly() async {
        await sut.refresh()
        sut.searchQuery = "AAPL"
        try? await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertTrue(sut.filteredStocks.allSatisfy {
            $0.symbol.lowercased().contains("aapl") ||
            $0.name.lowercased().contains("aapl")
        })
    }

    func test_search_caseInsensitive() async {
        await sut.refresh()
        sut.searchQuery = "apple"
        try? await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertFalse(sut.filteredStocks.isEmpty)
        XCTAssertTrue(sut.filteredStocks.contains(where: { $0.symbol == "AAPL" }))
    }

    func test_search_noMatch_returnsEmpty() async {
        await sut.refresh()
        sut.searchQuery = "ZZZNOMATCH"
        try? await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertTrue(sut.filteredStocks.isEmpty)
    }

    func test_search_clearQuery_restoresAll() async {
        await sut.refresh()
        let total = sut.stocks.count

        sut.searchQuery = "AAPL"
        try? await Task.sleep(nanoseconds: 300_000_000)
        sut.searchQuery = ""
        try? await Task.sleep(nanoseconds: 300_000_000)

        XCTAssertEqual(sut.filteredStocks.count, total)
    }

    func test_isLoading_falseByDefault() {
        XCTAssertFalse(sut.isLoading)
    }

    func test_errorMessage_nilWhenLoaded() async {
        await sut.refresh()
        XCTAssertNil(sut.errorMessage)
    }

    func test_errorMessage_setOnFailure() async {
        mockService.shouldFail = true
        await sut.refresh()
        XCTAssertNotNil(sut.errorMessage)
    }

    func test_lastUpdatedText_emptyBeforeLoad() {
        XCTAssertTrue(sut.lastUpdatedText.isEmpty)
    }

    func test_lastUpdatedText_populatedAfterLoad() async {
        await sut.refresh()
        XCTAssertFalse(sut.lastUpdatedText.isEmpty)
    }
}

// MARK: - StockDetailViewModel Tests

@MainActor
final class StockDetailViewModelTests: XCTestCase {

    var sut: StockDetailViewModel!
    var mockService: MockStockService!
    var previewStock: Stock!

    override func setUp() {
        super.setUp()
        mockService = MockStockService()
        mockService.delay = 0
        previewStock = MockData.stocks.first(where: { $0.symbol == "AAPL" }) ?? MockData.stocks[0]
        sut = StockDetailViewModel(symbol: "AAPL", previewStock: previewStock, service: mockService)
    }

    override func tearDown() {
        sut = nil
        mockService = nil
        super.tearDown()
    }

    func test_initialState_isLoading() {
        if case .loading = sut.loadState { } else {
            XCTFail("Expected initial loading state, got \(sut.loadState)")
        }
    }

    func test_onAppear_loadsDetail() async {
        await sut.loadForTesting()

        if case .loaded(_) = sut.loadState { } else {
            XCTFail("Expected loaded state, got \(sut.loadState)")
        }
    }

    func test_onAppear_setsCorrectSymbol() async {
        await sut.loadForTesting()
        XCTAssertEqual(sut.detail?.stock.symbol, "AAPL")
    }

    func test_onAppear_onError_setsErrorState() async {
        mockService.shouldFail = true
        await sut.loadForTesting()

        if case .error(_) = sut.loadState { } else {
            XCTFail("Expected error state, got \(sut.loadState)")
        }
    }

    func test_reload_clearsAndReloads() async {
        mockService.shouldFail = true
        await sut.loadForTesting()

        mockService.shouldFail = false
        sut.reload()
        await sut.loadForTesting()

        if case .loaded(_) = sut.loadState { } else {
            XCTFail("Expected loaded state after reload, got \(sut.loadState)")
        }
    }

    func test_isLoading_trueInitially() {
        XCTAssertTrue(sut.isLoading)
    }

    func test_detail_nilBeforeLoad() {
        XCTAssertNil(sut.detail)
    }

    func test_symbol_isCorrect() {
        XCTAssertEqual(sut.symbol, "AAPL")
    }

    func test_previewStock_isSet() {
        XCTAssertEqual(sut.previewStock.symbol, "AAPL")
    }
}

// MARK: - Stock Model Tests

final class StockModelTests: XCTestCase {

    func test_stockFields_mappedCorrectly() {
        let stock = MockData.stocks.first(where: { $0.symbol == "AAPL" })!

        XCTAssertEqual(stock.id, "AAPL")
        XCTAssertEqual(stock.symbol, "AAPL")
        XCTAssertEqual(stock.name, "Apple Inc.")
        XCTAssertEqual(stock.price, 189.30, accuracy: 0.01)
        XCTAssertEqual(stock.currency, "USD")
        XCTAssertEqual(stock.exchange, "NASDAQ")
    }

    func test_isPositive_trueForPositiveChange() {
        let stock = MockData.stocks.first(where: { $0.symbol == "AAPL" })!
        XCTAssertTrue(stock.isPositive)
    }

    func test_isPositive_falseForNegativeChange() {
        let stock = MockData.stocks.first(where: { $0.symbol == "MSFT" })!
        XCTAssertFalse(stock.isPositive)
    }

    func test_stockDetail_hasExpectedFields() {
        let detail = MockData.stockDetail(for: "AAPL")

        XCTAssertEqual(detail.stock.symbol, "AAPL")
        XCTAssertFalse(detail.peRatio.isEmpty)
        XCTAssertFalse(detail.sector.isEmpty)
        XCTAssertFalse(detail.analystRating.isEmpty)
        XCTAssertGreaterThan(detail.buyCount + detail.holdCount + detail.sellCount, 0)
    }

    func test_formatLarge_trillion() {
        XCTAssertEqual(Stock.formatLarge(2_940_000_000_000), "2.94T")
    }

    func test_formatLarge_billion() {
        XCTAssertEqual(Stock.formatLarge(570_000_000_000), "570.00B")
    }

    func test_formatLarge_million() {
        XCTAssertEqual(Stock.formatLarge(42_000_000), "42.00M")
    }
}

// MARK: - NetworkError Tests

final class NetworkErrorTests: XCTestCase {

    func test_errorDescriptions_notNil() {
        let errors: [NetworkError] = [
            .invalidURL,
            .noData,
            .serverError(500),
            .rateLimited,
            .unknown(NSError(domain: "test", code: 0))
        ]
        for error in errors {
            XCTAssertNotNil(error.errorDescription,
                            "errorDescription should not be nil for \(error)")
        }
    }

    func test_rateLimited_hasDescriptiveMessage() {
        XCTAssertTrue(NetworkError.rateLimited.errorDescription?.contains("Rate") == true)
    }

    func test_serverError_includesStatusCode() {
        XCTAssertTrue(NetworkError.serverError(404).errorDescription?.contains("404") == true)
    }
}
