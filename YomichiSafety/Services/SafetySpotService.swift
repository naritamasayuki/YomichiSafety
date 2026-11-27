import Foundation
import MapKit
import Observation

/// MKLocalSearch を利用して周辺の駆け込みスポットを検索するサービス
@Observable
@MainActor
final class SafetySpotService {
    var spots: [SafetySpot] = []
    var isSearching = false
    var errorMessage: String?

    /// 指定領域周辺の駆け込みスポットを検索する
    func searchNearbySpots(center: CLLocationCoordinate2D, radiusMeters: CLLocationDistance = 1200) async {
        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        let region = MKCoordinateRegion(
            center: center,
            latitudinalMeters: radiusMeters * 2,
            longitudinalMeters: radiusMeters * 2
        )

        var collected: [SafetySpot] = []
        var seenIDs = Set<String>()

        await withTaskGroup(of: [SafetySpot].self) { group in
            for category in SafetySpotCategory.allCases {
                group.addTask {
                    await Self.performSearch(category: category, region: region)
                }
            }

            for await categorySpots in group {
                for spot in categorySpots where !seenIDs.contains(spot.id) {
                    seenIDs.insert(spot.id)
                    collected.append(spot)
                }
            }
        }

        spots = collected
        AppLogger.map.info("駆け込みスポット検索完了: \(collected.count)件")
    }

    private static func performSearch(category: SafetySpotCategory, region: MKCoordinateRegion) async -> [SafetySpot] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = category.searchQuery
        request.region = region
        request.resultTypes = .pointOfInterest

        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            return response.mapItems.prefix(15).map { SafetySpot(mapItem: $0, category: category) }
        } catch {
            AppLogger.map.warning("スポット検索失敗(\(category.rawValue)): \(error.localizedDescription)")
            return []
        }
    }
}
