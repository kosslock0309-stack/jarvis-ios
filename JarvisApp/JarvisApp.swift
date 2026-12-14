import SwiftUI

@main
struct JarvisApp: App {
    @StateObject private var store = TransactionStore()
    @StateObject private var weather = WeatherViewModel()
    @StateObject private var news = NewsViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(weather)
                .environmentObject(news)
        }
    }
}
