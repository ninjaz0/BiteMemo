import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ExchangeRateService.self) private var exchangeRateService

    @Query private var settings: [CurrencySettings]
    @Query(sort: \MealRecord.date, order: .reverse) private var records: [MealRecord]
    @Query(sort: \ExchangeRateSnapshot.fetchedAt, order: .reverse) private var rates: [ExchangeRateSnapshot]
    @Query(sort: \BudgetRule.createdAt) private var budgetRules: [BudgetRule]

    @State private var backupDocument = BackupDocument()
    @State private var exportingBackup = false
    @State private var importingBackup = false
    @State private var exportURLs: [URL] = []
    @State private var statusMessage: String?
    @State private var isConfirmingAppLock = false
    @State private var manualBaseCurrency = "USD"
    @State private var manualTargetCurrency = "CNY"
    @State private var manualRateText = ""
    @State private var weeklyBudgetText = ""
    @State private var monthlyBudgetText = ""
    @State private var quarterlyBudgetText = ""
    @State private var budgetRuleScope: BudgetRuleScope = .wheelKind
    @State private var budgetRuleWheelKind: WheelKind = .feast
    @State private var budgetRuleMealSlot: MealSlot = .lunch
    @State private var budgetRuleTagText = ""
    @State private var budgetRuleLimitText = ""
    @State private var editingBudgetRule: BudgetRule?
    @State private var budgetRulePendingDeletion: BudgetRule?
    @FocusState private var focusedField: SettingsInputField?

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    if let settings = settings.first {
                        currencySection(settings)
                        favoriteCurrencySection(settings)
                        budgetSection(settings)
                        categoryBudgetSection(settings)
                        manualRateSection(settings)
                        privacySection(settings)
                    } else {
                        SGJGlassSection("设置初始化", systemImage: "gear") {
                            Text("正在准备默认货币、预算和隐私设置。")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    backupSection
                    exportSection
                    iCloudSection

                    if let statusMessage {
                        SGJGlassSection("状态", systemImage: "info.circle") {
                            Text(statusMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding()
        }
        .warmBackground()
        .navigationTitle("设置")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("完成") { dismiss() }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                keyboardActionButton
            }
        }
        .fileExporter(
            isPresented: $exportingBackup,
            document: backupDocument,
            contentType: .json,
            defaultFilename: "bitememo-backup.json"
        ) { result in
            switch result {
            case .success:
                statusMessage = "备份已导出"
            case .failure(let error):
                statusMessage = "导出失败：\(error.localizedDescription)"
            }
        }
        .fileImporter(
            isPresented: $importingBackup,
            allowedContentTypes: [.json]
        ) { result in
            importBackup(result)
        }
        .sheet(item: $editingBudgetRule) { rule in
            BudgetRuleEditorSheet(rule: rule)
        }
        .confirmationDialog(
            "删除分类预算？",
            isPresented: isConfirmingBudgetRuleDeletion,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let rule = budgetRulePendingDeletion {
                    deleteBudgetRule(rule)
                    budgetRulePendingDeletion = nil
                }
            }
            Button("取消", role: .cancel) {
                budgetRulePendingDeletion = nil
            }
        } message: {
            Text("删除后统计页将不再显示这条分类预算提醒。")
        }
        .onAppear {
            configureManualCurrencyDefaults()
            configureBudgetTexts()
        }
    }

    @ViewBuilder
    private func currencySection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("货币", systemImage: "banknote") {
            HStack {
                Text("默认记账货币")
                Spacer()
                Picker("默认记账货币", selection: Binding(
                    get: { settings.defaultEntryCurrency },
                    set: {
                        settings.defaultEntryCurrency = $0
                        settings.favoriteCurrencies = Array(Set(settings.favoriteCurrencies + [$0, settings.statisticsCurrency])).sorted()
                        settings.updatedAt = .now
                        try? modelContext.save()
                    }
                )) {
                    ForEach(CurrencyConverter.supportedCurrencies, id: \.self) { currency in
                        Text(currency).tag(currency)
                    }
                }
                .labelsHidden()
            }
            .padding(10)
            .sgjFieldBackground()

            HStack {
                Text("统计展示货币")
                Spacer()
                Picker("统计展示货币", selection: Binding(
                    get: { settings.statisticsCurrency },
                    set: {
                        settings.statisticsCurrency = $0
                        settings.favoriteCurrencies = Array(Set(settings.favoriteCurrencies + [$0, settings.defaultEntryCurrency])).sorted()
                        settings.updatedAt = .now
                        try? modelContext.save()
                        statusMessage = "统计货币已更新，预算会按新的统计货币显示。"
                    }
                )) {
                    ForEach(CurrencyConverter.supportedCurrencies, id: \.self) { currency in
                        Text(currency).tag(currency)
                    }
                }
                .labelsHidden()
            }
            .padding(10)
            .sgjFieldBackground()

            Toggle("自动更新汇率", isOn: Binding(
                get: { settings.autoUpdateRates },
                set: {
                    settings.autoUpdateRates = $0
                    settings.updatedAt = .now
                    try? modelContext.save()
                }
            ))

            Button {
                Task { await refreshAllRates(settings: settings) }
            } label: {
                Label("立即更新常用汇率", systemImage: "arrow.triangle.2.circlepath")
            }
            .sgjGlassButton(prominent: true, tint: .sgjTeal)

            if let lastUpdatedAt = settings.lastUpdatedAt {
                Text("上次更新：\(AppFormatters.date(lastUpdatedAt))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func favoriteCurrencySection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("常用货币", systemImage: "star") {
            ForEach(CurrencyConverter.supportedCurrencies, id: \.self) { currency in
                Toggle(currency, isOn: Binding(
                    get: { settings.favoriteCurrencies.contains(currency) },
                    set: { isOn in
                        var favorites = Set(settings.favoriteCurrencies)
                        if isOn {
                            favorites.insert(currency)
                        } else if currency != settings.defaultEntryCurrency && currency != settings.statisticsCurrency {
                            favorites.remove(currency)
                        }
                        favorites.insert(settings.defaultEntryCurrency)
                        favorites.insert(settings.statisticsCurrency)
                        settings.favoriteCurrencies = Array(favorites).sorted()
                        settings.updatedAt = .now
                        try? modelContext.save()
                    }
                ))
            }

            Text("默认记账货币和统计货币会自动保留在常用列表中。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func budgetSection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("预算", systemImage: "target") {
            VStack(alignment: .leading, spacing: 10) {
                TextField("周预算（\(settings.statisticsCurrency)）", text: $weeklyBudgetText)
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .weeklyBudget)
                    .padding(10)
                    .sgjFieldBackground()

                Button {
                    saveBudgetAmount(settings: settings, cycle: .week)
                } label: {
                    Label("保存周预算", systemImage: "checkmark.circle")
                }
                .sgjGlassButton(prominent: true, tint: .sgjCoral)
                .disabled(!canSaveWeeklyBudget)

                if let weeklyBudgetAmount = settings.weeklyBudgetAmount {
                    BudgetAmountSummaryRow(
                        title: "当前周预算",
                        amount: weeklyBudgetAmount,
                        currency: settings.statisticsCurrency
                    )

                    Button(role: .destructive) {
                        clearBudgetAmount(settings: settings, cycle: .week)
                    } label: {
                        Label("清除周预算", systemImage: "trash")
                    }
                    .sgjGlassButton(tint: .sgjCoral)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                TextField("月度预算（\(settings.statisticsCurrency)）", text: $monthlyBudgetText)
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .monthlyBudget)
                    .padding(10)
                    .sgjFieldBackground()

                Button {
                    saveBudgetAmount(settings: settings, cycle: .month)
                } label: {
                    Label("保存月度预算", systemImage: "checkmark.circle")
                }
                .sgjGlassButton(prominent: true, tint: .sgjCoral)
                .disabled(!canSaveMonthlyBudget)

                if let monthlyBudgetAmount = settings.monthlyBudgetAmount {
                    BudgetAmountSummaryRow(
                        title: "当前月度预算",
                        amount: monthlyBudgetAmount,
                        currency: settings.statisticsCurrency
                    )

                    Button(role: .destructive) {
                        clearBudgetAmount(settings: settings, cycle: .month)
                    } label: {
                        Label("清除月度预算", systemImage: "trash")
                    }
                    .sgjGlassButton(tint: .sgjCoral)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                TextField("季度预算（\(settings.statisticsCurrency)）", text: $quarterlyBudgetText)
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .quarterlyBudget)
                    .padding(10)
                    .sgjFieldBackground()

                Button {
                    saveBudgetAmount(settings: settings, cycle: .quarter)
                } label: {
                    Label("保存季度预算", systemImage: "checkmark.circle")
                }
                .sgjGlassButton(prominent: true, tint: .sgjCoral)
                .disabled(!canSaveQuarterlyBudget)

                if let quarterlyBudgetAmount = settings.quarterlyBudgetAmount {
                    BudgetAmountSummaryRow(
                        title: "当前季度预算",
                        amount: quarterlyBudgetAmount,
                        currency: settings.statisticsCurrency
                    )

                    Button(role: .destructive) {
                        clearBudgetAmount(settings: settings, cycle: .quarter)
                    } label: {
                        Label("清除季度预算", systemImage: "trash")
                    }
                    .sgjGlassButton(tint: .sgjCoral)
                }
            }

            Text("统计页会分别用本周、本月和本季已记录金额对比预算；待补金额和待换算记录会单独提醒。")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Toggle("预算提醒", isOn: Binding(
                get: { settings.budgetAlertEnabled },
                set: { updateBudgetAlert(isEnabled: $0, settings: settings) }
            ))

            if settings.budgetAlertEnabled {
                HStack {
                    Text("提醒阈值")
                    Spacer()
                    Picker("提醒阈值", selection: Binding(
                        get: { Int((settings.budgetAlertThreshold * 100).rounded()) },
                        set: { updateBudgetAlertThreshold(percent: $0, settings: settings) }
                    )) {
                        Text("70%").tag(70)
                        Text("80%").tag(80)
                        Text("90%").tag(90)
                        Text("100%（只超支）").tag(100)
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()

                Text("开启后，App 会在本周、本月或本季预算达到阈值或超支时发送本地提醒；同一周期同一状态只提醒一次。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func categoryBudgetSection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("分类预算", systemImage: "list.bullet.rectangle") {
            HStack {
                Text("类型")
                Spacer()
                Picker("类型", selection: $budgetRuleScope) {
                    ForEach(BudgetRuleScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
                .labelsHidden()
            }
            .padding(10)
            .sgjFieldBackground()

            switch budgetRuleScope {
            case .wheelKind:
                HStack {
                    Text("目标")
                    Spacer()
                    Picker("目标", selection: $budgetRuleWheelKind) {
                        ForEach(WheelKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()
            case .mealSlot:
                HStack {
                    Text("目标")
                    Spacer()
                    Picker("目标", selection: $budgetRuleMealSlot) {
                        ForEach(MealSlot.allCases) { slot in
                            Text(slot.title).tag(slot)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()
            case .tag:
                TextField("标签名称", text: $budgetRuleTagText)
                    .textInputAutocapitalization(.never)
                    .focused($focusedField, equals: .budgetRuleTag)
                    .padding(10)
                    .sgjFieldBackground()
            }

            TextField("月上限（\(settings.statisticsCurrency)）", text: $budgetRuleLimitText)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: .budgetRuleLimit)
                .padding(10)
                .sgjFieldBackground()

            Button {
                saveBudgetRule(settings: settings)
            } label: {
                Label("保存分类预算", systemImage: "target")
            }
            .sgjGlassButton(prominent: true, tint: .sgjCoral)
            .disabled(!canSaveBudgetRule)

            if budgetRules.isEmpty {
                Text("可以为大吃、晚餐、海鲜等常见消费场景单独设置月上限，统计页会显示接近预算或超支提醒。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(budgetRules) { rule in
                    HStack(spacing: 10) {
                        Toggle(isOn: Binding(
                            get: { rule.isEnabled },
                            set: {
                                rule.isEnabled = $0
                                rule.updatedAt = .now
                                try? modelContext.save()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(rule.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(AppFormatters.currency(rule.monthlyLimitAmount, code: rule.currency))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {
                            editingBudgetRule = rule
                        } label: {
                            Image(systemName: "pencil")
                                .font(.body.weight(.semibold))
                        }
                        .sgjGlassButton(tint: .sgjTeal)
                        .accessibilityLabel("编辑 \(rule.title) 分类预算")

                        Button(role: .destructive) {
                            budgetRulePendingDeletion = rule
                        } label: {
                            Image(systemName: "trash")
                                .font(.body.weight(.semibold))
                        }
                        .sgjGlassButton(tint: .sgjCoral)
                        .accessibilityLabel("删除 \(rule.title) 分类预算")
                    }
                    .padding(10)
                    .sgjFieldBackground()
                }
            }
        }
    }

    @ViewBuilder
    private func manualRateSection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("手动汇率", systemImage: "arrow.left.arrow.right") {
            HStack {
                Text("基准货币")
                Spacer()
                Picker("基准货币", selection: $manualBaseCurrency) {
                    ForEach(activeCurrencies(settings: settings), id: \.self) { currency in
                        Text(currency).tag(currency)
                    }
                }
                .labelsHidden()
            }
            .padding(10)
            .sgjFieldBackground()

            HStack {
                Text("目标货币")
                Spacer()
                Picker("目标货币", selection: $manualTargetCurrency) {
                    ForEach(activeCurrencies(settings: settings), id: \.self) { currency in
                        Text(currency).tag(currency)
                    }
                }
                .labelsHidden()
            }
            .padding(10)
            .sgjFieldBackground()

            TextField("1 \(manualBaseCurrency) = ? \(manualTargetCurrency)", text: $manualRateText)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: .manualRate)
                .padding(10)
                .sgjFieldBackground()

            Button {
                saveManualRate(settings: settings)
            } label: {
                Label("保存手动汇率", systemImage: "checkmark.circle")
            }
            .sgjGlassButton(prominent: true, tint: .sgjTeal)
            .disabled(!canSaveManualRate)

            if manualRates.isEmpty {
                Text("保存后，新记录和历史详情重新换算会优先使用手动汇率。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(manualRates) { rate in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("1 \(rate.baseCurrency) = \(rate.rate.formatted()) \(rate.targetCurrency)")
                                .font(.subheadline.weight(.semibold))
                            Text("手动覆盖 · \(AppFormatters.shortDate(rate.rateDate))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        Button(role: .destructive) {
                            deleteManualRate(rate)
                        } label: {
                            Image(systemName: "trash")
                                .font(.body.weight(.semibold))
                        }
                        .sgjGlassButton(tint: .sgjCoral)
                        .accessibilityLabel("删除 \(rate.baseCurrency) 到 \(rate.targetCurrency) 手动汇率")
                    }
                    .padding(10)
                    .sgjFieldBackground()
                }
            }
        }
    }

    @ViewBuilder
    private func privacySection(_ settings: CurrencySettings) -> some View {
        SGJGlassSection("隐私", systemImage: "lock.shield") {
            Toggle("App Lock 隐私锁", isOn: Binding(
                get: { settings.appLockEnabled },
                set: { isOn in
                    updateAppLock(isOn: isOn, settings: settings)
                }
            ))
            .disabled(isConfirmingAppLock)

            Text("开启后，App 进入后台或重新打开时会使用 Face ID、Touch ID 或设备密码解锁。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var backupSection: some View {
        SGJGlassSection("备份与导入", systemImage: "externaldrive") {
            Button {
                prepareBackup()
            } label: {
                Label("导出完整备份 JSON", systemImage: "square.and.arrow.up")
            }
            .sgjGlassButton(prominent: true, tint: .sgjTeal)

            Button {
                importingBackup = true
            } label: {
                Label("导入备份", systemImage: "square.and.arrow.down")
            }
            .sgjGlassButton(tint: .sgjCoral)
        }
    }

    private var exportSection: some View {
        SGJGlassSection("一键导出历史", systemImage: "doc.richtext") {
            Button {
                exportHistory()
            } label: {
                Label("生成 PDF + CSV + 数据包", systemImage: "doc.richtext")
            }
            .sgjGlassButton(prominent: true, tint: .sgjCoral)

            ForEach(exportURLs, id: \.self) { url in
                ShareLink(item: url) {
                    Label(url.lastPathComponent, systemImage: "square.and.arrow.up")
                }
                .sgjGlassButton(tint: .sgjTeal)
            }
        }
    }

    private var iCloudSection: some View {
        SGJGlassSection("iCloud", systemImage: "icloud") {
            Label("数据层已配置 SwiftData + CloudKit 私有库，正式上机前需要在 Xcode Signing & Capabilities 中选择团队并确认 iCloud 容器。", systemImage: "icloud")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func prepareBackup() {
        do {
            backupDocument = BackupDocument(data: try BackupService.makeJSONData(context: modelContext))
            exportingBackup = true
        } catch {
            statusMessage = "备份失败：\(error.localizedDescription)"
        }
    }

    private func importBackup(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            let data = try Data(contentsOf: url)
            try BackupService.importPayload(data: data, context: modelContext)
            statusMessage = "导入完成"
        } catch {
            statusMessage = "导入失败：\(error.localizedDescription)"
        }
    }

    private func exportHistory() {
        do {
            exportURLs = try BackupService.writeHistoryFiles(context: modelContext)
            statusMessage = "已生成 \(exportURLs.count) 个导出文件"
        } catch {
            statusMessage = "导出历史失败：\(error.localizedDescription)"
        }
    }

    private func refreshAllRates(settings: CurrencySettings) async {
        let currencies = Set(settings.favoriteCurrencies + records.compactMap { $0.originalAmount == nil ? nil : $0.originalCurrency })
        await exchangeRateService.refreshIfNeeded(
            context: modelContext,
            baseCurrency: settings.statisticsCurrency,
            targetCurrencies: Array(currencies),
            force: true
        )
        for currency in currencies where currency != settings.statisticsCurrency {
            await exchangeRateService.refreshIfNeeded(
                context: modelContext,
                baseCurrency: currency,
                targetCurrencies: [settings.statisticsCurrency],
                force: true
            )
        }
        statusMessage = exchangeRateService.lastError ?? exchangeRateService.lastUpdateMessage
    }

    private var manualRates: [ExchangeRateSnapshot] {
        rates.filter(\.isManual)
    }

    private var canSaveManualRate: Bool {
        manualBaseCurrency != manualTargetCurrency && parseRate(manualRateText) != nil
    }

    private var canSaveMonthlyBudget: Bool {
        parseRate(monthlyBudgetText) != nil
    }

    private var canSaveWeeklyBudget: Bool {
        parseRate(weeklyBudgetText) != nil
    }

    private var canSaveQuarterlyBudget: Bool {
        parseRate(quarterlyBudgetText) != nil
    }

    private var canSaveBudgetRule: Bool {
        guard parseRate(budgetRuleLimitText) != nil else { return false }
        if budgetRuleScope == .tag {
            return !budgetRuleTagText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return true
    }

    private var isConfirmingBudgetRuleDeletion: Binding<Bool> {
        Binding(
            get: { budgetRulePendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    budgetRulePendingDeletion = nil
                }
            }
        )
    }

    @ViewBuilder
    private var keyboardActionButton: some View {
        switch focusedField {
        case .weeklyBudget:
            Button("保存周预算") {
                if let settings = settings.first {
                    saveBudgetAmount(settings: settings, cycle: .week)
                }
            }
            .disabled(!canSaveWeeklyBudget)
        case .monthlyBudget:
            Button("保存月度预算") {
                if let settings = settings.first {
                    saveBudgetAmount(settings: settings, cycle: .month)
                }
            }
            .disabled(!canSaveMonthlyBudget)
        case .quarterlyBudget:
            Button("保存季度预算") {
                if let settings = settings.first {
                    saveBudgetAmount(settings: settings, cycle: .quarter)
                }
            }
            .disabled(!canSaveQuarterlyBudget)
        case .budgetRuleTag, .budgetRuleLimit:
            Button("保存分类预算") {
                if let settings = settings.first {
                    saveBudgetRule(settings: settings)
                }
            }
            .disabled(!canSaveBudgetRule)
        case .manualRate:
            Button("保存手动汇率") {
                if let settings = settings.first {
                    saveManualRate(settings: settings)
                }
            }
            .disabled(!canSaveManualRate)
        case nil:
            Button("完成") {
                focusedField = nil
            }
        }
    }

    private func activeCurrencies(settings: CurrencySettings) -> [String] {
        Array(Set(settings.favoriteCurrencies + [settings.defaultEntryCurrency, settings.statisticsCurrency] + CurrencyConverter.supportedCurrencies))
            .sorted()
    }

    private func configureManualCurrencyDefaults() {
        guard let settings = settings.first else { return }
        manualBaseCurrency = settings.defaultEntryCurrency
        manualTargetCurrency = settings.statisticsCurrency == settings.defaultEntryCurrency ? "USD" : settings.statisticsCurrency
        if manualBaseCurrency == manualTargetCurrency {
            manualTargetCurrency = CurrencyConverter.supportedCurrencies.first { $0 != manualBaseCurrency } ?? "USD"
        }
    }

    private func configureBudgetTexts() {
        weeklyBudgetText = settings.first?.weeklyBudgetAmount.map { Self.amountText(for: $0) } ?? ""
        monthlyBudgetText = settings.first?.monthlyBudgetAmount.map { Self.amountText(for: $0) } ?? ""
        quarterlyBudgetText = settings.first?.quarterlyBudgetAmount.map { Self.amountText(for: $0) } ?? ""
    }

    private func saveBudgetAmount(settings: CurrencySettings, cycle: BudgetCycle) {
        guard let amount = parseRate(budgetText(for: cycle)) else {
            statusMessage = "请填写有效\(cycle.budgetTitle)"
            return
        }

        setBudgetAmount(amount, for: cycle, settings: settings)
        settings.updatedAt = .now
        try? modelContext.save()
        setBudgetText(Self.amountText(for: amount), for: cycle)
        focusedField = nil
        statusMessage = "已保存\(cycle.budgetTitle)"
    }

    private func clearBudgetAmount(settings: CurrencySettings, cycle: BudgetCycle) {
        setBudgetAmount(nil, for: cycle, settings: settings)
        settings.updatedAt = .now
        try? modelContext.save()
        setBudgetText("", for: cycle)
        statusMessage = "已清除\(cycle.budgetTitle)"
    }

    private func updateBudgetAlert(isEnabled: Bool, settings: CurrencySettings) {
        if !isEnabled {
            settings.budgetAlertEnabled = false
            settings.updatedAt = .now
            try? modelContext.save()
            statusMessage = "已关闭预算提醒"
            Task {
                await BudgetNotificationService.removePendingBudgetAlerts()
            }
            return
        }

        statusMessage = "正在请求通知权限..."
        Task {
            let authorization = await BudgetNotificationService.requestAuthorizationIfNeeded()
            await MainActor.run {
                switch authorization {
                case .authorized:
                    settings.budgetAlertEnabled = true
                    settings.updatedAt = .now
                    try? modelContext.save()
                    statusMessage = "预算提醒已开启"
                case .denied:
                    settings.budgetAlertEnabled = false
                    settings.updatedAt = .now
                    try? modelContext.save()
                    statusMessage = "通知权限未开启，请到系统设置允许食光记通知。"
                }
            }
        }
    }

    private func updateBudgetAlertThreshold(percent: Int, settings: CurrencySettings) {
        settings.budgetAlertThreshold = Double(percent) / 100
        settings.updatedAt = .now
        try? modelContext.save()
        if percent >= 100 {
            statusMessage = "预算提醒将只在超支时发送"
        } else {
            statusMessage = "预算提醒阈值已设为 \(percent)%"
        }
    }

    private func saveBudgetRule(settings: CurrencySettings) {
        guard let limit = parseRate(budgetRuleLimitText), let targetValue = budgetRuleTargetValue else {
            statusMessage = "请填写有效分类预算"
            return
        }

        let normalizedTarget = targetValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existingRule = budgetRules.first(where: {
            $0.scope == budgetRuleScope && $0.targetValue.caseInsensitiveCompare(normalizedTarget) == .orderedSame
        }) {
            existingRule.monthlyLimitAmount = limit
            existingRule.currency = settings.statisticsCurrency
            existingRule.isEnabled = true
            existingRule.updatedAt = .now
        } else {
            modelContext.insert(BudgetRule(
                scope: budgetRuleScope,
                targetValue: normalizedTarget,
                monthlyLimitAmount: limit,
                currency: settings.statisticsCurrency
            ))
        }

        try? modelContext.save()
        budgetRuleLimitText = ""
        focusedField = nil
        statusMessage = "已保存分类预算"
    }

    private var budgetRuleTargetValue: String? {
        switch budgetRuleScope {
        case .wheelKind:
            budgetRuleWheelKind.rawValue
        case .mealSlot:
            budgetRuleMealSlot.rawValue
        case .tag:
            budgetRuleTagText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil
                : budgetRuleTagText.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func deleteBudgetRule(_ rule: BudgetRule) {
        modelContext.delete(rule)
        try? modelContext.save()
        statusMessage = "已删除分类预算"
    }

    private func saveManualRate(settings: CurrencySettings) {
        guard let rate = parseRate(manualRateText), manualBaseCurrency != manualTargetCurrency else {
            statusMessage = "请填写有效汇率"
            return
        }

        let snapshot = ExchangeRateSnapshot(
            baseCurrency: manualBaseCurrency,
            targetCurrency: manualTargetCurrency,
            rate: rate,
            rateDate: .now,
            source: "Manual Override",
            isManual: true
        )
        modelContext.insert(snapshot)

        settings.favoriteCurrencies = Array(Set(settings.favoriteCurrencies + [manualBaseCurrency, manualTargetCurrency])).sorted()
        settings.updatedAt = .now
        try? modelContext.save()

        manualRateText = ""
        focusedField = nil
        statusMessage = "已保存手动汇率，后续换算会优先使用它。"
    }

    private func deleteManualRate(_ rate: ExchangeRateSnapshot) {
        modelContext.delete(rate)
        try? modelContext.save()
        statusMessage = "已删除手动汇率"
    }

    private func parseRate(_ text: String) -> Double? {
        guard let value = AppFormatters.decimalNumber(from: text), value > 0 else { return nil }
        return value
    }

    private func budgetText(for cycle: BudgetCycle) -> String {
        switch cycle {
        case .week:
            weeklyBudgetText
        case .month:
            monthlyBudgetText
        case .quarter:
            quarterlyBudgetText
        }
    }

    private func setBudgetText(_ text: String, for cycle: BudgetCycle) {
        switch cycle {
        case .week:
            weeklyBudgetText = text
        case .month:
            monthlyBudgetText = text
        case .quarter:
            quarterlyBudgetText = text
        }
    }

    private func setBudgetAmount(_ amount: Double?, for cycle: BudgetCycle, settings: CurrencySettings) {
        switch cycle {
        case .week:
            settings.weeklyBudgetAmount = amount
        case .month:
            settings.monthlyBudgetAmount = amount
        case .quarter:
            settings.quarterlyBudgetAmount = amount
        }
    }

    private static func amountText(for amount: Double) -> String {
        if amount.rounded() == amount {
            return String(Int(amount))
        }
        return String(amount)
    }

    private func updateAppLock(isOn: Bool, settings: CurrencySettings) {
        guard isOn != settings.appLockEnabled else { return }

        if !isOn {
            settings.appLockEnabled = false
            settings.updatedAt = .now
            try? modelContext.save()
            statusMessage = "隐私锁已关闭"
            return
        }

        if let message = AppLockAuthenticator.availabilityErrorMessage() {
            settings.appLockEnabled = false
            settings.updatedAt = .now
            try? modelContext.save()
            statusMessage = message
            return
        }

        isConfirmingAppLock = true
        statusMessage = "请完成系统验证以开启隐私锁。"

        Task {
            let result = await AppLockAuthenticator.authenticate(reason: "确认身份以开启食光记隐私锁。")
            await MainActor.run {
                isConfirmingAppLock = false

                switch result {
                case .success:
                    settings.appLockEnabled = true
                    settings.updatedAt = .now
                    try? modelContext.save()
                    statusMessage = "隐私锁已开启，下次打开或回到 App 时会要求解锁。"
                case .unavailable(let message), .failed(let message):
                    settings.appLockEnabled = false
                    settings.updatedAt = .now
                    try? modelContext.save()
                    statusMessage = message
                }
            }
        }
    }
}

private struct BudgetAmountSummaryRow: View {
    let title: String
    let amount: Double
    let currency: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(AppFormatters.currency(amount, code: currency))
                .font(.body.weight(.semibold))
        }
    }
}

private struct BudgetRuleEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let rule: BudgetRule

    @State private var monthlyLimitText: String
    @State private var currency: String
    @State private var isEnabled: Bool
    @State private var message: String?
    @State private var isConfirmingDelete = false
    @FocusState private var isLimitFocused: Bool

    init(rule: BudgetRule) {
        self.rule = rule
        _monthlyLimitText = State(initialValue: Self.amountText(for: rule.monthlyLimitAmount))
        _currency = State(initialValue: rule.currency)
        _isEnabled = State(initialValue: rule.isEnabled)
    }

    private var currencyOptions: [String] {
        Array(Set(CurrencyConverter.supportedCurrencies + [rule.currency, currency.uppercased()]))
            .sorted()
    }

    private var parsedLimit: Double? {
        guard let value = AppFormatters.decimalNumber(from: monthlyLimitText), value > 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        parsedLimit != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                SGJGlassContainer(spacing: 18) {
                    VStack(alignment: .leading, spacing: 16) {
                        SGJGlassSection("规则", systemImage: "target") {
                            LabeledContent("类型", value: rule.scope.title)
                            LabeledContent("目标", value: rule.targetTitle)
                            Toggle("启用", isOn: $isEnabled)
                        }

                        SGJGlassSection("预算", systemImage: "creditcard") {
                            TextField("月上限", text: $monthlyLimitText)
                                .keyboardType(.decimalPad)
                                .focused($isLimitFocused)
                                .padding(10)
                                .sgjFieldBackground()

                            HStack {
                                Text("币种")
                                Spacer()
                                Picker("币种", selection: $currency) {
                                    ForEach(currencyOptions, id: \.self) { currency in
                                        Text(currency).tag(currency)
                                    }
                                }
                                .labelsHidden()
                            }
                            .padding(10)
                            .sgjFieldBackground()

                            Text("修改后会立即影响统计页分类预算进度；历史记录原始金额不会被改动。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        SGJGlassSection("危险操作", systemImage: "trash") {
                            Button(role: .destructive) {
                                isConfirmingDelete = true
                            } label: {
                                Label("删除这条分类预算", systemImage: "trash")
                            }
                            .sgjGlassButton(tint: .sgjCoral)
                        }

                        if let message {
                            SGJGlassSection("状态", systemImage: "info.circle") {
                                Text(message)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding()
            }
            .warmBackground()
            .navigationTitle("编辑分类预算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(!canSave)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("保存") { save() }
                        .disabled(!canSave)
                }
            }
            .confirmationDialog(
                "删除分类预算？",
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button("删除", role: .destructive) {
                    delete()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("删除后统计页将不再显示这条分类预算提醒。")
            }
        }
    }

    private func save() {
        guard let limit = parsedLimit else {
            message = "请填写有效月上限"
            return
        }

        rule.monthlyLimitAmount = limit
        rule.currency = currency.uppercased()
        rule.isEnabled = isEnabled
        rule.updatedAt = .now
        do {
            try modelContext.save()
            dismiss()
        } catch {
            message = "保存失败：\(error.localizedDescription)"
        }
    }

    private func delete() {
        modelContext.delete(rule)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            message = "删除失败：\(error.localizedDescription)"
        }
    }

    private static func amountText(for amount: Double) -> String {
        if amount.rounded() == amount {
            return String(Int(amount))
        }
        return String(amount)
    }
}

private enum SettingsInputField: Hashable {
    case weeklyBudget
    case monthlyBudget
    case quarterlyBudget
    case budgetRuleTag
    case budgetRuleLimit
    case manualRate
}
