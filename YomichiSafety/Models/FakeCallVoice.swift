import Foundation

/// ダミー電話のボイスパターン
enum FakeCallVoice: String, CaseIterable, Identifiable {
    case brother
    case fatherCar
    case strongGuard

    var id: String { rawValue }

    var isProOnly: Bool {
        switch self {
        case .brother: return false
        case .fatherCar, .strongGuard: return true
        }
    }

    var baseAudioFileName: String {
        switch self {
        case .brother: return "voice_brother"
        case .fatherCar: return "voice_father_car"
        case .strongGuard: return "voice_strong_guard"
        }
    }

    var localizedCallerName: String {
        switch self {
        case .brother: return String(localized: "fake_call_caller_brother")
        case .fatherCar: return String(localized: "fake_call_caller_father")
        case .strongGuard: return String(localized: "fake_call_caller_guard")
        }
    }

    var localizedSubtitle: String {
        switch self {
        case .brother: return String(localized: "fake_call_desc_brother")
        case .fatherCar: return String(localized: "fake_call_desc_father")
        case .strongGuard: return String(localized: "fake_call_desc_guard")
        }
    }

    /// どんな会話をするか文字で確認できる台本テキスト
    var localizedScript: String {
        switch self {
        case .brother: return String(localized: "fake_call_script_brother")
        case .fatherCar: return String(localized: "fake_call_script_father")
        case .strongGuard: return String(localized: "fake_call_script_guard")
        }
    }
}

/// ダミー電話の着信タイマー選択肢
enum FakeCallDelayOption: Int, CaseIterable, Identifiable {
    case immediate = 0
    case tenSeconds = 10
    case thirtySeconds = 30
    case sixtySeconds = 60

    var id: Int { rawValue }

    var isProOnly: Bool {
        self != .immediate
    }

    var localizedTitle: String {
        switch self {
        case .immediate: return String(localized: "fake_call_delay_now")
        case .tenSeconds: return String(localized: "fake_call_delay_10s")
        case .thirtySeconds: return String(localized: "fake_call_delay_30s")
        case .sixtySeconds: return String(localized: "fake_call_delay_60s")
        }
    }
}
