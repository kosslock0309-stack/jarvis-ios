import Foundation

enum NewsCategory: String, CaseIterable, Identifiable {
    case general
    case game
    case entertainment
    case economy
    case sports

    var id: String { rawValue }

    var label: String {
        switch self {
        case .general: return "総合"
        case .game: return "ゲーム"
        case .entertainment: return "エンタメ"
        case .economy: return "経済"
        case .sports: return "スポーツ"
        }
    }

    /// Google News の RSS（APIキー不要）。
    var feedURL: URL {
        switch self {
        case .general:
            return URL(string: "https://news.google.com/rss?hl=ja&gl=JP&ceid=JP:ja")!
        case .game:
            return Self.searchURL(query: "ゲーム")
        case .entertainment:
            return Self.searchURL(query: "エンタメ")
        case .economy:
            return Self.searchURL(query: "経済")
        case .sports:
            return Self.searchURL(query: "スポーツ")
        }
    }

    private static func searchURL(query: String) -> URL {
        var components = URLComponents(string: "https://news.google.com/rss/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "hl", value: "ja"),
            URLQueryItem(name: "gl", value: "JP"),
            URLQueryItem(name: "ceid", value: "JP:ja")
        ]
        return components.url!
    }

    static func detect(in text: String) -> NewsCategory? {
        if text.contains("ゲーム") { return .game }
        if text.contains("エンタメ") || text.contains("芸能") { return .entertainment }
        if text.contains("経済") || text.contains("株") { return .economy }
        if text.contains("スポーツ") || text.contains("野球") || text.contains("サッカー") { return .sports }
        if text.contains("ニュース") { return .general }
        return nil
    }
}

struct NewsArticle: Identifiable, Equatable {
    var id: String { link.absoluteString + title }
    let title: String
    let link: URL
    let source: String?
    let publishedAt: Date?
}

/// RSS を取得してカテゴリ別に保持します。
@MainActor
final class NewsViewModel: ObservableObject {
    @Published private(set) var articlesByCategory: [NewsCategory: [NewsArticle]] = [:]
    @Published private(set) var loadingCategories: Set<NewsCategory> = []
    @Published var errorMessage: String?

    func articles(for category: NewsCategory) -> [NewsArticle] {
        articlesByCategory[category] ?? []
    }

    func isLoading(_ category: NewsCategory) -> Bool {
        loadingCategories.contains(category)
    }

    func loadIfNeeded(_ category: NewsCategory) async {
        guard articlesByCategory[category] == nil else { return }
        await refresh(category)
    }

    func refresh(_ category: NewsCategory) async {
        guard !loadingCategories.contains(category) else { return }
        loadingCategories.insert(category)
        errorMessage = nil
        defer { loadingCategories.remove(category) }

        do {
            var request = URLRequest(url: category.feedURL)
            request.setValue("JarvisApp/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: request)
            let articles = RSSParser.parse(data: data)
            if articles.isEmpty {
                errorMessage = "ニュースを取得できませんでした。時間をおいて再度お試しください。"
            } else {
                articlesByCategory[category] = articles
            }
        } catch {
            errorMessage = "ニュースを取得できませんでした。通信環境を確認してください。"
        }
    }
}

/// 最小限の RSS 2.0 パーサー。
enum RSSParser {
    static func parse(data: Data) -> [NewsArticle] {
        let delegate = Delegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.articles
    }

    private final class Delegate: NSObject, XMLParserDelegate {
        private(set) var articles: [NewsArticle] = []

        private var currentElement = ""
        private var inItem = false
        private var title = ""
        private var link = ""
        private var pubDate = ""
        private var source = ""

        func parser(
            _ parser: XMLParser,
            didStartElement elementName: String,
            namespaceURI: String?,
            qualifiedName qName: String?,
            attributes attributeDict: [String: String] = [:]
        ) {
            currentElement = elementName
            if elementName == "item" {
                inItem = true
                title = ""
                link = ""
                pubDate = ""
                source = ""
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            guard inItem else { return }
            switch currentElement {
            case "title": title += string
            case "link": link += string
            case "pubDate": pubDate += string
            case "source": source += string
            default: break
            }
        }

        func parser(
            _ parser: XMLParser,
            didEndElement elementName: String,
            namespaceURI: String?,
            qualifiedName qName: String?
        ) {
            if elementName == "item" {
                inItem = false
                let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedLink = link.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedTitle.isEmpty, let url = URL(string: trimmedLink) else { return }

                let trimmedSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
                articles.append(
                    NewsArticle(
                        title: trimmedTitle,
                        link: url,
                        source: trimmedSource.isEmpty ? nil : trimmedSource,
                        publishedAt: Self.parseDate(pubDate)
                    )
                )
            }
            currentElement = ""
        }

        private static func parseDate(_ value: String) -> Date? {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }

            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
            if let date = formatter.date(from: trimmed) {
                return date
            }
            formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
            return formatter.date(from: trimmed)
        }
    }
}
