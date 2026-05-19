//
//  MockData.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import Foundation

enum MockData {

    // MARK: - Stocks (list screen)

    static let stocks: [Stock] = rawData.map { d in
        Stock(
            id: d.symbol,
            symbol: d.symbol,
            name: d.name,
            price: d.price,
            priceFormatted:         String(format: "%.2f", d.price),
            change: d.change,
            changeFormatted:        String(format: "%+.2f", d.change),
            changePercent: d.pct,
            changePercentFormatted: String(format: "%+.2f%%", d.pct),
            high: d.price + abs(d.change) * 0.6,
            highFormatted:  String(format: "%.2f", d.price + abs(d.change) * 0.6),
            low:  d.price - abs(d.change) * 0.6,
            lowFormatted:   String(format: "%.2f", d.price - abs(d.change) * 0.6),
            open: d.price - d.change * 0.4,
            openFormatted:  String(format: "%.2f", d.price - d.change * 0.4),
            previousClose: d.price - d.change,
            previousCloseFormatted: String(format: "%.2f", d.price - d.change),
            marketCap: d.cap,
            marketCapFormatted: Stock.formatLarge(d.cap),
            currency: "USD",
            exchange: d.exchange
        )
    }

    // MARK: - Detail screen

    static func stockDetail(for symbol: String) -> StockDetail {
        let stock = stocks.first(where: { $0.symbol == symbol }) ?? stocks[0]
        let price = stock.price
        return StockDetail(
            stock:           stock,
            week52High:      String(format: "%.2f", price * 1.30),
            week52Low:       String(format: "%.2f", price * 0.68),
            beta:            "1.28",
            peRatio:         "28.40",
            dividendYield:   "0.54%",
            sector:          "Technology",
            industry:        "Consumer Electronics",
            description:     "This company designs, manufactures, and markets consumer electronics, software, and online services. It is one of the world's most valuable companies and is known for its innovative ecosystem of hardware and software products.",
            website:         "https://www.apple.com",
            country:         "United States",
            grossMargin:     "43.30%",
            operatingMargin: "29.80%",
            revenueGrowth:   "5.40%",
            epsGrowth:       "13.40%",
            roe:             "160.80%",
            analystRating:   "Buy",
            buyCount:        28,
            holdCount:       10,
            sellCount:       4
        )
    }

    // MARK: - Raw seed data

    private struct RawStock {
        let symbol, name, exchange: String
        let price, change, pct, cap: Double
    }

    private static let rawData: [RawStock] = [
        RawStock(symbol: "AAPL",  name: "Apple Inc.",             exchange: "NASDAQ", price: 189.30, change:  2.45,  pct:  1.31,  cap: 2_940_000_000_000),
        RawStock(symbol: "MSFT",  name: "Microsoft Corp.",        exchange: "NASDAQ", price: 415.20, change: -1.80,  pct: -0.43,  cap: 3_080_000_000_000),
        RawStock(symbol: "GOOGL", name: "Alphabet Inc.",          exchange: "NASDAQ", price: 174.85, change:  0.95,  pct:  0.55,  cap: 2_170_000_000_000),
        RawStock(symbol: "AMZN",  name: "Amazon.com Inc.",        exchange: "NASDAQ", price: 185.70, change:  3.20,  pct:  1.75,  cap: 1_940_000_000_000),
        RawStock(symbol: "META",  name: "Meta Platforms Inc.",    exchange: "NASDAQ", price: 502.30, change: -8.40,  pct: -1.64,  cap: 1_280_000_000_000),
        RawStock(symbol: "NVDA",  name: "NVIDIA Corp.",           exchange: "NASDAQ", price: 875.40, change: 24.60,  pct:  2.89,  cap: 2_150_000_000_000),
        RawStock(symbol: "TSLA",  name: "Tesla Inc.",             exchange: "NASDAQ", price: 248.50, change: -5.30,  pct: -2.09,  cap:   790_000_000_000),
        RawStock(symbol: "JPM",   name: "JPMorgan Chase & Co.",   exchange: "NYSE",   price: 198.40, change:  1.10,  pct:  0.56,  cap:   570_000_000_000),
        RawStock(symbol: "V",     name: "Visa Inc.",              exchange: "NYSE",   price: 272.80, change:  0.60,  pct:  0.22,  cap:   550_000_000_000),
        RawStock(symbol: "JNJ",   name: "Johnson & Johnson",      exchange: "NYSE",   price: 152.60, change: -0.80,  pct: -0.52,  cap:   367_000_000_000),
    ]
}
