import SwiftUI

struct NewsView: View {
    @EnvironmentObject private var news: NewsViewModel
    @Binding var selectedCategory: NewsCategory

    var body: some View {
        NavigationStack {
            ZStack {
                HUDBackground()

                VStack(spacing: 12) {
                    categoryChips

                    if news.isLoading(selectedCategory), news.articles(for: selectedCategory).isEmpty {
                        Spacer()
                        ProgressView("ニュースを取得中…")
                            .tint(HUDTheme.accent)
                            .foregroundStyle(HUDTheme.textSecondary)
                        Spacer()
                    } else if news.articles(for: selectedCategory).isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.largeTitle)
                                .foregroundStyle(HUDTheme.accent)
                            Text(news.errorMessage ?? "ニュースをまだ取得できていません。")
                                .font(.subheadline)
                                .foregroundStyle(HUDTheme.textSecondary)
                                .multilineTextAlignment(.center)
                            Button("再試行") {
                                Task { await news.refresh(selectedCategory) }
                            }
                            .font(.subheadline.bold())
                            .foregroundStyle(HUDTheme.accent)
                        }
                        .padding(24)
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(news.articles(for: selectedCategory)) { article in
                                    Link(destination: article.link) {
                                        HUDPanel {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(article.title)
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(HUDTheme.textPrimary)
                                                    .multilineTextAlignment(.leading)
                                                    .fixedSize(horizontal: false, vertical: true)

                                                HStack(spacing: 8) {
                                                    if let source = article.source {
                                                        Text(source)
                                                    }
                                                    if let publishedAt = article.publishedAt {
                                                        Text(Self.relativeLabel(for: publishedAt))
                                                    }
                                                    Spacer()
                                                    Image(systemName: "arrow.up.right.square")
                                                        .foregroundStyle(HUDTheme.accent)
                                                }
                                                .font(.caption)
                                                .foregroundStyle(HUDTheme.textSecondary)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        }
                        .refreshable {
                            await news.refresh(selectedCategory)
                        }
                    }
                }
                .padding(.top, 12)
            }
            .navigationTitle("ニュース")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task(id: selectedCategory) {
                await news.loadIfNeeded(selectedCategory)
            }
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(NewsCategory.allCases) { category in
                    Button {
                        selectedCategory = category
                    } label: {
                        Text(category.label)
                            .font(.subheadline.bold())
                            .foregroundStyle(selectedCategory == category ? .black : HUDTheme.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(selectedCategory == category ? HUDTheme.accent : Color.clear)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(HUDTheme.accentDim, lineWidth: 1)
                            )
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private static func relativeLabel(for date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
