import Foundation
import WidgetKit

enum WidgetSnapshotWriter {
    static func refresh(wheels: [Wheel]) {
        let snapshot = WidgetDataSnapshot(
            updatedAt: .now,
            wheels: wheels
                .sorted {
                    if $0.sortIndex == $1.sortIndex {
                        return $0.title.localizedStandardCompare($1.title) == .orderedAscending
                    }
                    return $0.sortIndex < $1.sortIndex
                }
                .map { wheel in
                    WidgetWheelSnapshot(
                        id: wheel.id,
                        title: wheel.title,
                        kindRaw: wheel.kindRaw,
                        sortIndex: wheel.sortIndex,
                        options: wheel.sortedOptions
                            .filter(\.isEnabled)
                            .map { option in
                                WidgetOptionSnapshot(
                                    id: option.id,
                                    title: option.title,
                                    detail: option.detail,
                                    tags: option.tags,
                                    sortIndex: option.sortIndex
                                )
                            }
                    )
                }
        )
        WidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetSnapshotStore.timelineKind)
    }
}
