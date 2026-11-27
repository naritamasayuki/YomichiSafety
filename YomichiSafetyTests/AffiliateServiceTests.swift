import XCTest
@testable import YomichiSafety

final class AffiliateServiceTests: XCTestCase {
    func testJapanLocaleGeneratesAssociateTag() {
        let url = AffiliateService.amazonSearchURL(for: "防犯ブザー", locale: Locale(identifier: "ja_JP"))
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host, "www.amazon.co.jp")

        let components = URLComponents(url: url!, resolvingAgainstBaseURL: false)
        let tag = components?.queryItems?.first(where: { $0.name == "tag" })?.value
        let keyword = components?.queryItems?.first(where: { $0.name == "k" })?.value
        XCTAssertEqual(tag, "shirokumacamp-22")
        XCTAssertEqual(keyword, "防犯ブザー")
    }

    func testUSLocaleUsesAmazonComWithoutJapanTag() {
        let url = AffiliateService.amazonSearchURL(for: "personal alarm", locale: Locale(identifier: "en_US"))
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host, "www.amazon.com")

        let components = URLComponents(url: url!, resolvingAgainstBaseURL: false)
        let tag = components?.queryItems?.first(where: { $0.name == "tag" })?.value
        XCTAssertNil(tag)
    }
}
