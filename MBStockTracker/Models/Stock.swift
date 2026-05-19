//
//  Stock.swift
//  MBStockTracker
//
//  Created by Sultangazy Bukharbay on 17.05.2026.
//

import Foundation

// MARK: - Finnhub API Response Types

/// GET /quote  { c, d, dp, h, l, o, pc, t }
struct FinnhubQuote: Decodable {
    let c: Double   // current price
    let d: Double   // change
    let dp: Double  // change percent
    let h: Double   // day high
    let l: Double   // day low
    let o: Double   // open
    let pc: Double  // previous close
    let t: Int      // timestamp
}

/// GET /stock/profile2
struct FinnhubProfile: Decodable {
    let ticker: String?
    let name: String?
    let exchange: String?
    let finnhubIndustry: String?
    let logo: String?
    let marketCapitalization: Double?  // in millions USD
    let currency: String?
    let country: String?
    let weburl: String?
    let gsector: String?
    let description: String?
}

/// GET /stock/metric?metric=all
struct FinnhubMetricsResponse: Decodable {
    let metric: FinnhubMetrics?
}

struct FinnhubMetrics: Decodable {
    let weekHigh52: Double?
    let weekLow52: Double?
    let beta: Double?
    let peBasicExclExtraTTM: Double?
    let dividendYieldIndicatedAnnual: Double?
    let revenueGrowth3Y: Double?
    let epsGrowth3Y: Double?
    let roeTTM: Double?
    let grossMarginTTM: Double?
    let operatingMarginTTM: Double?

    enum CodingKeys: String, CodingKey {
        case weekHigh52 = "52WeekHigh"
        case weekLow52  = "52WeekLow"
        case beta
        case peBasicExclExtraTTM
        case dividendYieldIndicatedAnnual
        case revenueGrowth3Y
        case epsGrowth3Y
        case roeTTM
        case grossMarginTTM
        case operatingMarginTTM
    }
}

/// GET /recommendation-trends  (array, first = most recent)
struct FinnhubRecommendation: Decodable {
    let buy: Int?
    let hold: Int?
    let sell: Int?
    let strongBuy: Int?
    let strongSell: Int?
    let period: String?
}

// MARK: - App Domain Models

struct Stock: Identifiable {
    let id: String
    let symbol: String
    let name: String
    let price: Double
    let priceFormatted: String
    let change: Double
    let changeFormatted: String
    let changePercent: Double
    let changePercentFormatted: String
    let high: Double
    let highFormatted: String
    let low: Double
    let lowFormatted: String
    let open: Double
    let openFormatted: String
    let previousClose: Double
    let previousCloseFormatted: String
    let marketCap: Double?
    let marketCapFormatted: String?
    let currency: String
    let exchange: String

    var isPositive: Bool { change >= 0 }

    static func from(symbol: String, quote: FinnhubQuote, profile: FinnhubProfile?) -> Stock {
        let capRaw = profile?.marketCapitalization.map { $0 * 1_000_000 }
        return Stock(
            id: symbol,
            symbol: symbol,
            name: profile?.name ?? symbol,
            price: quote.c,
            priceFormatted:         Self.fmt(quote.c),
            change: quote.d,
            changeFormatted:        Self.fmtSigned(quote.d),
            changePercent: quote.dp,
            changePercentFormatted: String(format: "%+.2f%%", quote.dp),
            high: quote.h,
            highFormatted:          Self.fmt(quote.h),
            low: quote.l,
            lowFormatted:           Self.fmt(quote.l),
            open: quote.o,
            openFormatted:          Self.fmt(quote.o),
            previousClose: quote.pc,
            previousCloseFormatted: Self.fmt(quote.pc),
            marketCap:              capRaw,
            marketCapFormatted:     capRaw.map(Self.formatLarge),
            currency: profile?.currency ?? "USD",
            exchange: profile?.exchange ?? "--"
        )
    }

    private static func fmt(_ v: Double) -> String { String(format: "%.2f", v) }
    private static func fmtSigned(_ v: Double) -> String { String(format: "%+.2f", v) }
    static func formatLarge(_ v: Double) -> String {
        switch v {
        case 1_000_000_000_000...: return String(format: "%.2fT", v / 1_000_000_000_000)
        case 1_000_000_000...:     return String(format: "%.2fB", v / 1_000_000_000)
        case 1_000_000...:         return String(format: "%.2fM", v / 1_000_000)
        default:                   return String(format: "%.0f", v)
        }
    }
}

struct StockDetail {
    let stock: Stock
    let week52High: String
    let week52Low: String
    let beta: String
    let peRatio: String
    let dividendYield: String
    let sector: String
    let industry: String
    let description: String
    let website: String
    let country: String
    let grossMargin: String
    let operatingMargin: String
    let revenueGrowth: String
    let epsGrowth: String
    let roe: String
    let analystRating: String
    let buyCount: Int
    let holdCount: Int
    let sellCount: Int

    static func from(
        stock: Stock,
        profile: FinnhubProfile?,
        metrics: FinnhubMetrics?,
        recommendations: [FinnhubRecommendation]
    ) -> StockDetail {

        func pct(_ v: Double?) -> String {
            guard let v else { return "--" }
            return String(format: "%.2f%%", v)
        }
        func dbl(_ v: Double?) -> String {
            guard let v else { return "--" }
            return String(format: "%.2f", v)
        }

        let rec   = recommendations.first
        let buy   = (rec?.buy ?? 0) + (rec?.strongBuy ?? 0)
        let hold  = rec?.hold ?? 0
        let sell  = (rec?.sell ?? 0) + (rec?.strongSell ?? 0)
        let total = buy + hold + sell
        let rating: String = {
            guard total > 0 else { return "--" }
            let score = Double(buy * 2 + hold) / Double(total * 2)
            switch score {
            case 0.65...: return "Strong Buy"
            case 0.5...:  return "Buy"
            case 0.35...: return "Hold"
            case 0.2...:  return "Sell"
            default:      return "Strong Sell"
            }
        }()

        return StockDetail(
            stock:           stock,
            week52High:      dbl(metrics?.weekHigh52),
            week52Low:       dbl(metrics?.weekLow52),
            beta:            dbl(metrics?.beta),
            peRatio:         dbl(metrics?.peBasicExclExtraTTM),
            dividendYield:   pct(metrics?.dividendYieldIndicatedAnnual),
            sector:          profile?.gsector ?? "--",
            industry:        profile?.finnhubIndustry ?? "--",
            description:     profile?.description ?? "No description available.",
            website:         profile?.weburl ?? "--",
            country:         profile?.country ?? "--",
            grossMargin:     pct(metrics?.grossMarginTTM),
            operatingMargin: pct(metrics?.operatingMarginTTM),
            revenueGrowth:   pct(metrics?.revenueGrowth3Y),
            epsGrowth:       pct(metrics?.epsGrowth3Y),
            roe:             pct(metrics?.roeTTM),
            analystRating:   rating,
            buyCount:        buy,
            holdCount:       hold,
            sellCount:       sell
        )
    }
}
