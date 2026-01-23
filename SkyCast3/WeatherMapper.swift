import Foundation

struct CurrentWeatherItem {
    let temperatureText: String
    let conditionText: String
    let systemIconName: String
}

struct WeatherMapper {
    static func makeCurrent(from series: MetNoTimeSeries) -> CurrentWeatherItem {
        let temp = series.data.instant.details.air_temperature
        let symbolCode = bestSymbolCode(from: series)
        return CurrentWeatherItem(
            temperatureText: formattedTemperature(temp),
            conditionText: description(for: symbolCode),
            systemIconName: systemSymbol(for: symbolCode)
        )
    }

    static func makeHourly(from timeseries: [MetNoTimeSeries], now: Date, limit: Int) -> [HourlyItem] {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "h a"

        var items = timeseries
            .filter { $0.time >= now }
            .prefix(limit)
            .map { series in
                let symbolCode = bestSymbolCode(from: series)
                return HourlyItem(
                    hour: formatter.string(from: series.time),
                    temperature: formattedTemperature(series.data.instant.details.air_temperature),
                    systemIconName: systemSymbol(for: symbolCode)
                )
            }

        if !items.isEmpty {
            let first = items[0]
            items[0] = HourlyItem(
                hour: "Now",
                temperature: first.temperature,
                systemIconName: first.systemIconName
            )
        }

        return items
    }

    static func makeDaily(from timeseries: [MetNoTimeSeries], calendar: Calendar = .current) -> [DailyForecastItem] {
        let grouped = Dictionary(grouping: timeseries) { series in
            calendar.startOfDay(for: series.time)
        }

        let sortedDays = grouped.keys.sorted()
        return sortedDays.prefix(7).compactMap { day in
            guard let items = grouped[day], !items.isEmpty else { return nil }
            let temps = items.map { $0.data.instant.details.air_temperature }
            guard let minTemp = temps.min(), let maxTemp = temps.max() else { return nil }
            let symbolCode = mostFrequentSymbol(in: items)
            return DailyForecastItem(
                day: dayLabel(for: day, calendar: calendar),
                minTemperature: minTemp,
                maxTemperature: maxTemp,
                systemIconName: systemSymbol(for: symbolCode)
            )
        }
    }

    private static func formattedTemperature(_ value: Double) -> String {
        "\(Int(round(value)))º"
    }

    private static func dayLabel(for date: Date, calendar: Calendar) -> String {
        if calendar.isDateInToday(date) {
            return "Today"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }

    private static func bestSymbolCode(from series: MetNoTimeSeries) -> String {
        return series.data.next_1_hours?.summary?.symbol_code
            ?? series.data.next_6_hours?.summary?.symbol_code
            ?? series.data.next_12_hours?.summary?.symbol_code
            ?? "cloud"
    }

    private static func mostFrequentSymbol(in items: [MetNoTimeSeries]) -> String {
        let symbols = items.compactMap { series -> String? in
            series.data.next_1_hours?.summary?.symbol_code
        }
        guard !symbols.isEmpty else { return "cloud" }
        let counts = symbols.reduce(into: [:]) { partialResult, code in
            partialResult[code, default: 0] += 1
        }
        return counts.max(by: { $0.value < $1.value })?.key ?? "cloud"
    }

    private static func description(for code: String) -> String {
        switch code {
        case "clearsky_day", "clearsky_night", "clearsky_polartwilight":
            return "Clear sky"
        case "fair_day", "fair_night", "fair_polartwilight":
            return "Fair"
        case "partlycloudy_day", "partlycloudy_night", "partlycloudy_polartwilight":
            return "Partly cloudy"
        case "cloudy":
            return "Cloudy"
        case "lightrain", "lightrainshowers_day", "lightrainshowers_night", "lightrainshowers_polartwilight":
            return "Light rain"
        case "rain", "rainshowers_day", "rainshowers_night", "rainshowers_polartwilight":
            return "Rain"
        case "heavyrain", "heavyrainshowers_day", "heavyrainshowers_night", "heavyrainshowers_polartwilight":
            return "Heavy rain"
        case "snow", "snowshowers_day", "snowshowers_night", "snowshowers_polartwilight":
            return "Snow"
        case "fog":
            return "Fog"
        case "sleet", "sleetshowers_day", "sleetshowers_night", "sleetshowers_polartwilight":
            return "Sleet"
        case "thunderstorm", "rainandthunder", "rainshowersandthunder_day", "rainshowersandthunder_night", "rainshowersandthunder_polartwilight":
            return "Thunderstorm"
        default:
            return "Variable"
        }
    }

    private static func systemSymbol(for code: String) -> String {
        switch code {
        case "clearsky_day":
            return "sun.max.fill"
        case "clearsky_night", "clearsky_polartwilight":
            return "moon.stars.fill"
        case "fair_day":
            return "sun.max"
        case "fair_night", "fair_polartwilight":
            return "moon"
        case "partlycloudy_day", "partlycloudy_polartwilight":
            return "cloud.sun.fill"
        case "partlycloudy_night":
            return "cloud.moon.fill"
        case "cloudy":
            return "cloud.fill"
        case "lightrain", "lightrainshowers_day", "lightrainshowers_night", "lightrainshowers_polartwilight":
            return "cloud.drizzle.fill"
        case "rain", "rainshowers_day", "rainshowers_night", "rainshowers_polartwilight":
            return "cloud.rain.fill"
        case "heavyrain", "heavyrainshowers_day", "heavyrainshowers_night", "heavyrainshowers_polartwilight":
            return "cloud.heavyrain.fill"
        case "snow", "snowshowers_day", "snowshowers_night", "snowshowers_polartwilight":
            return "snow"
        case "fog":
            return "cloud.fog.fill"
        case "sleet", "sleetshowers_day", "sleetshowers_night", "sleetshowers_polartwilight":
            return "cloud.sleet.fill"
        case "thunderstorm", "rainandthunder", "rainshowersandthunder_day", "rainshowersandthunder_night", "rainshowersandthunder_polartwilight":
            return "cloud.bolt.rain.fill"
        default:
            return "cloud"
        }
    }
}
