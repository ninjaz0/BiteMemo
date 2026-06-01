import Foundation

@MainActor
@Observable
final class AppRouter {
    var presentedSheet: SheetDestination?
}

enum SheetDestination: Identifiable, Hashable {
    case settings

    var id: String {
        switch self {
        case .settings: "settings"
        }
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case wheel
    case stats
    case history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wheel: "转盘"
        case .stats: "统计"
        case .history: "历史"
        }
    }

    var symbolName: String {
        switch self {
        case .wheel: "circle.grid.cross.fill"
        case .stats: "chart.bar.xaxis"
        case .history: "book.pages.fill"
        }
    }
}

