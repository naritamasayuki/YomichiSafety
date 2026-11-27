import Foundation
import MapKit
import SwiftUI
import Observation

/// ルート安心度ランク
enum RouteSafetyRank: String, CaseIterable {
    case rankA = "A"
    case rankB = "B"
    case rankC = "C"
    case rankD = "D"

    var localizedSummary: String {
        switch self {
        case .rankA: return String(localized: "route_rank_a_desc")
        case .rankB: return String(localized: "route_rank_b_desc")
        case .rankC: return String(localized: "route_rank_c_desc")
        case .rankD: return String(localized: "route_rank_d_desc")
        }
    }

    var badgeColor: Color {
        switch self {
        case .rankA: return .green
        case .rankB: return .blue
        case .rankC: return .orange
        case .rankD: return .red
        }
    }
}

/// ルート診断結果
struct RouteSafetyResult: Identifiable {
    let id = UUID()
    let originName: String
    let destinationName: String
    let route: MKRoute
    let nearbySpots: [SafetySpot]
    let rank: RouteSafetyRank
    let spotsPerKilometer: Double
}

/// 徒歩ルート検索と周辺スポット密度による安心度スコア計算サービス
@Observable
@MainActor
final class RouteSafetyService {
    static let freeDailyLimit = 3

    var result: RouteSafetyResult?
    var isCalculating = false
    var errorMessage: String?

    private let defaults: UserDefaults
    private let countKey = "route_check_daily_count"
    private let dateKey = "route_check_last_date"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// 本日の残り無料回数
    func remainingFreeChecks(isPro: Bool) -> Int {
        if isPro { return .max }
        resetIfNewDay()
        let used = defaults.integer(forKey: countKey)
        return max(0, Self.freeDailyLimit - used)
    }

    /// 無料版の利用上限チェック
    func canPerformCheck(isPro: Bool) -> Bool {
        isPro || remainingFreeChecks(isPro: false) > 0
    }

    /// 出発地と目的地から徒歩ルートと安全度ランクを算出する
    func evaluateRoute(originQuery: String, destinationQuery: String, isPro: Bool) async {
        guard canPerformCheck(isPro: isPro) else {
            errorMessage = String(localized: "error_route_limit_reached")
            return
        }

        isCalculating = true
        errorMessage = nil
        defer { isCalculating = false }

        do {
            async let originItem = resolvePlace(query: originQuery)
            async let destItem = resolvePlace(query: destinationQuery)
            let (origin, dest) = try await (originItem, destItem)

            let dirRequest = MKDirections.Request()
            dirRequest.source = origin
            dirRequest.destination = dest
            dirRequest.transportType = .walking

            let directions = MKDirections(request: dirRequest)
            let response = try await directions.calculate()

            guard let route = response.routes.first else {
                errorMessage = String(localized: "error_route_not_found")
                return
            }

            // ルート中心周辺で駆け込みスポットを検索
            let midCoordinate = Self.midpoint(of: route.polyline)
            let searchRadius = max(600.0, route.distance * 0.65)
            let spotService = SafetySpotService()
            await spotService.searchNearbySpots(center: midCoordinate, radiusMeters: min(searchRadius, 3000))

            let nearby = Self.filterSpotsNearRoute(spots: spotService.spots, polyline: route.polyline, maxDistanceMeters: 100)
            let (rank, density) = Self.calculateRank(spotCount: nearby.count, routeDistanceMeters: route.distance)

            result = RouteSafetyResult(
                originName: origin.name ?? originQuery,
                destinationName: dest.name ?? destinationQuery,
                route: route,
                nearbySpots: nearby,
                rank: rank,
                spotsPerKilometer: density
            )

            if !isPro {
                incrementUsageCount()
            }
            AppLogger.map.info("ルート診断完了: ランク=\(rank.rawValue), 周辺スポット=\(nearby.count)件")
        } catch {
            AppLogger.map.error("ルート診断エラー: \(error.localizedDescription)")
            errorMessage = String(localized: "error_route_not_found")
        }
    }

    /// ポリラインから100m以内のスポットを抽出する（純粋関数としてユニットテスト可能）
    nonisolated static func filterSpotsNearRoute(
        spots: [SafetySpot],
        polyline: MKPolyline,
        maxDistanceMeters: CLLocationDistance = 100
    ) -> [SafetySpot] {
        let pointCount = polyline.pointCount
        guard pointCount > 0 else { return [] }

        let mapPoints = polyline.points()
        var sampleLocations: [CLLocation] = []
        let step = max(1, pointCount / 40)
        for index in stride(from: 0, to: pointCount, by: step) {
            let coord = mapPoints[index].coordinate
            sampleLocations.append(CLLocation(latitude: coord.latitude, longitude: coord.longitude))
        }
        // 終点も含める
        let lastCoord = mapPoints[pointCount - 1].coordinate
        sampleLocations.append(CLLocation(latitude: lastCoord.latitude, longitude: lastCoord.longitude))

        return spots.filter { spot in
            let spotLocation = CLLocation(latitude: spot.coordinate.latitude, longitude: spot.coordinate.longitude)
            return sampleLocations.contains { $0.distance(from: spotLocation) <= maxDistanceMeters }
        }
    }

    /// スポット数と距離（m）からA〜Dランクを算出する（ユニットテスト可能）
    nonisolated static func calculateRank(spotCount: Int, routeDistanceMeters: CLLocationDistance) -> (RouteSafetyRank, Double) {
        let km = max(0.2, routeDistanceMeters / 1000.0)
        let density = Double(spotCount) / km

        let rank: RouteSafetyRank
        if density >= 6.0 || spotCount >= 8 {
            rank = .rankA
        } else if density >= 3.5 || spotCount >= 4 {
            rank = .rankB
        } else if density >= 1.5 || spotCount >= 2 {
            rank = .rankC
        } else {
            rank = .rankD
        }
        return (rank, density)
    }

    private static func midpoint(of polyline: MKPolyline) -> CLLocationCoordinate2D {
        let count = polyline.pointCount
        guard count > 0 else { return CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671) }
        return polyline.points()[count / 2].coordinate
    }

    private func resolvePlace(query: String) async throws -> MKMapItem {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        let response = try await MKLocalSearch(request: request).start()
        guard let first = response.mapItems.first else {
            throw NSError(domain: "RouteSafetyService", code: 404, userInfo: nil)
        }
        return first
    }

    private func resetIfNewDay() {
        let today = Self.dayString(from: Date())
        if defaults.string(forKey: dateKey) != today {
            defaults.set(today, forKey: dateKey)
            defaults.set(0, forKey: countKey)
        }
    }

    private func incrementUsageCount() {
        resetIfNewDay()
        let current = defaults.integer(forKey: countKey)
        defaults.set(current + 1, forKey: countKey)
    }

    private static func dayString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
