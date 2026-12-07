import XCTest
@testable import YomichiSafety

final class StoreAndModelTests: XCTestCase {
    func testStoreEntitlementLogic() {
        XCTAssertTrue(StoreKitService.isEntitled(productIDs: [StoreKitService.proLifetimeProductID]))
        XCTAssertFalse(StoreKitService.isEntitled(productIDs: ["com.example.other"]))
        XCTAssertFalse(StoreKitService.isEntitled(productIDs: []))
    }

    func testFakeCallAudioFileResolutionAndFormatting() {
        XCTAssertEqual(
            FakeCallManager.localizedAudioFileName(baseName: "voice_brother", locale: Locale(identifier: "ja_JP")),
            "voice_brother"
        )
        XCTAssertEqual(
            FakeCallManager.localizedAudioFileName(baseName: "voice_brother", locale: Locale(identifier: "en_US")),
            "voice_brother_en"
        )
        XCTAssertEqual(FakeCallManager.formatElapsedTime(0), "00:00")
        XCTAssertEqual(FakeCallManager.formatElapsedTime(65), "01:05")
        XCTAssertEqual(FakeCallManager.formatElapsedTime(-5), "00:00")
    }

    func testEmergencyShareHelperSMSURL() {
        XCTAssertNil(EmergencyShareHelper.smsURL(phoneNumber: "   ", message: "Help"))
        let url = EmergencyShareHelper.smsURL(phoneNumber: "09012345678", message: "Test location")
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.scheme, "sms")
    }

    func testEvidenceLogFileURL() {
        let log = EvidenceLog(fileName: "rec_test.m4a", latitude: 35.68, longitude: 139.76)
        XCTAssertTrue(log.fileURL.path.hasSuffix("/Documents/rec_test.m4a"))
    }

    func testFakeCallVoiceAndDelayProFlags() {
        XCTAssertFalse(FakeCallVoice.brother.isProOnly)
        XCTAssertTrue(FakeCallVoice.fatherCar.isProOnly)
        XCTAssertTrue(FakeCallVoice.strongGuard.isProOnly)

        XCTAssertFalse(FakeCallDelayOption.immediate.isProOnly)
        XCTAssertTrue(FakeCallDelayOption.tenSeconds.isProOnly)
        XCTAssertTrue(FakeCallDelayOption.thirtySeconds.isProOnly)
        XCTAssertTrue(FakeCallDelayOption.sixtySeconds.isProOnly)

        for voice in FakeCallVoice.allCases {
            XCTAssertFalse(voice.localizedScript.isEmpty)
        }
    }

    func testSavedRouteEvaluationModel() {
        let evaluation = SavedRouteEvaluation(
            originName: "渋谷駅",
            destinationName: "テスト物件",
            distanceMeters: 650,
            expectedMinutes: 8,
            nearbySpotCount: 5,
            rank: .rankB
        )
        XCTAssertEqual(evaluation.rank, .rankB)
        XCTAssertEqual(evaluation.distanceMeters, 650)
    }

    func testAdMobTestUnitIDFormat() {
        XCTAssertTrue(AdMobService.testBannerAdUnitID.hasPrefix("ca-app-pub-"))
        XCTAssertFalse(AdMobService.activeBannerAdUnitID.isEmpty)
    }

    @MainActor
    func testCloudBackupProActivationRule() {
        let suiteName = "test.cloudbackup.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(true, forKey: CloudBackupService.backupEnabledKey)
        XCTAssertFalse(CloudBackupService.isBackupActive(isPro: false, defaults: defaults))
        XCTAssertTrue(CloudBackupService.isBackupActive(isPro: true, defaults: defaults))

        defaults.set(false, forKey: CloudBackupService.backupEnabledKey)
        XCTAssertFalse(CloudBackupService.isBackupActive(isPro: true, defaults: defaults))
    }
}
