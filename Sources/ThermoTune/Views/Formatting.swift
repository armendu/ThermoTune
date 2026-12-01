import SwiftUI

extension Double {
    /// In the unit chosen in Settings, without the unit.
    var degreesNumber: String {
        "\(Int(TemperatureUnit.current.convert(self).rounded()))"
    }
    /// In the unit chosen in Settings, unit included.
    var degrees: String { degreesNumber + TemperatureUnit.current.symbol }
    var rpm: String { self < 1 ? String(localized: "Off") : "\(Int(rounded()).formatted()) RPM" }
}

/// The thermal scale in Assets.xcassets. Each step is darker than the one below it as well as a
/// different hue, so the steps still read apart without colour vision; the light-appearance values
/// keep 4.5:1 on white.
extension Color {
    static let thermalIdle = Color("ThermalIdle")
    static let thermalCool = Color("ThermalCool")
    static let thermalWarm = Color("ThermalWarm")
    static let thermalHot = Color("ThermalHot")
    /// From 95 °C, where Fixed and Curve profiles go to full speed.
    static let thermalCritical = Color("ThermalCritical")
    static let chartGPU = Color("ChartGPU")

    static func temperature(_ value: Double) -> Color {
        switch value {
        case ..<45: return .thermalIdle
        case ..<60: return .thermalCool
        case ..<80: return .thermalWarm
        case ..<95: return .thermalHot
        default: return .thermalCritical
        }
    }
}

struct TemperatureDot: View {
    let value: Double

    var body: some View {
        Circle()
            .fill(Color.temperature(value))
            .frame(width: 6, height: 6)
    }
}

extension Binding where Value == Bool {
    /// True while `optional` holds a value; setting it to false clears it.
    init<Wrapped>(isPresent optional: Binding<Wrapped?>) {
        self.init(get: { optional.wrappedValue != nil },
                  set: { if !$0 { optional.wrappedValue = nil } })
    }
}

/// CPU, GPU and the hottest of the two, as a picker's choices.
struct SensorGroupOptions: View {
    var body: some View {
        ForEach(SensorSource.groups) { Text($0.title).tag($0) }
    }
}
