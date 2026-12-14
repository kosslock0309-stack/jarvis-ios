import SwiftUI

struct LedgerView: View {
    @EnvironmentObject private var store: TransactionStore

    @State private var showingAddSheet = false
    @State private var editingTransaction: MoneyTransaction?

    var body: some View {
        NavigationStack {
            ZStack {
                HUDBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        summaryPanel
                        categoryPanel
                        listPanel
                    }
                    .padding(16)
                }
            }
            .navigationTitle("家計簿")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(HUDTheme.accent)
                    }
                    .accessibilityLabel("記録を追加")
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                TransactionFormView(transaction: nil) { newTransaction in
                    store.add(newTransaction)
                }
            }
            .sheet(item: $editingTransaction) { transaction in
                TransactionFormView(transaction: transaction) { updated in
                    store.update(updated)
                }
            }
        }
    }

    private var summaryPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 10) {
                HUDSectionTitle(title: "残高と今月の収支", systemImage: "yensign.circle.fill")

                Text(YenFormatter.string(store.balance))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(HUDTheme.textPrimary)
                    .monospacedDigit()

                HStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今月の収入")
                            .font(.caption)
                            .foregroundStyle(HUDTheme.textSecondary)
                        Text(YenFormatter.string(store.monthIncome()))
                            .font(.headline)
                            .foregroundStyle(.green)
                            .monospacedDigit()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今月の支出")
                            .font(.caption)
                            .foregroundStyle(HUDTheme.textSecondary)
                        Text(YenFormatter.string(store.monthExpense()))
                            .font(.headline)
                            .foregroundStyle(.orange)
                            .monospacedDigit()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今日の支出")
                            .font(.caption)
                            .foregroundStyle(HUDTheme.textSecondary)
                        Text(YenFormatter.string(store.todayExpenseTotal))
                            .font(.headline)
                            .foregroundStyle(HUDTheme.textPrimary)
                            .monospacedDigit()
                    }
                }
            }
        }
    }

    private var categoryPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HUDSectionTitle(title: "今月のカテゴリ別支出", systemImage: "chart.bar.fill")

                let rows = store.monthExpenseByCategory()
                if rows.isEmpty {
                    Text("今月の支出はまだありません。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                } else {
                    let maxTotal = max(rows.map(\.total).max() ?? 1, 1)
                    ForEach(rows, id: \.category) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Label(row.category.label, systemImage: row.category.systemImage)
                                    .foregroundStyle(HUDTheme.textPrimary)
                                Spacer()
                                Text(YenFormatter.string(row.total))
                                    .foregroundStyle(HUDTheme.textPrimary)
                                    .monospacedDigit()
                            }
                            .font(.subheadline)

                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.white.opacity(0.10))
                                    Capsule()
                                        .fill(row.category.color)
                                        .frame(width: geometry.size.width * CGFloat(row.total) / CGFloat(maxTotal))
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
            }
        }
    }

    private var listPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HUDSectionTitle(title: "明細", systemImage: "list.bullet")
                    Button("追加") {
                        showingAddSheet = true
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(HUDTheme.accent)
                }

                if store.sortedTransactions.isEmpty {
                    Text("まだ記録がありません。右上の＋、またはホームの音声指示から記録できます。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                } else {
                    ForEach(store.sortedTransactions) { transaction in
                        Button {
                            editingTransaction = transaction
                        } label: {
                            TransactionRow(transaction: transaction)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("編集", systemImage: "pencil") {
                                editingTransaction = transaction
                            }
                            Button("削除", systemImage: "trash", role: .destructive) {
                                store.delete(id: transaction.id)
                            }
                        }

                        if transaction.id != store.sortedTransactions.last?.id {
                            Divider().overlay(HUDTheme.accentDim.opacity(0.5))
                        }
                    }
                }
            }
        }
    }
}

struct TransactionRow: View {
    let transaction: MoneyTransaction

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: transaction.date)
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(transaction.category.color.opacity(0.22))
                    .frame(width: 40, height: 40)
                Image(systemName: transaction.category.systemImage)
                    .foregroundStyle(transaction.category.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(HUDTheme.textPrimary)
                    .lineLimit(1)
                Text("\(transaction.category.label)・\(dateLabel)")
                    .font(.caption)
                    .foregroundStyle(HUDTheme.textSecondary)
            }

            Spacer()

            Text((transaction.kind == .income ? "+" : "-") + YenFormatter.string(transaction.amount))
                .font(.subheadline.bold())
                .foregroundStyle(transaction.kind == .income ? .green : .orange)
                .monospacedDigit()
        }
        .contentShape(Rectangle())
    }
}

struct TransactionFormView: View {
    @Environment(\.dismiss) private var dismiss

    let transaction: MoneyTransaction?
    let onSave: (MoneyTransaction) -> Void

    @State private var title: String
    @State private var amountText: String
    @State private var kind: TransactionKind
    @State private var category: MoneyCategory
    @State private var date: Date
    @State private var note: String

    init(transaction: MoneyTransaction?, onSave: @escaping (MoneyTransaction) -> Void) {
        self.transaction = transaction
        self.onSave = onSave
        _title = State(initialValue: transaction?.title ?? "")
        _amountText = State(initialValue: transaction.map { String($0.amount) } ?? "")
        _kind = State(initialValue: transaction?.kind ?? .expense)
        _category = State(initialValue: transaction?.category ?? .food)
        _date = State(initialValue: transaction?.date ?? Date())
        _note = State(initialValue: transaction?.note ?? "")
    }

    private var amount: Int? {
        Int(amountText.replacingOccurrences(of: ",", with: ""))
    }

    private var canSave: Bool {
        (amount ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("種類") {
                    Picker("種類", selection: $kind) {
                        ForEach(TransactionKind.allCases) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("内容") {
                    TextField("項目名（例: コンビニ）", text: $title)
                    HStack {
                        Text("金額")
                        Spacer()
                        TextField("0", text: $amountText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 140)
                        Text("円")
                            .foregroundStyle(.secondary)
                    }
                    Picker("カテゴリ", selection: $category) {
                        ForEach(MoneyCategory.allCases) { category in
                            Label(category.label, systemImage: category.systemImage)
                                .tag(category)
                        }
                    }
                    DatePicker("日時", selection: $date)
                    TextField("メモ（任意）", text: $note)
                }
            }
            .navigationTitle(transaction == nil ? "記録を追加" : "記録を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        guard let amount, amount > 0 else { return }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let saved = MoneyTransaction(
            id: transaction?.id ?? UUID(),
            title: trimmedTitle.isEmpty ? category.label : trimmedTitle,
            amount: amount,
            kind: kind,
            category: category,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        onSave(saved)
        dismiss()
    }
}
