import PhotosUI
import SwiftData
import SwiftUI

struct WheelEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var wheel: Wheel

    @State private var sheet: OptionSheet?
    @State private var pendingOptionDeletion: WheelOption?
    @State private var isConfirmingWheelDeletion = false

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    SGJGlassSection("转盘设置", systemImage: wheel.kind.symbolName) {
                        TextField("转盘名称", text: $wheel.title)
                            .padding(10)
                            .sgjFieldBackground()
                        Toggle("智能避开近期重复", isOn: $wheel.smartAvoidRepeats)
                        Stepper("避开 \(wheel.avoidRepeatDays) 天内吃过的选项", value: $wheel.avoidRepeatDays, in: 0...30)
                    }

                    SGJGlassSection("食物选项", systemImage: "fork.knife.circle") {
                        Button {
                            sheet = OptionSheet(option: nil)
                        } label: {
                            Label("添加食物", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .sgjGlassButton(prominent: true, tint: Color(hex: wheel.themeHex))

                        ForEach(wheel.sortedOptions) { option in
                            HStack(spacing: 12) {
                                Button {
                                    sheet = OptionSheet(option: option)
                                } label: {
                                    HStack(spacing: 12) {
                                        FoodImageView(data: option.imageData, size: 48)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(option.title)
                                                .font(.body.weight(.semibold))
                                                .foregroundStyle(.primary)
                                            Text("权重 \(String(format: "%.1f", option.defaultWeight)) · \(option.isEnabled ? "启用" : "停用")")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    pendingOptionDeletion = option
                                } label: {
                                    Image(systemName: "trash")
                                        .frame(width: 32, height: 32)
                                }
                                .sgjGlassButton(tint: Color.sgjCoral)
                                .accessibilityLabel("删除 \(option.title)")
                            }
                            .padding(10)
                            .sgjFieldBackground()
                        }
                    }

                    if wheel.kind == .custom {
                        SGJGlassSection("危险操作", systemImage: "exclamationmark.triangle") {
                            Button(role: .destructive) {
                                isConfirmingWheelDeletion = true
                            } label: {
                                Label("删除这个自定义转盘", systemImage: "trash")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .sgjGlassButton(tint: Color.sgjCoral)
                        }
                    }
                }
            }
            .padding()
        }
        .warmBackground()
        .navigationTitle("自定义 \(wheel.title)")
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    sheet = OptionSheet(option: nil)
                } label: {
                    Label("添加", systemImage: "plus")
                }
            }
        }
        .sheet(item: $sheet) { item in
            OptionEditorSheet(wheel: wheel, option: item.option)
        }
        .alert(
            "删除食物选项？",
            isPresented: isConfirmingOptionDeletion,
        ) {
            Button("删除", role: .destructive) {
                if let option = pendingOptionDeletion {
                    deleteOption(option)
                }
                pendingOptionDeletion = nil
            }
            Button("取消", role: .cancel) {
                pendingOptionDeletion = nil
            }
        } message: {
            Text("删除后这个食物不会再出现在当前转盘里，历史记录不会被删除。")
        }
        .alert(
            "删除自定义转盘？",
            isPresented: $isConfirmingWheelDeletion,
        ) {
            Button("删除", role: .destructive) {
                deleteWheel()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后这个自定义转盘及其选项会被移除，已保存的历史记录不会被删除。")
        }
    }

    private var isConfirmingOptionDeletion: Binding<Bool> {
        Binding(
            get: { pendingOptionDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    pendingOptionDeletion = nil
                }
            }
        )
    }

    private func deleteOption(_ option: WheelOption) {
        modelContext.delete(option)
        try? modelContext.save()
    }

    private func deleteWheel() {
        modelContext.delete(wheel)
        try? modelContext.save()
        dismiss()
    }
}

struct OptionSheet: Identifiable {
    let id = UUID()
    let option: WheelOption?
}

struct OptionEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let wheel: Wheel
    let option: WheelOption?

    @State private var title = ""
    @State private var detail = ""
    @State private var tagsText = ""
    @State private var weight = 1.0
    @State private var avoidDays = 0
    @State private var isEnabled = true
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                SGJGlassContainer(spacing: 18) {
                    VStack(alignment: .leading, spacing: 16) {
                        SGJGlassSection("图片", systemImage: "photo") {
                            HStack {
                                Spacer()
                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    FoodImageView(data: imageData, size: 128, cornerRadius: 14)
                                }
                                Spacer()
                            }
                        }

                        SGJGlassSection("基础", systemImage: "text.cursor") {
                            TextField("食物名称", text: $title)
                                .padding(10)
                                .sgjFieldBackground()
                            TextField("描述", text: $detail, axis: .vertical)
                                .lineLimit(2...4)
                                .padding(10)
                                .sgjFieldBackground()
                            TextField("标签，用逗号分隔", text: $tagsText)
                                .padding(10)
                                .sgjFieldBackground()
                        }

                        SGJGlassSection("随机策略", systemImage: "slider.horizontal.3") {
                            Slider(value: $weight, in: 0.1...5, step: 0.1) {
                                Text("权重")
                            } minimumValueLabel: {
                                Text("少")
                            } maximumValueLabel: {
                                Text("多")
                            }
                            Text("当前权重 \(String(format: "%.1f", weight))")
                                .foregroundStyle(Color.sgjMuted)
                            Stepper("单独避开 \(avoidDays) 天", value: $avoidDays, in: 0...30)
                            Toggle("启用", isOn: $isEnabled)
                        }
                    }
                }
                .padding()
            }
            .warmBackground()
            .navigationTitle(option == nil ? "添加食物" : "编辑食物")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear(perform: load)
        .task(id: selectedPhoto) {
            guard let selectedPhoto else { return }
            if let data = try? await selectedPhoto.loadTransferable(type: Data.self) {
                imageData = Self.normalizedImageData(data) ?? data
            }
        }
    }

    private func load() {
        guard let option else { return }
        title = option.title
        detail = option.detail
        tagsText = option.tags.joined(separator: ", ")
        weight = option.defaultWeight
        avoidDays = option.avoidRepeatDays
        isEnabled = option.isEnabled
        imageData = option.imageData
    }

    private func save() {
        let tags = tagsText
            .split { ",，、 ".contains($0) }
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let target = option ?? WheelOption(title: title, wheel: wheel)
        target.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        target.detail = detail
        target.tags = tags
        target.defaultWeight = weight
        target.avoidRepeatDays = avoidDays
        target.isEnabled = isEnabled
        target.imageData = imageData
        target.updatedAt = .now
        target.wheel = wheel

        if option == nil {
            target.sortIndex = wheel.sortedOptions.count
            modelContext.insert(target)
        }

        try? modelContext.save()
        dismiss()
    }

    private static func normalizedImageData(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 1200
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: 0.82)
    }
}
