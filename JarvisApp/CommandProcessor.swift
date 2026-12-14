import Foundation

enum AppTab: Int, CaseIterable {
    case home
    case ledger
    case news
    case weather
}

struct CommandResult {
    let response: String
    let tabToOpen: AppTab?
    let newsCategory: NewsCategory?
}

/// 音声・文字コマンドを解釈して家計簿へ記録したり、照会に答えたりします。
@MainActor
struct CommandProcessor {
    let store: TransactionStore
    let weather: WeatherViewModel

    func process(_ rawText: String) -> CommandResult {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return CommandResult(response: "指示が聞き取れませんでした。", tabToOpen: nil, newsCategory: nil)
        }

        // ニュースを開く
        if text.contains("ニュース") {
            let category = NewsCategory.detect(in: text) ?? .general
            return CommandResult(
                response: "\(category.label)のニュースを開きます。",
                tabToOpen: .news,
                newsCategory: category
            )
        }

        // 天気の照会
        if text.contains("天気") {
            if let snapshot = weather.snapshot {
                let label = WeatherCodeInfo.label(for: snapshot.weatherCode)
                let temp = Int(snapshot.currentTemperature.rounded())
                var response = "\(snapshot.placeName)の天気は\(label)、気温は\(temp)度です。"
                if let probability = snapshot.todayPrecipitationProbability {
                    response += "今日の降水確率は\(probability)パーセントです。"
                }
                return CommandResult(response: response, tabToOpen: .weather, newsCategory: nil)
            }
            return CommandResult(
                response: "天気をまだ取得できていません。天気画面を開きます。",
                tabToOpen: .weather,
                newsCategory: nil
            )
        }

        // 今日の支払い照会
        if text.contains("今日") && (text.contains("支払") || text.contains("いくら") || text.contains("支出")) {
            let expenses = store.todayExpenses
            if expenses.isEmpty {
                return CommandResult(response: "今日の支払いはまだ記録されていません。", tabToOpen: nil, newsCategory: nil)
            }
            let detail = expenses
                .map { "\($0.title)が\(YenFormatter.string($0.amount))" }
                .joined(separator: "、")
            return CommandResult(
                response: "今日の支払いは合計\(YenFormatter.string(store.todayExpenseTotal))です。内訳は、\(detail)です。",
                tabToOpen: nil,
                newsCategory: nil
            )
        }

        // 残高照会
        if text.contains("残高") || text.contains("いくら残") {
            return CommandResult(
                response: "現在の残高は\(YenFormatter.string(store.balance))です。今月の収入は\(YenFormatter.string(store.monthIncome()))、支出は\(YenFormatter.string(store.monthExpense()))です。",
                tabToOpen: nil,
                newsCategory: nil
            )
        }

        // 金額があれば記録として扱う
        if let amount = Self.extractAmount(from: text), amount > 0 {
            let isIncome = ["給料", "給与", "収入", "入った", "もらった", "振り込"].contains {
                text.contains($0)
            }
            let kind: TransactionKind = isIncome ? .income : .expense
            let category = MoneyCategory.infer(from: text, kind: kind)
            let title = Self.makeTitle(from: text, fallback: category.label)

            store.add(
                MoneyTransaction(
                    title: title,
                    amount: amount,
                    kind: kind,
                    category: category
                )
            )

            return CommandResult(
                response: "\(category.label)に\(YenFormatter.string(amount))を記録しました。残高は\(YenFormatter.string(store.balance))です。",
                tabToOpen: nil,
                newsCategory: nil
            )
        }

        return CommandResult(
            response: "すみません、その指示はまだ分かりません。「コンビニで850円使った」「残高教えて」「今日の支払いは？」「天気教えて」「ゲームのニュース開いて」のように話しかけてください。",
            tabToOpen: nil,
            newsCategory: nil
        )
    }

    /// 「850円」「1,200円」「1万円」「2万5千円」などから金額を取り出します。
    static func extractAmount(from text: String) -> Int? {
        let normalized = text
            .replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")

        // 万・千を含む表現を優先
        if let amount = matchAmount(pattern: #"([0-9,]+)万([0-9,]+)千円"#, in: normalized, multiplier: (10_000, 1_000)) {
            return amount
        }
        if let amount = matchAmount(pattern: #"([0-9,]+)万円"#, in: normalized, multiplier: (10_000, 0)) {
            return amount
        }
        if let amount = matchAmount(pattern: #"([0-9,]+)千円"#, in: normalized, multiplier: (1_000, 0)) {
            return amount
        }
        if let amount = matchAmount(pattern: #"([0-9,]+)円"#, in: normalized, multiplier: (1, 0)) {
            return amount
        }
        return nil
    }

    private static func matchAmount(
        pattern: String,
        in text: String,
        multiplier: (Int, Int)
    ) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }

        func groupValue(_ index: Int) -> Int? {
            guard index < match.numberOfRanges,
                  let groupRange = Range(match.range(at: index), in: text) else {
                return nil
            }
            return Int(text[groupRange].replacingOccurrences(of: ",", with: ""))
        }

        guard let first = groupValue(1) else { return nil }
        var total = first * multiplier.0
        if multiplier.1 > 0, let second = groupValue(2) {
            total += second * multiplier.1
        }
        return total
    }

    private static func makeTitle(from text: String, fallback: String) -> String {
        var title = text

        // 金額表現を取り除く
        let amountPatterns = [
            #"[0-9,]+万[0-9,]+千円"#,
            #"[0-9,]+万円"#,
            #"[0-9,]+千円"#,
            #"[0-9,]+円"#
        ]
        for pattern in amountPatterns {
            title = title.replacingOccurrences(of: pattern, with: "", options: .regularExpression)
        }

        let removableWords = [
            "使った", "使いました", "買った", "買いました", "支払った", "払った",
            "記録して", "記録", "支出", "収入", "入った", "もらった", "で", "に", "を", "は"
        ]
        for word in removableWords {
            title = title.replacingOccurrences(of: word, with: "")
        }

        title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty || title.count > 24 {
            return fallback
        }
        return title
    }
}
