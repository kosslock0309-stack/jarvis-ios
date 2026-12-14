import Foundation
import SwiftUI

enum TransactionKind: String, Codable, CaseIterable, Identifiable {
    case expense
    case income

    var id: String { rawValue }

    var label: String {
        switch self {
        case .expense: return "支出"
        case .income: return "収入"
        }
    }
}

enum MoneyCategory: String, Codable, CaseIterable, Identifiable {
    case food
    case transport
    case daily
    case entertainment
    case medical
    case housing
    case utilities
    case salary
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .food: return "食費"
        case .transport: return "交通"
        case .daily: return "日用品"
        case .entertainment: return "娯楽"
        case .medical: return "医療"
        case .housing: return "住居"
        case .utilities: return "光熱・通信"
        case .salary: return "給与"
        case .other: return "その他"
        }
    }

    var systemImage: String {
        switch self {
        case .food: return "fork.knife"
        case .transport: return "tram.fill"
        case .daily: return "bag.fill"
        case .entertainment: return "gamecontroller.fill"
        case .medical: return "cross.case.fill"
        case .housing: return "house.fill"
        case .utilities: return "bolt.fill"
        case .salary: return "banknote.fill"
        case .other: return "tag.fill"
        }
    }

    var color: Color {
        switch self {
        case .food: return .orange
        case .transport: return .cyan
        case .daily: return .mint
        case .entertainment: return .purple
        case .medical: return .pink
        case .housing: return .brown
        case .utilities: return .yellow
        case .salary: return .green
        case .other: return .gray
        }
    }

    /// 音声・文字コマンドの文面からカテゴリを推定します。
    static func infer(from text: String, kind: TransactionKind) -> MoneyCategory {
        if kind == .income {
            if text.contains("給料") || text.contains("給与") || text.contains("ボーナス") {
                return .salary
            }
            return .other
        }

        let rules: [(MoneyCategory, [String])] = [
            (.food, ["コンビニ", "ご飯", "ごはん", "ラーメン", "スーパー", "カフェ", "コーヒー", "昼食", "夕食", "朝食", "外食", "弁当", "パン", "飲み物", "食費"]),
            (.transport, ["電車", "バス", "タクシー", "ガソリン", "駐車", "高速", "交通", "定期"]),
            (.utilities, ["電気", "ガス", "水道", "携帯", "スマホ", "通信", "インターネット", "Wi-Fi", "wifi"]),
            (.housing, ["家賃", "住居", "管理費"]),
            (.medical, ["薬", "病院", "医療", "歯医者", "クリニック"]),
            (.entertainment, ["映画", "ゲーム", "本", "漫画", "音楽", "ライブ", "娯楽"]),
            (.daily, ["日用品", "洗剤", "シャンプー", "ティッシュ", "ドラッグストア"])
        ]

        for (category, keywords) in rules where keywords.contains(where: { text.contains($0) }) {
            return category
        }
        return .other
    }
}

struct MoneyTransaction: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    /// 常に正の金額（円）。収入か支出かは kind で表します。
    var amount: Int
    var kind: TransactionKind
    var category: MoneyCategory
    var date: Date
    var note: String

    init(
        id: UUID = UUID(),
        title: String,
        amount: Int,
        kind: TransactionKind,
        category: MoneyCategory,
        date: Date = Date(),
        note: String = ""
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.kind = kind
        self.category = category
        self.date = date
        self.note = note
    }

    var signedAmount: Int {
        kind == .income ? amount : -amount
    }
}

enum YenFormatter {
    static func string(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "ja_JP")
        let number = formatter.string(from: NSNumber(value: abs(value))) ?? "\(abs(value))"
        return (value < 0 ? "-¥" : "¥") + number
    }
}
