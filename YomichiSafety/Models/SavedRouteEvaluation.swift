import Foundation
import SwiftData

/// 保存されたルート診断結果（複数物件の比較用 SwiftData モデル）
@Model
final class SavedRouteEvaluation {
    var id: UUID
    var createdAt: Date
    var originName: String
    var destinationName: String
    var distanceMeters: Int
    var expectedMinutes: Int
    var nearbySpotCount: Int
    var rankRawValue: String

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        originName: String,
        destinationName: String,
        distanceMeters: Int,
        expectedMinutes: Int,
        nearbySpotCount: Int,
        rank: RouteSafetyRank
    ) {
        self.id = id
        self.createdAt = createdAt
        self.originName = originName
        self.destinationName = destinationName
        self.distanceMeters = distanceMeters
        self.expectedMinutes = expectedMinutes
        self.nearbySpotCount = nearbySpotCount
        self.rankRawValue = rank.rawValue
    }

    var rank: RouteSafetyRank {
        RouteSafetyRank(rawValue: rankRawValue) ?? .rankD
    }
}
