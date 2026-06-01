import LocalAuthentication
import SwiftData
import SwiftUI

struct AppView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query private var settings: [CurrencySettings]
    @Query(sort: \Wheel.sortIndex) private var wheels: [Wheel]
    @Query(sort: \MealRecord.updatedAt, order: .reverse) private var mealRecords: [MealRecord]
    @Query(sort: \ExchangeRateSnapshot.fetchedAt, order: .reverse) private var rates: [ExchangeRateSnapshot]

    @State private var router = AppRouter()
    @State private var shortcutHandoff = ShortcutHandoff.shared
    @State private var selectedTab: AppTab = .wheel
    @State private var isUnlocked = true
    @State private var isAuthenticating = false
    @State private var authenticationMessage: String?

    var body: some View {
        ZStack {
            mainTabs
                .blur(radius: isLocked ? 14 : 0)
                .allowsHitTesting(!isLocked)
                .accessibilityHidden(isLocked)

            if isLocked {
                AppLockScreen(
                    isAuthenticating: isAuthenticating,
                    message: authenticationMessage
                ) {
                    Task { await authenticate() }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isLocked)
        .sheet(item: Binding(
            get: { router.presentedSheet },
            set: { router.presentedSheet = $0 }
        )) { destination in
            switch destination {
            case .settings:
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .environment(router)
        .environment(shortcutHandoff)
        .task {
            SeedData.ensureDefaults(in: modelContext)
            refreshWidgetSnapshot()
            await scheduleBudgetAlertsIfNeeded()
            if appLockEnabled {
                isUnlocked = false
                await authenticate()
            }
        }
        .onChange(of: widgetSnapshotSignature) {
            refreshWidgetSnapshot()
        }
        .onChange(of: budgetAlertSignature) {
            Task { await scheduleBudgetAlertsIfNeeded() }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard appLockEnabled else { return }

            switch newPhase {
            case .active:
                if !isUnlocked {
                    Task { await authenticate() }
                }
            case .background, .inactive:
                isUnlocked = false
                router.presentedSheet = nil
            @unknown default:
                isUnlocked = false
            }
        }
        .onChange(of: appLockEnabled) { _, _ in
            isUnlocked = true
            authenticationMessage = nil
        }
        .onChange(of: shortcutHandoff.spinRequest) { _, request in
            guard request != nil else { return }
            router.presentedSheet = nil
            selectedTab = .wheel
        }
        .onOpenURL { url in
            handleIncomingURL(url)
        }
    }

    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                WheelTabView()
                    .navigationTitle("食光记")
                    .toolbar { SettingsToolbarButton() }
            }
            .tabItem { Label(AppTab.wheel.title, systemImage: AppTab.wheel.symbolName) }
            .tag(AppTab.wheel)

            NavigationStack {
                StatisticsTabView()
                    .navigationTitle("统计")
                    .toolbar { SettingsToolbarButton() }
            }
            .tabItem { Label(AppTab.stats.title, systemImage: AppTab.stats.symbolName) }
            .tag(AppTab.stats)

            NavigationStack {
                HistoryTabView()
                    .navigationTitle("历史")
                    .toolbar { SettingsToolbarButton() }
            }
            .tabItem { Label(AppTab.history.title, systemImage: AppTab.history.symbolName) }
            .tag(AppTab.history)
        }
        .tint(Color.sgjCoral)
    }

    private var appLockEnabled: Bool {
        settings.first?.appLockEnabled == true
    }

    private var isLocked: Bool {
        appLockEnabled && !isUnlocked
    }

    private var widgetSnapshotSignature: String {
        wheels
            .sorted {
                if $0.sortIndex == $1.sortIndex {
                    return $0.title.localizedStandardCompare($1.title) == .orderedAscending
                }
                return $0.sortIndex < $1.sortIndex
            }
            .map { wheel in
                let options = wheel.sortedOptions
                    .map { option in
                        [
                            option.id.uuidString,
                            option.title,
                            option.detail,
                            option.tags.joined(separator: ","),
                            String(option.isEnabled),
                            String(option.sortIndex),
                            String(option.updatedAt.timeIntervalSince1970)
                        ].joined(separator: ":")
                    }
                    .joined(separator: "|")
                return [
                    wheel.id.uuidString,
                    wheel.title,
                    wheel.kindRaw,
                    String(wheel.sortIndex),
                    String(wheel.updatedAt.timeIntervalSince1970),
                    options
                ].joined(separator: "#")
            }
            .joined(separator: ";")
    }

    private var budgetAlertSignature: String {
        guard let settings = settings.first else { return "" }
        let recordSignature = mealRecords
            .map {
                [
                    $0.id.uuidString,
                    String($0.date.timeIntervalSince1970),
                    String($0.updatedAt.timeIntervalSince1970),
                    String($0.originalAmount ?? -1),
                    $0.originalCurrency,
                    String($0.convertedAmount ?? -1),
                    $0.statisticsCurrency
                ].joined(separator: ":")
            }
            .joined(separator: "|")
        let rateSignature = rates
            .map {
                [
                    $0.baseCurrency,
                    $0.targetCurrency,
                    String($0.rate),
                    String($0.fetchedAt.timeIntervalSince1970),
                    String($0.isManual)
                ].joined(separator: ":")
            }
            .joined(separator: "|")

        return [
            String(settings.budgetAlertEnabled),
            String(settings.budgetAlertThreshold),
            settings.statisticsCurrency,
            String(settings.weeklyBudgetAmount ?? -1),
            String(settings.monthlyBudgetAmount ?? -1),
            String(settings.quarterlyBudgetAmount ?? -1),
            settings.budgetAlertSentKeys.joined(separator: ","),
            recordSignature,
            rateSignature
        ].joined(separator: "#")
    }

    private func handleIncomingURL(_ url: URL) {
        guard url.scheme == "bitememo" else { return }
        guard url.host == "spin" else {
            handleTabURL(url)
            return
        }

        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let wheelID = components?.queryItems?
            .first(where: { $0.name == "wheelID" })?
            .value
            .flatMap(UUID.init(uuidString:))
        let rawKind = url.pathComponents.dropFirst().first ?? WheelKind.normal.rawValue
        let wheelKind = WheelKind(rawValue: rawKind) ?? .normal
        router.presentedSheet = nil
        selectedTab = .wheel
        shortcutHandoff.spinRequest = WheelSpinShortcutRequest(wheelKind: wheelKind, wheelID: wheelID)
    }

    private func handleTabURL(_ url: URL) {
        let rawTab = url.host ?? url.pathComponents.dropFirst().first
        switch rawTab {
        case "wheel", AppTab.wheel.rawValue:
            selectedTab = .wheel
        case "stats", AppTab.stats.rawValue:
            selectedTab = .stats
        case "history", AppTab.history.rawValue:
            selectedTab = .history
        default:
            return
        }
        router.presentedSheet = nil
    }

    private func refreshWidgetSnapshot() {
        WidgetSnapshotWriter.refresh(wheels: wheels)
    }

    @MainActor
    private func scheduleBudgetAlertsIfNeeded() async {
        guard let appSettings = settings.first, appSettings.budgetAlertEnabled else { return }

        let statuses = BudgetCycle.allCases.compactMap { cycle -> BudgetStatus? in
            guard let amount = budgetAmount(for: cycle, settings: appSettings) else { return nil }
            return StatisticsCalculator.budgetStatus(
                records: mealRecords,
                cycle: cycle,
                limitAmount: amount,
                displayCurrency: appSettings.statisticsCurrency,
                rates: rates
            )
        }
        let alerts = BudgetNotificationService.pendingAlerts(
            for: statuses,
            threshold: appSettings.budgetAlertThreshold,
            sentKeys: appSettings.budgetAlertSentKeys
        )
        guard !alerts.isEmpty else { return }

        let authorization = await BudgetNotificationService.requestAuthorizationIfNeeded()
        guard authorization == .authorized else {
            appSettings.budgetAlertEnabled = false
            appSettings.updatedAt = .now
            try? modelContext.save()
            return
        }

        let scheduledKeys = await BudgetNotificationService.schedule(alerts)
        guard !scheduledKeys.isEmpty else { return }

        appSettings.budgetAlertSentKeys = BudgetNotificationService.mergedSentKeys(
            existing: appSettings.budgetAlertSentKeys,
            scheduled: scheduledKeys
        )
        appSettings.updatedAt = .now
        try? modelContext.save()
    }

    private func budgetAmount(for cycle: BudgetCycle, settings: CurrencySettings) -> Double? {
        switch cycle {
        case .week:
            settings.weeklyBudgetAmount
        case .month:
            settings.monthlyBudgetAmount
        case .quarter:
            settings.quarterlyBudgetAmount
        }
    }

    @MainActor
    private func authenticate() async {
        guard appLockEnabled, !isUnlocked, !isAuthenticating else { return }

        isAuthenticating = true
        authenticationMessage = nil
        defer { isAuthenticating = false }

        let result = await AppLockAuthenticator.authenticate(reason: "解锁食光记以查看饮食记录。")
        switch result {
        case .success:
            isUnlocked = true
            authenticationMessage = nil
        case .unavailable(let message):
            settings.first?.appLockEnabled = false
            settings.first?.updatedAt = .now
            try? modelContext.save()
            isUnlocked = true
            authenticationMessage = message
        case .failed(let message):
            authenticationMessage = message
        }
    }
}

struct SettingsToolbarButton: ToolbarContent {
    @Environment(AppRouter.self) private var router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                router.presentedSheet = .settings
            } label: {
                Image(systemName: "gearshape.fill")
            }
            .accessibilityLabel("设置")
        }
    }
}

struct AppLockScreen: View {
    let isAuthenticating: Bool
    let message: String?
    let authenticate: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(Color.sgjCoral)

            VStack(spacing: 8) {
                Text("食光记已锁定")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.sgjInk)
                Text("使用 Face ID、Touch ID 或设备密码解锁。")
                    .font(.subheadline)
                    .foregroundStyle(Color.sgjMuted)
                    .multilineTextAlignment(.center)
            }

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Color.sgjCoral)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                authenticate()
            } label: {
                if isAuthenticating {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Label("解锁", systemImage: "faceid")
                        .frame(maxWidth: .infinity)
                }
            }
            .sgjGlassButton(prominent: true, tint: Color.sgjCoral)
            .disabled(isAuthenticating)
        }
        .padding(28)
        .frame(maxWidth: 320)
        .sgjCard()
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .warmBackground()
    }
}

enum AppLockAuthenticationResult: Equatable {
    case success
    case unavailable(String)
    case failed(String)
}

enum AppLockAuthenticator {
    static func availabilityErrorMessage() -> String? {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return message(for: error) ?? "这台设备尚未设置 Face ID、Touch ID 或设备密码。"
        }
        return nil
    }

    static func authenticate(reason: String) async -> AppLockAuthenticationResult {
        let context = LAContext()
        context.localizedCancelTitle = "稍后"

        if let availabilityError = availabilityErrorMessage() {
            return .unavailable(availabilityError)
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
                if success {
                    continuation.resume(returning: .success)
                } else {
                    continuation.resume(returning: .failed(message(for: error as NSError?) ?? "验证未完成，请再试一次。"))
                }
            }
        }
    }

    private static func message(for error: NSError?) -> String? {
        guard let error else { return nil }
        guard error.domain == LAError.errorDomain,
              let code = LAError.Code(rawValue: error.code) else {
            return error.localizedDescription
        }

        switch code {
        case .biometryNotAvailable:
            return "当前设备不支持生物识别，可先设置设备密码后再开启。"
        case .biometryNotEnrolled:
            return "请先在系统设置中录入 Face ID 或 Touch ID。"
        case .passcodeNotSet:
            return "请先设置设备密码，再开启隐私锁。"
        case .userCancel, .appCancel, .systemCancel:
            return "已取消解锁。"
        case .authenticationFailed:
            return "验证失败，请再试一次。"
        case .biometryLockout:
            return "生物识别暂时锁定，请使用设备密码解锁。"
        default:
            return error.localizedDescription
        }
    }
}
