import SwiftUI

struct ContentView: View {
    @State private var selectedTab: AppTab = .home
    @State private var selectedNewsCategory: NewsCategory = .general

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(
                selectedTab: $selectedTab,
                selectedNewsCategory: $selectedNewsCategory
            )
            .tabItem {
                Label("ホーム", systemImage: "circle.hexagongrid.fill")
            }
            .tag(AppTab.home)

            LedgerView()
                .tabItem {
                    Label("家計簿", systemImage: "yensign.circle.fill")
                }
                .tag(AppTab.ledger)

            NewsView(selectedCategory: $selectedNewsCategory)
                .tabItem {
                    Label("ニュース", systemImage: "newspaper.fill")
                }
                .tag(AppTab.news)

            WeatherView()
                .tabItem {
                    Label("天気", systemImage: "cloud.sun.fill")
                }
                .tag(AppTab.weather)
        }
        .tint(HUDTheme.accent)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .environmentObject(TransactionStore())
        .environmentObject(WeatherViewModel())
        .environmentObject(NewsViewModel())
}
