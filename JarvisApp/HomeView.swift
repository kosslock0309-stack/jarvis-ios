import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var weather: WeatherViewModel
    @EnvironmentObject private var news: NewsViewModel

    @Binding var selectedTab: AppTab
    @Binding var selectedNewsCategory: NewsCategory

    var body: some View {
        NavigationStack {
            ZStack {
                HUDBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        header
                        briefingPanel
                        balancePanel
                        todayPanel
                        weatherPanel
                        topNewsPanel
                        VoiceCommandPanel(
                            selectedTab: $selectedTab,
                            selectedNewsCategory: $selectedNewsCategory
                        )
                    }
                    .padding(16)
                }
            }
            .navigationTitle("ジャービス")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task {
                await weather.loadIfNeeded()
                await news.loadIfNeeded(.general)
            }
            .refreshable {
                await weather.refresh()
                await news.refresh(.general)
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return "おはようございます"
        case 11..<17: return "こんにちは"
        default: return "こんばんは"
        }
    }

    private var todayLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日（E）"
        return formatter.string(from: Date())
    }

    private var header: some View {
        VStack(spacing: 10) {
            ArcCoreView(size: 132)
            Text(greeting)
                .font(.title2.bold())
                .foregroundStyle(HUDTheme.textPrimary)
            Text(todayLabel)
                .font(.subheadline)
                .foregroundStyle(HUDTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var briefingText: String {
        var parts: [String] = []

        if let snapshot = weather.snapshot {
            let label = WeatherCodeInfo.label(for: snapshot.weatherCode)
            let temp = Int(snapshot.currentTemperature.rounded())
            parts.append("\(snapshot.placeName)は\(label)、\(temp)度です。")
        }

        parts.append("残高は\(YenFormatter.string(store.balance))、今日の支出は\(YenFormatter.string(store.todayExpenseTotal))です。")

        if let headline = news.articles(for: .general).first {
            parts.append("トップニュースは「\(headline.title)」です。")
        }

        return parts.joined()
    }

    private var briefingPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 8) {
                HUDSectionTitle(title: "ブリーフィング", systemImage: "waveform")
                Text(briefingText)
                    .font(.body)
                    .foregroundStyle(HUDTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var balancePanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 10) {
                HUDSectionTitle(title: "家計簿", systemImage: "yensign.circle.fill")

                Text("残高")
                    .font(.caption)
                    .foregroundStyle(HUDTheme.textSecondary)
                Text(YenFormatter.string(store.balance))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(HUDTheme.textPrimary)
                    .monospacedDigit()

                HStack(spacing: 20) {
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
                    Spacer()
                    Button("家計簿を開く") {
                        selectedTab = .ledger
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(HUDTheme.accent)
                }
            }
        }
    }

    private var todayPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 10) {
                HUDSectionTitle(title: "今日の支払い項目", systemImage: "list.bullet.rectangle")

                if store.todayExpenses.isEmpty {
                    Text("今日の支払いはまだ記録されていません。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                } else {
                    ForEach(store.todayExpenses) { transaction in
                        HStack(spacing: 10) {
                            Image(systemName: transaction.category.systemImage)
                                .foregroundStyle(transaction.category.color)
                                .frame(width: 24)
                            Text(transaction.title)
                                .foregroundStyle(HUDTheme.textPrimary)
                            Spacer()
                            Text(YenFormatter.string(transaction.amount))
                                .foregroundStyle(HUDTheme.textPrimary)
                                .monospacedDigit()
                        }
                        .font(.subheadline)
                    }

                    Divider().overlay(HUDTheme.accentDim)

                    HStack {
                        Text("合計")
                            .foregroundStyle(HUDTheme.textSecondary)
                        Spacer()
                        Text(YenFormatter.string(store.todayExpenseTotal))
                            .font(.headline)
                            .foregroundStyle(HUDTheme.textPrimary)
                            .monospacedDigit()
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var weatherPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 10) {
                HUDSectionTitle(title: "今日の天気", systemImage: "cloud.sun.fill")

                if let snapshot = weather.snapshot {
                    HStack(spacing: 14) {
                        Image(systemName: WeatherCodeInfo.systemImage(for: snapshot.weatherCode))
                            .font(.system(size: 38))
                            .foregroundStyle(HUDTheme.accent)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(snapshot.placeName)・\(WeatherCodeInfo.label(for: snapshot.weatherCode))")
                                .font(.headline)
                                .foregroundStyle(HUDTheme.textPrimary)
                            Text("\(Int(snapshot.currentTemperature.rounded()))°")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(HUDTheme.textPrimary)
                                .monospacedDigit()
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 3) {
                            if let high = snapshot.todayHigh, let low = snapshot.todayLow {
                                Text("最高 \(Int(high.rounded()))° / 最低 \(Int(low.rounded()))°")
                            }
                            if let probability = snapshot.todayPrecipitationProbability {
                                Text("降水確率 \(probability)%")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(HUDTheme.textSecondary)
                    }
                } else if weather.isLoading {
                    HStack(spacing: 10) {
                        ProgressView().tint(HUDTheme.accent)
                        Text("天気を取得中…")
                            .foregroundStyle(HUDTheme.textSecondary)
                    }
                    .font(.subheadline)
                } else {
                    Text(weather.errorMessage ?? "天気をまだ取得できていません。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                }

                Button("天気を詳しく見る") {
                    selectedTab = .weather
                }
                .font(.subheadline.bold())
                .foregroundStyle(HUDTheme.accent)
            }
        }
    }

    private var topNewsPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 10) {
                HUDSectionTitle(title: "トップニュース", systemImage: "newspaper.fill")

                let articles = Array(news.articles(for: .general).prefix(3))
                if articles.isEmpty {
                    if news.isLoading(.general) {
                        HStack(spacing: 10) {
                            ProgressView().tint(HUDTheme.accent)
                            Text("ニュースを取得中…")
                                .foregroundStyle(HUDTheme.textSecondary)
                        }
                        .font(.subheadline)
                    } else {
                        Text(news.errorMessage ?? "ニュースをまだ取得できていません。")
                            .font(.subheadline)
                            .foregroundStyle(HUDTheme.textSecondary)
                    }
                } else {
                    ForEach(articles) { article in
                        Link(destination: article.link) {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(HUDTheme.accent)
                                    .padding(.top, 3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(article.title)
                                        .font(.subheadline)
                                        .foregroundStyle(HUDTheme.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    if let source = article.source {
                                        Text(source)
                                            .font(.caption)
                                            .foregroundStyle(HUDTheme.textSecondary)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                }

                Button("ニュースを開く") {
                    selectedNewsCategory = .general
                    selectedTab = .news
                }
                .font(.subheadline.bold())
                .foregroundStyle(HUDTheme.accent)
            }
        }
    }
}
