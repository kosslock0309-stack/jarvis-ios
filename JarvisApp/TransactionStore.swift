import Foundation

/// 家計簿データを端末内の Documents/transactions.json に保存します。
/// 外部サーバーへ送信されることはありません。
@MainActor
final class TransactionStore: ObservableObject {
    @Published private(set) var transactions: [MoneyTransaction] = [] {
        didSet {
            if !isLoading {
                save()
            }
        }
    }

    private var isLoading = false

    private var fileURL: URL {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return directory.appendingPathComponent("transactions.json")
    }

    init() {
        load()
    }

    // MARK: - CRUD

    func add(_ transaction: MoneyTransaction) {
        transactions.append(transaction)
    }

    func update(_ transaction: MoneyTransaction) {
        guard let index = transactions.firstIndex(where: { $0.id == transaction.id }) else { return }
        transactions[index] = transaction
    }

    func delete(id: UUID) {
        transactions.removeAll { $0.id == id }
    }

    // MARK: - 集計

    var sortedTransactions: [MoneyTransaction] {
        transactions.sorted { $0.date > $1.date }
    }

    /// 全記録から計算した残高。
    var balance: Int {
        transactions.reduce(0) { $0 + $1.signedAmount }
    }

    var todayTransactions: [MoneyTransaction] {
        let calendar = Calendar.current
        return sortedTransactions.filter { calendar.isDateInToday($0.date) }
    }

    var todayExpenses: [MoneyTransaction] {
        todayTransactions.filter { $0.kind == .expense }
    }

    var todayExpenseTotal: Int {
        todayExpenses.reduce(0) { $0 + $1.amount }
    }

    func monthTransactions(containing date: Date = Date()) -> [MoneyTransaction] {
        let calendar = Calendar.current
        return transactions.filter {
            calendar.isDate($0.date, equalTo: date, toGranularity: .month)
        }
    }

    func monthIncome(containing date: Date = Date()) -> Int {
        monthTransactions(containing: date)
            .filter { $0.kind == .income }
            .reduce(0) { $0 + $1.amount }
    }

    func monthExpense(containing date: Date = Date()) -> Int {
        monthTransactions(containing: date)
            .filter { $0.kind == .expense }
            .reduce(0) { $0 + $1.amount }
    }

    /// 今月の支出をカテゴリ別に集計し、金額の大きい順に返します。
    func monthExpenseByCategory(containing date: Date = Date()) -> [(category: MoneyCategory, total: Int)] {
        let grouped = Dictionary(grouping: monthTransactions(containing: date).filter { $0.kind == .expense }) {
            $0.category
        }
        return grouped
            .map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    // MARK: - 永続化

    private func load() {
        isLoading = true
        defer { isLoading = false }

        guard let data = try? Data(contentsOf: fileURL) else {
            transactions = []
            return
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        transactions = (try? decoder.decode([MoneyTransaction].self, from: data)) ?? []
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(transactions) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
