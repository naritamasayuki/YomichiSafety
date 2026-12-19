import SwiftUI
import MapKit
import SwiftData

/// ルート診断画面（最寄り駅〜物件の徒歩ルート安心度A〜D判定＋複数物件比較保存）
struct RouteCheckView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedRouteEvaluation.createdAt, order: .reverse) private var savedRoutes: [SavedRouteEvaluation]

    @State private var originQuery = ""
    @State private var destinationQuery = ""
    @State private var routeService = RouteSafetyService()
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var showSavedList = false
    @State private var showProUpgradeSheet = false
    @State private var proSheetTriggeredByLimit = false
    @AppStorage("route_check_total_completed_count") private var totalCompletedCount = 0

    let storeKit: StoreKitService
    var adMob: AdMobService = AdMobService()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                formSection

                if let error = routeService.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }

                if let result = routeService.result {
                    resultSummaryCard(result)
                    routeMap(result)
                } else if !savedRoutes.isEmpty {
                    savedRoutesComparisonList
                } else {
                    ContentUnavailableView(
                        String(localized: "route_empty_title"),
                        systemImage: "figure.walk.motion",
                        description: Text(String(localized: "route_empty_description"))
                    )
                }

                if !storeKit.isProPurchased {
                    AdBannerView()
                        .padding(.horizontal)
                        .padding(.vertical, 6)
                }
            }
            .navigationTitle(String(localized: "tab_route"))
            .toolbar {
                if !savedRoutes.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showSavedList = true
                        } label: {
                            Label(String(localized: "route_compare_list"), systemImage: "list.bullet.rectangle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showSavedList) {
                NavigationStack {
                    savedRoutesComparisonList
                        .navigationTitle(String(localized: "route_compare_list"))
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(String(localized: "common_ok")) { showSavedList = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheet(
                    storeKit: storeKit,
                    triggeredByLimitReached: proSheetTriggeredByLimit
                )
            }
            .task {
                if !storeKit.isProPurchased {
                    await adMob.loadInterstitialIfNeeded(isPro: false)
                }
            }
        }
    }

    private var formSection: some View {
        VStack(spacing: 10) {
            TextField(String(localized: "route_origin_placeholder"), text: $originQuery)
                .textFieldStyle(.roundedBorder)

            TextField(String(localized: "route_destination_placeholder"), text: $destinationQuery)
                .textFieldStyle(.roundedBorder)

            HStack {
                if !storeKit.isProPurchased {
                    let remaining = routeService.remainingFreeChecks(isPro: false)
                    if remaining == 0 {
                        Button {
                            proSheetTriggeredByLimit = true
                            showProUpgradeSheet = true
                        } label: {
                            Label(String(localized: "route_unlock_unlimited_button"), systemImage: "crown.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                        }
                    } else {
                        Text(String(format: String(localized: "route_free_remaining_format"), remaining))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button {
                    if !routeService.canPerformCheck(isPro: storeKit.isProPurchased) {
                        proSheetTriggeredByLimit = true
                        showProUpgradeSheet = true
                        return
                    }
                    Task {
                        await routeService.evaluateRoute(
                            originQuery: originQuery,
                            destinationQuery: destinationQuery,
                            isPro: storeKit.isProPurchased
                        )
                        if let result = routeService.result {
                            saveEvaluation(result)
                            handlePostRouteEvaluation()
                        }
                    }
                } label: {
                    if routeService.isCalculating {
                        ProgressView()
                    } else {
                        Text(String(localized: "route_evaluate_button"))
                            .bold()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(originQuery.trimmingCharacters(in: .whitespaces).isEmpty
                          || destinationQuery.trimmingCharacters(in: .whitespaces).isEmpty
                          || routeService.isCalculating)
            }
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }

    /// ルート診断完了後に頻度上限付きインタースティシャルおよび無料回数使い切り時のPro訴求を制御
    private func handlePostRouteEvaluation() {
        guard !storeKit.isProPurchased else { return }
        totalCompletedCount += 1
        let reachedLimit = routeService.remainingFreeChecks(isPro: false) == 0

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.8))
            adMob.presentRouteInterstitialIfEligible(
                isPro: storeKit.isProPurchased,
                completedCount: totalCompletedCount
            ) {
                if reachedLimit, !storeKit.isProPurchased {
                    proSheetTriggeredByLimit = true
                    showProUpgradeSheet = true
                }
            }
        }
    }

    private func resultSummaryCard(_ result: RouteSafetyResult) -> some View {
        HStack(spacing: 16) {
            Text(result.rank.rawValue)
                .font(.system(size: 36, weight: .black))
                .frame(width: 60, height: 60)
                .background(result.rank.badgeColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 4) {
                Text(result.rank.localizedSummary)
                    .font(.headline)
                let distanceMeters = Int(result.route.distance)
                let minutes = max(1, Int(result.route.expectedTravelTime / 60))
                Text(String(format: String(localized: "route_metrics_format"), distanceMeters, minutes, result.nearbySpots.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(.regularMaterial)
    }

    private func routeMap(_ result: RouteSafetyResult) -> some View {
        Map(position: $cameraPosition) {
            MapPolyline(result.route.polyline)
                .stroke(.blue, lineWidth: 5)

            ForEach(result.nearbySpots) { spot in
                Marker(spot.name, systemImage: spot.category.systemImageName, coordinate: spot.coordinate)
                    .tint(spot.category.tintColor)
            }
        }
        .onChange(of: result.id) { _, _ in
            cameraPosition = .rect(result.route.polyline.boundingMapRect)
        }
    }

    private var savedRoutesComparisonList: some View {
        List {
            Section {
                ForEach(savedRoutes) { item in
                    HStack(spacing: 12) {
                        Text(item.rank.rawValue)
                            .font(.title2.bold())
                            .frame(width: 42, height: 42)
                            .background(item.rank.badgeColor)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(item.originName) → \(item.destinationName)")
                                .font(.headline)
                            Text(String(format: String(localized: "route_metrics_format"), item.distanceMeters, item.expectedMinutes, item.nearbySpotCount))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete(perform: deleteSavedRoutes)
            } header: {
                Text(String(localized: "route_saved_history_header"))
            }
        }
    }

    private func saveEvaluation(_ result: RouteSafetyResult) {
        let evaluation = SavedRouteEvaluation(
            originName: result.originName,
            destinationName: result.destinationName,
            distanceMeters: Int(result.route.distance),
            expectedMinutes: max(1, Int(result.route.expectedTravelTime / 60)),
            nearbySpotCount: result.nearbySpots.count,
            rank: result.rank
        )
        modelContext.insert(evaluation)
        // 無料版は最新1件のみ比較保存、Pro版は無制限保存
        if !storeKit.isProPurchased {
            let existing = savedRoutes
            for old in existing {
                modelContext.delete(old)
            }
        }
        try? modelContext.save()
    }

    private func deleteSavedRoutes(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(savedRoutes[index])
        }
        try? modelContext.save()
    }
}
