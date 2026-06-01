import AppIntents
import Observation

enum ShortcutWheelKind: String, AppEnum {
    case feast
    case normal
    case eco

    static var typeDisplayName: LocalizedStringResource { "转盘" }
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "转盘"

    static var caseDisplayRepresentations: [Self: DisplayRepresentation] {
        [
            .feast: "大吃",
            .normal: "正常",
            .eco: "eco"
        ]
    }

    var wheelKind: WheelKind {
        switch self {
        case .feast: .feast
        case .normal: .normal
        case .eco: .eco
        }
    }
}

struct WheelSpinShortcutRequest: Equatable, Identifiable {
    let id = UUID()
    let wheelKind: WheelKind?
    let wheelID: UUID?

    init(wheelKind: WheelKind? = nil, wheelID: UUID? = nil) {
        self.wheelKind = wheelKind
        self.wheelID = wheelID
    }
}

@MainActor
@Observable
final class ShortcutHandoff {
    static let shared = ShortcutHandoff()

    var spinRequest: WheelSpinShortcutRequest?

    private init() {}
}

struct SpinWheelShortcutIntent: AppIntent {
    static let title: LocalizedStringResource = "开转食光记转盘"
    static let description = IntentDescription("打开食光记并自动开转指定转盘。")
    static let openAppWhenRun = true

    @Parameter(title: "转盘")
    var wheel: ShortcutWheelKind

    init() {
        wheel = .normal
    }

    init(wheel: ShortcutWheelKind) {
        self.wheel = wheel
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run {
            ShortcutHandoff.shared.spinRequest = WheelSpinShortcutRequest(wheelKind: wheel.wheelKind)
        }
        return .result(dialog: "食光记已打开，马上开转。")
    }
}

struct BiteMemoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SpinWheelShortcutIntent(),
            phrases: [
                "用 \(.applicationName) 开转",
                "用 \(.applicationName) 决定今天吃什么",
                "让 \(.applicationName) 选一顿饭"
            ],
            shortTitle: "开转",
            systemImageName: "circle.grid.cross.fill"
        )
    }
}
