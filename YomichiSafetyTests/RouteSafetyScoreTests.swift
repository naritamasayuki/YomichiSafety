import XCTest
import MapKit
@testable import YomichiSafety

final class RouteSafetyScoreTests: XCTestCase {
    func testCalculateRankBoundaries() {
        let (rankA, _) = RouteSafetyService.calculateRank(spotCount: 8, routeDistanceMeters: 1000)
        XCTAssertEqual(rankA, .rankA)

        let (rankB, _) = RouteSafetyService.calculateRank(spotCount: 4, routeDistanceMeters: 1000)
        XCTAssertEqual(rankB, .rankB)

        let (rankC, _) = RouteSafetyService.calculateRank(spotCount: 2, routeDistanceMeters: 1000)
        XCTAssertEqual(rankC, .rankC)

        let (rankD, _) = RouteSafetyService.calculateRank(spotCount: 0, routeDistanceMeters: 1000)
        XCTAssertEqual(rankD, .rankD)
    }

    func testFilterSpotsNearRoute() {
        var coords = [
            CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
            CLLocationCoordinate2D(latitude: 35.6820, longitude: 139.7671)
        ]
        let polyline = MKPolyline(coordinates: &coords, count: coords.count)

        let nearItem = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: 35.6815, longitude: 139.7672)))
        nearItem.name = "Near Convenience Store"
        let nearSpot = SafetySpot(mapItem: nearItem, category: .convenienceStore)

        let farItem = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: 35.6900, longitude: 139.7800)))
        farItem.name = "Far Convenience Store"
        let farSpot = SafetySpot(mapItem: farItem, category: .convenienceStore)

        let filtered = RouteSafetyService.filterSpotsNearRoute(
            spots: [nearSpot, farSpot],
            polyline: polyline,
            maxDistanceMeters: 100
        )
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.name, "Near Convenience Store")
    }

    @MainActor
    func testDailyFreeLimit() {
        let suiteName = "test.routesafety.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let service = RouteSafetyService(defaults: defaults)
        XCTAssertEqual(service.remainingFreeChecks(isPro: false), 3)
        XCTAssertTrue(service.canPerformCheck(isPro: false))
        XCTAssertEqual(service.remainingFreeChecks(isPro: true), Int.max)
    }
}
