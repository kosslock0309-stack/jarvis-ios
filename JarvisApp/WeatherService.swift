import CoreLocation
import Foundation

struct HourlyWeather: Identifiable, Equatable {
    var id: String { time }
    let time: String          // 例: "2026-12-14T13:00"
    let temperature: Double
    let precipitationProbability: Int?
    let weatherCode: Int

    var hourLabel: String {
        // "2026-12-14T13:00" -> "13時"
        let parts = time.split(separator: "T")
        guard parts.count == 2 else { return time }
        let hour = parts[1].prefix(2)
        return "\(Int(hour) ?? 0)時"
    }
}

struct DailyWeather: Identifiable, Equatable {
    var id: String { date }
    let date: String          // 例: "2026-12-14"
    let weatherCode: Int
    let maxTemperature: Double
    let minTemperature: Double
    let precipitationProbabilityMax: Int?

    var dateLabel: String {
        let parts = date.split(separator: "-")
        guard parts.count == 3 else { return date }
        return "\(Int(parts[1]) ?? 0)/\(Int(parts[2]) ?? 0)"
    }
}

struct WeatherSnapshot: Equatable {
    let placeName: String
    let currentTemperature: Double
    let weatherCode: Int
    let todayHigh: Double?
    let todayLow: Double?
    let todayPrecipitationProbability: Int?
    let hourly: [HourlyWeather]
    let daily: [DailyWeather]
    let fetchedAt: Date
}

struct PlaceCandidate: Identifiable, Equatable {
    var id: String { "\(latitude),\(longitude),\(name)" }
    let name: String
    let detail: String
    let latitude: Double
    let longitude: Double
}

enum WeatherCodeInfo {
    static func label(for code: Int) -> String {
        switch code {
        case 0: return "快晴"
        case 1: return "晴れ"
        case 2: return "晴れ時々曇り"
        case 3: return "曇り"
        case 45, 48: return "霧"
        case 51, 53, 55: return "霧雨"
        case 56, 57: return "着氷性の霧雨"
        case 61, 63, 65: return "雨"
        case 66, 67: return "着氷性の雨"
        case 71, 73, 75, 77: return "雪"
        case 80, 81, 82: return "にわか雨"
        case 85, 86: return "にわか雪"
        case 95: return "雷雨"
        case 96, 99: return "雹を伴う雷雨"
        default: return "不明"
        }
    }

    static func systemImage(for code: Int) -> String {
        switch code {
        case 0, 1: return "sun.max.fill"
        case 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65, 66, 67, 80, 81, 82: return "cloud.rain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 95, 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}

/// Open-Meteo（APIキー不要）から天気を取得します。
@MainActor
final class WeatherViewModel: ObservableObject {
    @Published private(set) var snapshot: WeatherSnapshot?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var placeName: String
    @Published private(set) var searchResults: [PlaceCandidate] = []
    @Published private(set) var isSearching = false

    private var latitude: Double
    private var longitude: Double
    private let locationProvider = LocationProvider()

    private enum DefaultsKey {
        static let placeName = "weather.placeName"
        static let latitude = "weather.latitude"
        static let longitude = "weather.longitude"
    }

    init() {
        let defaults = UserDefaults.standard
        placeName = defaults.string(forKey: DefaultsKey.placeName) ?? "東京"
        latitude = defaults.object(forKey: DefaultsKey.latitude) as? Double ?? 35.6762
        longitude = defaults.object(forKey: DefaultsKey.longitude) as? Double ?? 139.6503
    }

    func loadIfNeeded() async {
        guard snapshot == nil, !isLoading else { return }
        await refresh()
    }

    func refresh() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            snapshot = try await Self.fetchWeather(
                latitude: latitude,
                longitude: longitude,
                placeName: placeName
            )
        } catch {
            errorMessage = "天気を取得できませんでした。通信環境を確認して、もう一度お試しください。"
        }
    }

    func select(_ place: PlaceCandidate) async {
        placeName = place.name
        latitude = place.latitude
        longitude = place.longitude
        searchResults = []
        persistPlace()
        await refresh()
    }

    func useCurrentLocation() {
        isLoading = true
        errorMessage = nil

        locationProvider.requestLocation { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success(let coordinate):
                    self.placeName = "現在地"
                    self.latitude = coordinate.latitude
                    self.longitude = coordinate.longitude
                    self.persistPlace()
                    await self.refresh()
                case .failure:
                    self.isLoading = false
                    self.errorMessage = "現在地を取得できませんでした。設定アプリで位置情報の許可を確認してください。"
                }
            }
        }
    }

    func searchPlaces(query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        defer { isSearching = false }

        do {
            searchResults = try await Self.searchPlaces(query: trimmed)
            if searchResults.isEmpty {
                errorMessage = "「\(trimmed)」に一致する地域が見つかりませんでした。"
            }
        } catch {
            errorMessage = "地域検索に失敗しました。通信環境を確認してください。"
        }
    }

    private func persistPlace() {
        let defaults = UserDefaults.standard
        defaults.set(placeName, forKey: DefaultsKey.placeName)
        defaults.set(latitude, forKey: DefaultsKey.latitude)
        defaults.set(longitude, forKey: DefaultsKey.longitude)
    }

    // MARK: - Open-Meteo API

    private struct ForecastResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
        }
        struct Hourly: Decodable {
            let time: [String]
            let temperature_2m: [Double]
            let precipitation_probability: [Int?]?
            let weather_code: [Int]
        }
        struct Daily: Decodable {
            let time: [String]
            let weather_code: [Int]
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
            let precipitation_probability_max: [Int?]?
        }
        let current: Current
        let hourly: Hourly
        let daily: Daily
    }

    private struct GeocodingResponse: Decodable {
        struct Result: Decodable {
            let name: String
            let latitude: Double
            let longitude: Double
            let country: String?
            let admin1: String?
        }
        let results: [Result]?
    }

    private static func fetchWeather(
        latitude: Double,
        longitude: Double,
        placeName: String
    ) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "hourly", value: "temperature_2m,precipitation_probability,weather_code"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]

        let (data, _) = try await URLSession.shared.data(from: components.url!)
        let response = try JSONDecoder().decode(ForecastResponse.self, from: data)

        let hourly: [HourlyWeather] = response.hourly.time.indices.map { index in
            HourlyWeather(
                time: response.hourly.time[index],
                temperature: response.hourly.temperature_2m[index],
                precipitationProbability: response.hourly.precipitation_probability?[index] ?? nil,
                weatherCode: response.hourly.weather_code[index]
            )
        }

        let daily: [DailyWeather] = response.daily.time.indices.map { index in
            DailyWeather(
                date: response.daily.time[index],
                weatherCode: response.daily.weather_code[index],
                maxTemperature: response.daily.temperature_2m_max[index],
                minTemperature: response.daily.temperature_2m_min[index],
                precipitationProbabilityMax: response.daily.precipitation_probability_max?[index] ?? nil
            )
        }

        return WeatherSnapshot(
            placeName: placeName,
            currentTemperature: response.current.temperature_2m,
            weatherCode: response.current.weather_code,
            todayHigh: daily.first?.maxTemperature,
            todayLow: daily.first?.minTemperature,
            todayPrecipitationProbability: daily.first?.precipitationProbabilityMax ?? nil,
            hourly: hourly,
            daily: daily,
            fetchedAt: Date()
        )
    }

    private static func searchPlaces(query: String) async throws -> [PlaceCandidate] {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "6"),
            URLQueryItem(name: "language", value: "ja"),
            URLQueryItem(name: "format", value: "json")
        ]

        let (data, _) = try await URLSession.shared.data(from: components.url!)
        let response = try JSONDecoder().decode(GeocodingResponse.self, from: data)

        return (response.results ?? []).map { result in
            let detailParts = [result.admin1, result.country].compactMap { $0 }
            return PlaceCandidate(
                name: result.name,
                detail: detailParts.joined(separator: " / "),
                latitude: result.latitude,
                longitude: result.longitude
            )
        }
    }
}

/// 現在地を1回だけ取得する小さなヘルパー。
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var completion: ((Result<CLLocationCoordinate2D, Error>) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestLocation(completion: @escaping (Result<CLLocationCoordinate2D, Error>) -> Void) {
        self.completion = completion

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            finish(.failure(CLError(.denied)))
        @unknown default:
            finish(.failure(CLError(.denied)))
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard completion != nil else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            finish(.failure(CLError(.denied)))
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finish(.failure(CLError(.locationUnknown)))
            return
        }
        finish(.success(location.coordinate))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(.failure(error))
    }

    private func finish(_ result: Result<CLLocationCoordinate2D, Error>) {
        let handler = completion
        completion = nil
        handler?(result)
    }
}
