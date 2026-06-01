import SwiftData
import SwiftUI
import UIKit
import UserNotifications

@main
struct BiteMemoApp: App {
    @UIApplicationDelegateAdaptor(AppNotificationDelegate.self) private var appDelegate
    @State private var exchangeRateService = ExchangeRateService()

    private let container = BiteMemoApp.makeModelContainer()

    private static func makeModelContainer() -> ModelContainer {
        let schema = Schema([
            Wheel.self,
            WheelOption.self,
            MealRecord.self,
            BudgetRule.self,
            CurrencySettings.self,
            ExchangeRateSnapshot.self
        ])

        do {
            if AppRuntime.canUseCloudKit {
                let cloudConfiguration = ModelConfiguration(
                    "BiteMemoCloud",
                    schema: schema,
                    isStoredInMemoryOnly: false,
                    cloudKitDatabase: .private("iCloud.com.yuxuanwu.bitememo")
                )
                return try ModelContainer(for: schema, configurations: [cloudConfiguration])
            }

            return try persistentLocalContainer(for: schema)
        } catch {
            if let localContainer = try? persistentLocalContainer(for: schema) {
                return localContainer
            }

            let recoveryConfiguration = ModelConfiguration(
                "BiteMemoRecovery",
                schema: schema,
                isStoredInMemoryOnly: true
            )
            if let recoveryContainer = try? ModelContainer(for: schema, configurations: [recoveryConfiguration]) {
                return recoveryContainer
            }

            preconditionFailure("Unable to initialize BiteMemo data container.")
        }
    }

    private static func persistentLocalContainer(for schema: Schema) throws -> ModelContainer {
        let localConfiguration = ModelConfiguration(
            "BiteMemoLocal",
            schema: schema,
            isStoredInMemoryOnly: false
        )
        return try ModelContainer(for: schema, configurations: [localConfiguration])
    }

    var body: some Scene {
        WindowGroup {
            AppView()
                .modelContainer(container)
                .environment(exchangeRateService)
        }
    }
}

final class AppNotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

private enum AppRuntime {
    static var canUseCloudKit: Bool {
        isCloudKitBuildEnabled && !isRunningTests
    }

    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil ||
        Bundle.allBundles.contains { $0.bundlePath.hasSuffix(".xctest") }
    }

    private static var isCloudKitBuildEnabled: Bool {
        guard let rawValue = Bundle.main.object(forInfoDictionaryKey: "BiteMemoCloudKitEnabled") as? String else {
            return false
        }

        return ["1", "YES", "TRUE"].contains(rawValue.uppercased())
    }
}
