import Foundation
import os

/// アプリ全体の構造化ログ出力ユーティリティ
enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.shirokumacamp.yomichisafety"

    static let location = Logger(subsystem: subsystem, category: "Location")
    static let audio = Logger(subsystem: subsystem, category: "Audio")
    static let map = Logger(subsystem: subsystem, category: "Map")
    static let store = Logger(subsystem: subsystem, category: "StoreKit")
    static let storage = Logger(subsystem: subsystem, category: "Storage")
    static let general = Logger(subsystem: subsystem, category: "General")
}
