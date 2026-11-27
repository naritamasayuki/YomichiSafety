import SwiftUI
import MapKit
import SwiftData

/// ホーム画面：現在地周辺の駆け込みスポット表示＋緊急アクションバー＋ヒヤリハットメモ
struct SafetyMapView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Query(sort: \NearMissMemo.createdAt, order: .reverse) private var memos: [NearMissMemo]
    @AppStorage("emergency_contact_phone") private var emergencyPhone = ""

    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var spotService = SafetySpotService()
    @State private var videoRecorder = EmergencyVideoRecorderService()
    @State private var selectedSpot: SafetySpot?
    @State private var showRecordingModal = false
    @State private var showVideoRecordingModal = false
    @State private var showFakeCallLauncher = false
    @State private var showFakeCallModal = false
    @State private var selectedFakeCallVoice: FakeCallVoice = .brother
    @State private var pendingCallCountdown: Int?
    @State private var fakeCallTimerTask: Task<Void, Never>?
    @State private var showAddMemoSheet = false
    @State private var showShareSheet = false
    @State private var alertMessage: String?

    let locationService: LocationService
    let recorder: EmergencyRecorderService
    let buzzer: SafetyBuzzerService
    let storeKit: StoreKitService

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $position, selection: $selectedSpot) {
                    UserAnnotation()

                    ForEach(spotService.spots) { spot in
                        Marker(spot.name, systemImage: spot.category.systemImageName, coordinate: spot.coordinate)
                            .tint(spot.category.tintColor)
                            .tag(spot)
                    }

                    ForEach(memos) { memo in
                        Annotation(
                            memo.title,
                            coordinate: CLLocationCoordinate2D(latitude: memo.latitude, longitude: memo.longitude)
                        ) {
                            Image(systemName: memo.category.systemImageName)
                                .padding(6)
                                .background(Color.purple)
                                .foregroundStyle(.white)
                                .clipShape(Circle())
                        }
                    }
                }
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
                .ignoresSafeArea(edges: .top)

                VStack(spacing: 8) {
                    if let remaining = pendingCallCountdown {
                        HStack {
                            Image(systemName: "phone.badge.waveform")
                            Text(String(format: String(localized: "fake_call_countdown_format"), remaining))
                                .font(.caption.bold())
                            Spacer()
                            Button(String(localized: "common_cancel")) {
                                cancelPendingFakeCall()
                            }
                            .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.9))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    if let spot = selectedSpot {
                        spotDetailCard(spot)
                    }

                    if !storeKit.isProPurchased {
                        adBannerPlaceholder
                    }

                    emergencyActionBar
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
            .navigationTitle(String(localized: "tab_map"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task { await refreshNearbySpots() }
                    } label: {
                        if spotService.isSearching {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .accessibilityLabel(String(localized: "map_refresh_spots"))
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddMemoSheet = true
                    } label: {
                        Label(String(localized: "map_add_memo"), systemImage: "pin.fill")
                    }
                }
            }
            .onAppear {
                locationService.requestPermissionAndStart()
                Task { await refreshNearbySpots() }
            }
            .fullScreenCover(isPresented: $showRecordingModal) {
                EmergencyRecordingView(
                    recorder: recorder,
                    currentAddress: locationService.currentAddress,
                    isPro: storeKit.isProPurchased,
                    onStop: {
                        if let log = recorder.stopRecording() {
                            saveEvidenceLog(log)
                        }
                    }
                )
            }
            .fullScreenCover(isPresented: $showFakeCallModal) {
                FakeCallView(
                    callerName: selectedFakeCallVoice.localizedCallerName,
                    audioFileName: selectedFakeCallVoice.baseAudioFileName
                )
            }
            .fullScreenCover(isPresented: $showVideoRecordingModal) {
                EmergencyVideoRecordingView(
                    videoRecorder: videoRecorder,
                    coordinate: locationService.currentLocation?.coordinate,
                    currentAddress: locationService.currentAddress,
                    isPro: storeKit.isProPurchased,
                    onSaved: { log in
                        saveEvidenceLog(log)
                    }
                )
            }
            .sheet(isPresented: $showFakeCallLauncher) {
                FakeCallLauncherSheet(isPro: storeKit.isProPurchased) { voice, delay in
                    scheduleFakeCall(voice: voice, delay: delay)
                }
            }
            .sheet(isPresented: $showAddMemoSheet) {
                AddNearMissMemoSheet(
                    coordinate: locationService.currentLocation?.coordinate
                        ?? CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
                    address: locationService.currentAddress
                )
            }
            .sheet(isPresented: $showShareSheet) {
                let text = EmergencyShareHelper.shareMessage(
                    coordinate: locationService.currentLocation?.coordinate,
                    address: locationService.currentAddress
                )
                ActivityShareSheet(items: [text])
            }
            .alert(String(localized: "alert_notice_title"), isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button(String(localized: "common_ok"), role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var emergencyActionBar: some View {
        HStack(spacing: 8) {
            // 記録モード（録音）
            Button {
                startEmergencyRecording()
            } label: {
                actionButtonLabel(
                    title: String(localized: "action_record"),
                    systemImage: "mic.fill",
                    color: .red
                )
            }

            // 記録モード（動画）
            Button {
                startEmergencyVideoRecording()
            } label: {
                actionButtonLabel(
                    title: String(localized: "action_video"),
                    systemImage: "video.fill",
                    color: .pink
                )
            }

            // 撃退モード（ブザー＋ライト）
            Button {
                toggleBuzzer()
            } label: {
                actionButtonLabel(
                    title: buzzer.isActive ? String(localized: "action_buzzer_stop") : String(localized: "action_buzzer"),
                    systemImage: buzzer.isActive ? "speaker.slash.fill" : "megaphone.fill",
                    color: buzzer.isActive ? .yellow : .orange
                )
            }

            // ダミー電話（ボイス＆タイマー選択）
            Button {
                if buzzer.isActive { buzzer.stop() }
                showFakeCallLauncher = true
            } label: {
                actionButtonLabel(
                    title: String(localized: "action_fake_call"),
                    systemImage: "phone.fill",
                    color: .blue
                )
            }

            // 現在地共有
            Button {
                triggerEmergencyShare()
            } label: {
                actionButtonLabel(
                    title: String(localized: "action_share_location"),
                    systemImage: "location.fill",
                    color: .green
                )
            }
        }
        .padding(10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(radius: 6)
    }

    private func actionButtonLabel(title: String, systemImage: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.title3)
            Text(title)
                .font(.caption2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.9))
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func spotDetailCard(_ spot: SafetySpot) -> some View {
        HStack {
            Image(systemName: spot.category.systemImageName)
                .foregroundStyle(spot.category.tintColor)
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(spot.name)
                    .font(.headline)
                Text(spot.address.isEmpty ? spot.category.localizedTitle : spot.address)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                selectedSpot = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var adBannerPlaceholder: some View {
        HStack {
            Text("AD")
                .font(.caption2.bold())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 4))
            Text(String(localized: "map_ad_banner_promo"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func refreshNearbySpots() async {
        let center = locationService.currentLocation?.coordinate
            ?? CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671)
        await spotService.searchNearbySpots(center: center)
    }

    private func startEmergencyRecording() {
        // 排他制御：ブザーが鳴っていれば停止
        if buzzer.isActive {
            buzzer.stop()
        }
        Task {
            let started = await recorder.startRecording(
                coordinate: locationService.currentLocation?.coordinate,
                address: locationService.currentAddress,
                isPro: storeKit.isProPurchased,
                onAutoFinish: { log in
                    if let log {
                        saveEvidenceLog(log)
                    }
                    showRecordingModal = false
                    alertMessage = String(localized: "rec_free_limit_reached")
                }
            )
            if started {
                showRecordingModal = true
            } else if let error = recorder.errorMessage {
                alertMessage = error
            }
        }
    }

    private func toggleBuzzer() {
        // 排他制御：録音・録画中はブザーを起動しない
        if recorder.isRecording || videoRecorder.isRecording {
            alertMessage = String(localized: "error_buzzer_blocked_by_recording")
            return
        }
        buzzer.toggle()
        if let error = buzzer.errorMessage {
            alertMessage = error
        }
    }

    private func startEmergencyVideoRecording() {
        if buzzer.isActive {
            buzzer.stop()
        }
        Task {
            let ready = await videoRecorder.prepareSession()
            if ready {
                showVideoRecordingModal = true
            } else if let error = videoRecorder.errorMessage {
                alertMessage = error
            }
        }
    }

    private func scheduleFakeCall(voice: FakeCallVoice, delay: FakeCallDelayOption) {
        cancelPendingFakeCall()
        selectedFakeCallVoice = voice

        if delay == .immediate {
            showFakeCallModal = true
            return
        }

        pendingCallCountdown = delay.rawValue
        fakeCallTimerTask = Task {
            for remaining in stride(from: delay.rawValue, through: 1, by: -1) {
                if Task.isCancelled { return }
                pendingCallCountdown = remaining
                try? await Task.sleep(for: .seconds(1))
            }
            if !Task.isCancelled {
                pendingCallCountdown = nil
                showFakeCallModal = true
            }
        }
    }

    private func cancelPendingFakeCall() {
        fakeCallTimerTask?.cancel()
        fakeCallTimerTask = nil
        pendingCallCountdown = nil
    }

    private func triggerEmergencyShare() {
        let message = EmergencyShareHelper.shareMessage(
            coordinate: locationService.currentLocation?.coordinate,
            address: locationService.currentAddress
        )
        if !emergencyPhone.isEmpty, let smsURL = EmergencyShareHelper.smsURL(phoneNumber: emergencyPhone, message: message) {
            openURL(smsURL)
        } else {
            showShareSheet = true
        }
    }

    private func saveEvidenceLog(_ log: EvidenceLog) {
        modelContext.insert(log)
        do {
            try modelContext.save()
            EmergencyRecorderService.enforceFreeRetentionLimit(
                modelContext: modelContext,
                isPro: storeKit.isProPurchased
            )
        } catch {
            AppLogger.storage.error("証拠ログ保存エラー: \(error.localizedDescription)")
        }
    }
}

/// ヒヤリハットメモ追加シート
private struct AddNearMissMemoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title = ""
    @State private var detail = ""
    @State private var category: NearMissCategory = .darkStreet

    let coordinate: CLLocationCoordinate2D
    let address: String

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "memo_section_info")) {
                    TextField(String(localized: "memo_title_placeholder"), text: $title)
                    Picker(String(localized: "memo_category_label"), selection: $category) {
                        ForEach(NearMissCategory.allCases) { item in
                            Label(item.localizedTitle, systemImage: item.systemImageName)
                                .tag(item)
                        }
                    }
                    TextField(String(localized: "memo_detail_placeholder"), text: $detail, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section(String(localized: "memo_section_location")) {
                    Text(address.isEmpty ? String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude) : address)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(String(localized: "map_add_memo"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common_cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common_save")) {
                        let memo = NearMissMemo(
                            title: title.isEmpty ? category.localizedTitle : title,
                            detail: detail,
                            category: category,
                            latitude: coordinate.latitude,
                            longitude: coordinate.longitude,
                            address: address
                        )
                        modelContext.insert(memo)
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

/// UIKit 共有シートラッパー
struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
