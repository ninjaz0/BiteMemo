import SwiftData
import SwiftUI
import UIKit

struct WheelTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ShortcutHandoff.self) private var shortcutHandoff

    @Query(sort: \Wheel.sortIndex) private var wheels: [Wheel]
    @Query(sort: \MealRecord.date, order: .reverse) private var records: [MealRecord]

    @State private var selectedWheelID: UUID?
    @State private var rotation = 0.0
    @State private var isSpinning = false
    @State private var spinResult: SpinResult?
    @State private var resultMessage: String?
    @State private var handledShortcutSpinID: UUID?

    private var sortedWheels: [Wheel] {
        wheels.sorted {
            if $0.sortIndex == $1.sortIndex {
                return $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
            return $0.sortIndex < $1.sortIndex
        }
    }

    private var selectedWheel: Wheel? {
        if let selectedWheelID, let selected = sortedWheels.first(where: { $0.id == selectedWheelID }) {
            return selected
        }
        return sortedWheels.first { $0.kind == .normal } ?? sortedWheels.first
    }

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(spacing: 18) {
                    WheelSelectorView(
                        wheels: sortedWheels,
                        selectedWheelID: selectedWheel?.id,
                        select: { selectedWheelID = $0.id },
                        create: createCustomWheel
                    )

                    if let wheel = selectedWheel {
                        WheelHeaderView(wheel: wheel)

                        WheelCanvas(
                            options: wheel.sortedOptions.filter(\.isEnabled),
                            rotation: rotation,
                            themeHex: wheel.themeHex
                        )
                        .frame(maxWidth: 300)
                        .padding(.horizontal, 24)

                        Button {
                            spin(wheel: wheel)
                        } label: {
                            Label(isSpinning ? "转盘转动中" : "开转", systemImage: "play.circle.fill")
                                .font(.title3.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .sgjGlassButton(prominent: true, tint: Color(hex: wheel.themeHex))
                        .controlSize(.large)
                        .disabled(isSpinning || wheel.sortedOptions.filter(\.isEnabled).isEmpty)
                        .padding(.horizontal)

                        NavigationLink {
                            WheelEditorView(wheel: wheel)
                        } label: {
                            Label("自定义这个转盘", systemImage: "slider.horizontal.3")
                                .frame(maxWidth: .infinity)
                        }
                        .sgjGlassButton(tint: Color(hex: wheel.themeHex))
                        .padding(.horizontal)

                        OptionPreviewList(options: wheel.sortedOptions)
                            .padding(.horizontal)
                    } else {
                        ContentUnavailableView("还没有转盘", systemImage: "circle.grid.cross", description: Text("默认转盘会在首次启动时自动创建。"))
                    }
                }
            }
            .padding(.vertical, 18)
            .padding(.bottom, 96)
        }
        .warmBackground()
        .background {
            ShakeDetectorView {
                guard let selectedWheel else { return }
                spin(wheel: selectedWheel)
            }
        }
        .onAppear {
            ensureSelection()
            handleShortcutSpinIfNeeded()
        }
        .onChange(of: wheels.map(\.id)) {
            ensureSelection()
        }
        .onChange(of: shortcutHandoff.spinRequest) { _, _ in
            handleShortcutSpinIfNeeded()
        }
        .sheet(item: $spinResult) { result in
            WheelResultSheet(wheel: result.wheel, option: result.option) {
                spinResult = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    spin(wheel: result.wheel)
                }
            }
            .presentationDetents([.fraction(0.78), .large])
            .presentationDragIndicator(.visible)
        }
        .alert("转盘提示", isPresented: Binding(
            get: { resultMessage != nil },
            set: { if !$0 { resultMessage = nil } }
        )) {
            Button("知道了", role: .cancel) { resultMessage = nil }
        } message: {
            Text(resultMessage ?? "")
        }
    }

    private func spin(wheel: Wheel) {
        guard !isSpinning, spinResult == nil else { return }

        let options = wheel.sortedOptions.filter(\.isEnabled)
        guard let option = WheelRandomizer.pickOption(
            options: options,
            records: records,
            avoidRepeatDays: wheel.smartAvoidRepeats ? wheel.avoidRepeatDays : 0
        ) else {
            resultMessage = "这个转盘还没有可用选项。"
            return
        }

        isSpinning = true
        let selectedIndex = options.firstIndex(where: { $0.id == option.id }) ?? 0
        let targetRotation = WheelSpinPlanner.targetRotation(
            currentRotation: rotation,
            selectedIndex: selectedIndex,
            optionCount: options.count,
            extraTurns: Int.random(in: 4...7),
            jitterFraction: Double.random(in: -0.18...0.18)
        )
        withAnimation(.easeOut(duration: 2.15)) {
            rotation = targetRotation
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.18) {
            isSpinning = false
            spinResult = SpinResult(wheel: wheel, option: option)
        }
    }

    private func ensureSelection() {
        guard !sortedWheels.isEmpty else {
            selectedWheelID = nil
            return
        }
        if let selectedWheelID, sortedWheels.contains(where: { $0.id == selectedWheelID }) {
            return
        }
        selectedWheelID = (sortedWheels.first { $0.kind == .normal } ?? sortedWheels[0]).id
    }

    private func createCustomWheel() {
        let nextSortIndex = (sortedWheels.map(\.sortIndex).max() ?? -1) + 1
        let customCount = sortedWheels.filter { $0.kind == .custom }.count + 1
        let wheel = Wheel(
            title: "我的转盘 \(customCount)",
            kind: .custom,
            sortIndex: nextSortIndex,
            themeHex: WheelKind.custom.defaultThemeHex,
            smartAvoidRepeats: true,
            avoidRepeatDays: 2
        )
        modelContext.insert(wheel)
        try? modelContext.save()
        selectedWheelID = wheel.id
    }

    private func handleShortcutSpinIfNeeded() {
        guard let request = shortcutHandoff.spinRequest,
              handledShortcutSpinID != request.id else {
            return
        }

        let requestedWheel = request.wheelID.flatMap { wheelID in
            sortedWheels.first { $0.id == wheelID }
        }
        let requestedKindWheel = request.wheelKind.flatMap { wheelKind in
            sortedWheels.first { $0.kind == wheelKind }
        }

        guard let wheel = requestedWheel
            ?? requestedKindWheel
            ?? sortedWheels.first(where: { $0.kind == .normal })
            ?? sortedWheels.first else {
            resultMessage = "还没有可用转盘。"
            handledShortcutSpinID = request.id
            return
        }

        handledShortcutSpinID = request.id
        selectedWheelID = wheel.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            spin(wheel: wheel)
        }
    }
}

struct ShakeDetectorView: UIViewControllerRepresentable {
    let onShake: () -> Void

    func makeUIViewController(context: Context) -> ShakeDetectorViewController {
        let controller = ShakeDetectorViewController()
        controller.onShake = onShake
        return controller
    }

    func updateUIViewController(_ controller: ShakeDetectorViewController, context: Context) {
        controller.onShake = onShake
        controller.activate()
    }
}

final class ShakeDetectorViewController: UIViewController {
    var onShake: (() -> Void)?

    override var canBecomeFirstResponder: Bool {
        true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        activate()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        guard motion == .motionShake else { return }
        onShake?()
    }

    func activate() {
        DispatchQueue.main.async { [weak self] in
            self?.becomeFirstResponder()
        }
    }
}

struct SpinResult: Identifiable {
    let id = UUID()
    let wheel: Wheel
    let option: WheelOption
}

struct WheelSelectorView: View {
    let wheels: [Wheel]
    let selectedWheelID: UUID?
    let select: (Wheel) -> Void
    let create: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(wheels) { wheel in
                    Button {
                        select(wheel)
                    } label: {
                        Label(wheel.title, systemImage: wheel.kind.symbolName)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .foregroundStyle(selectedWheelID == wheel.id ? .white : Color.sgjInk)
                            .sgjGlassChip(tint: Color(hex: wheel.themeHex), isSelected: selectedWheelID == wheel.id)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: create) {
                    Label("新建", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .sgjGlassChip(tint: Color.sgjCoral)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
        }
    }
}

struct WheelHeaderView: View {
    let wheel: Wheel

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: wheel.themeHex).opacity(0.16))
                    .frame(width: 52, height: 52)
                Image(systemName: wheel.kind.symbolName)
                    .foregroundStyle(Color(hex: wheel.themeHex))
                    .font(.title2.weight(.semibold))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(wheel.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.sgjInk)
                Text("智能避重 \(wheel.avoidRepeatDays) 天 · \(wheel.sortedOptions.filter(\.isEnabled).count) 个可用选项")
                    .font(.subheadline)
                    .foregroundStyle(Color.sgjMuted)
            }
            Spacer()
        }
        .padding(.horizontal)
    }
}

struct OptionPreviewList: View {
    let options: [WheelOption]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("转盘内容")
                .font(.headline)
            ForEach(options.prefix(8)) { option in
                HStack(spacing: 12) {
                    FoodImageView(data: option.imageData, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(option.title)
                            .font(.subheadline.weight(.semibold))
                        Text(option.tags.isEmpty ? "权重 \(String(format: "%.1f", option.defaultWeight))" : option.tags.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !option.isEnabled {
                        Text("停用")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .sgjCard()
    }
}
