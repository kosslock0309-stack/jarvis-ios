import SwiftUI

struct WeatherView: View {
    @EnvironmentObject private var weather: WeatherViewModel
    @State private var searchQuery = ""

    var body: some View {
        NavigationStack {
            ZStack {
                HUDBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        currentPanel
                        hourlyPanel
                        dailyPanel
                        placePanel

                        Text("天気データ: Open-Meteo")
                            .font(.caption2)
                            .foregroundStyle(HUDTheme.textSecondary.opacity(0.7))
                    }
                    .padding(16)
                }
                .refreshable {
                    await weather.refresh()
                }
            }
            .navigationTitle("天気")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .task {
                await weather.loadIfNeeded()
            }
        }
    }

    private var currentPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HUDSectionTitle(title: "今日の天気", systemImage: "cloud.sun.fill")

                if let snapshot = weather.snapshot {
                    HStack(spacing: 16) {
                        Image(systemName: WeatherCodeInfo.systemImage(for: snapshot.weatherCode))
                            .font(.system(size: 54))
                            .foregroundStyle(HUDTheme.accent)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(snapshot.placeName)
                                .font(.headline)
                                .foregroundStyle(HUDTheme.textSecondary)
                            Text("\(Int(snapshot.currentTemperature.rounded()))°")
                                .font(.system(size: 52, weight: .bold, design: .rounded))
                                .foregroundStyle(HUDTheme.textPrimary)
                                .monospacedDigit()
                            Text(WeatherCodeInfo.label(for: snapshot.weatherCode))
                                .font(.subheadline)
                                .foregroundStyle(HUDTheme.textPrimary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 6) {
                            if let high = snapshot.todayHigh {
                                Text("最高 \(Int(high.rounded()))°")
                            }
                            if let low = snapshot.todayLow {
                                Text("最低 \(Int(low.rounded()))°")
                            }
                            if let probability = snapshot.todayPrecipitationProbability {
                                Text("降水確率 \(probability)%")
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                        .monospacedDigit()
                    }
                } else if weather.isLoading {
                    HStack(spacing: 10) {
                        ProgressView().tint(HUDTheme.accent)
                        Text("天気を取得中…")
                            .foregroundStyle(HUDTheme.textSecondary)
                    }
                    .font(.subheadline)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(weather.errorMessage ?? "天気をまだ取得できていません。")
                            .font(.subheadline)
                            .foregroundStyle(HUDTheme.textSecondary)
                        Button("再試行") {
                            Task { await weather.refresh() }
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(HUDTheme.accent)
                    }
                }
            }
        }
    }

    private var upcomingHourly: [HourlyWeather] {
        guard let snapshot = weather.snapshot else { return [] }

        // 現在時刻（端末のタイムゾーン）に最も近い時刻以降を24件表示します。
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH"
        let currentHourKey = formatter.string(from: Date())

        let upcoming = snapshot.hourly.filter { String($0.time.prefix(13)) >= currentHourKey }
        let source = upcoming.isEmpty ? snapshot.hourly : upcoming
        return Array(source.prefix(24))
    }

    private var hourlyPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HUDSectionTitle(title: "時間ごとの予報", systemImage: "clock.fill")

                if upcomingHourly.isEmpty {
                    Text("予報データがありません。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(upcomingHourly) { hour in
                                VStack(spacing: 6) {
                                    Text(hour.hourLabel)
                                        .font(.caption)
                                        .foregroundStyle(HUDTheme.textSecondary)
                                    Image(systemName: WeatherCodeInfo.systemImage(for: hour.weatherCode))
                                        .foregroundStyle(HUDTheme.accent)
                                    Text("\(Int(hour.temperature.rounded()))°")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(HUDTheme.textPrimary)
                                        .monospacedDigit()
                                    if let probability = hour.precipitationProbability {
                                        Text("\(probability)%")
                                            .font(.caption2)
                                            .foregroundStyle(HUDTheme.textSecondary)
                                            .monospacedDigit()
                                    }
                                }
                                .frame(width: 52)
                            }
                        }
                    }
                }
            }
        }
    }

    private var dailyPanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HUDSectionTitle(title: "数日分の予報", systemImage: "calendar")

                if let snapshot = weather.snapshot, !snapshot.daily.isEmpty {
                    ForEach(snapshot.daily) { day in
                        HStack(spacing: 12) {
                            Text(day.dateLabel)
                                .font(.subheadline.bold())
                                .foregroundStyle(HUDTheme.textPrimary)
                                .frame(width: 48, alignment: .leading)

                            Image(systemName: WeatherCodeInfo.systemImage(for: day.weatherCode))
                                .foregroundStyle(HUDTheme.accent)
                                .frame(width: 28)

                            Text(WeatherCodeInfo.label(for: day.weatherCode))
                                .font(.subheadline)
                                .foregroundStyle(HUDTheme.textSecondary)
                                .lineLimit(1)

                            Spacer()

                            if let probability = day.precipitationProbabilityMax {
                                Text("\(probability)%")
                                    .font(.caption)
                                    .foregroundStyle(HUDTheme.textSecondary)
                                    .monospacedDigit()
                            }

                            Text("\(Int(day.minTemperature.rounded()))° / \(Int(day.maxTemperature.rounded()))°")
                                .font(.subheadline.bold())
                                .foregroundStyle(HUDTheme.textPrimary)
                                .monospacedDigit()
                        }

                        if day.id != snapshot.daily.last?.id {
                            Divider().overlay(HUDTheme.accentDim.opacity(0.5))
                        }
                    }
                } else {
                    Text("予報データがありません。")
                        .font(.subheadline)
                        .foregroundStyle(HUDTheme.textSecondary)
                }
            }
        }
    }

    private var placePanel: some View {
        HUDPanel {
            VStack(alignment: .leading, spacing: 12) {
                HUDSectionTitle(title: "地域を変更", systemImage: "mappin.and.ellipse")

                Button {
                    weather.useCurrentLocation()
                } label: {
                    Label("現在地の天気にする", systemImage: "location.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(HUDTheme.accent)
                }

                HStack(spacing: 8) {
                    TextField("都市名（例: 大阪）", text: $searchQuery)
                        .textFieldStyle(.plain)
                        .foregroundStyle(HUDTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .submitLabel(.search)
                        .onSubmit {
                            Task { await weather.searchPlaces(query: searchQuery) }
                        }

                    Button("検索") {
                        Task { await weather.searchPlaces(query: searchQuery) }
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(HUDTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if weather.isSearching {
                    HStack(spacing: 10) {
                        ProgressView().tint(HUDTheme.accent)
                        Text("検索中…")
                            .foregroundStyle(HUDTheme.textSecondary)
                    }
                    .font(.subheadline)
                }

                ForEach(weather.searchResults) { place in
                    Button {
                        Task { await weather.select(place) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(HUDTheme.textPrimary)
                                if !place.detail.isEmpty {
                                    Text(place.detail)
                                        .font(.caption)
                                        .foregroundStyle(HUDTheme.textSecondary)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(HUDTheme.accent)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                if let errorMessage = weather.errorMessage, weather.snapshot != nil {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}
