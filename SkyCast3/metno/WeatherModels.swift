import Foundation

struct MetNoResponse: Decodable {
    let properties: MetNoProperties
}

struct MetNoProperties: Decodable {
    let timeseries: [MetNoTimeSeries]
}

struct MetNoTimeSeries: Decodable {
    let time: Date
    let data: MetNoDataBlock
}

struct MetNoDataBlock: Decodable {
    let instant: MetNoInstant
    let next_1_hours: MetNoNextHours?
    let next_6_hours: MetNoNextHours?
    let next_12_hours: MetNoNextHours?
}

struct MetNoInstant: Decodable {
    let details: MetNoInstantDetails
}

struct MetNoInstantDetails: Decodable {
    let air_temperature: Double
}

struct MetNoNextHours: Decodable {
    let summary: MetNoSummary?
    let details: MetNoNextHoursDetails?
}

struct MetNoSummary: Decodable {
    let symbol_code: String
}

struct MetNoNextHoursDetails: Decodable {
    let precipitation_amount: Double?
}
