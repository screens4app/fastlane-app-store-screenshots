import SwiftUI

/// The same three screens as in SleepTracker, with the same data, laid out for the watch.
enum Screen: String { case night, week, bedtime }

let demoDate = Date(timeIntervalSince1970: 1_797_800_000)
let accent = Color(red: 0.42, green: 0.45, blue: 0.98)
func hours(_ minutes: Int) -> String { Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)) }

@main struct SleepTrackerWatchApp: App {
    let screen = Screen(rawValue: UserDefaults.standard.string(forKey: "screen") ?? "") ?? .night
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Group {
                    switch screen {
                    case .night: NightView()
                    case .week: WeekView()
                    case .bedtime: BedtimeView()
                    }
                }
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .containerBackground(Color(red: 0.05, green: 0.06, blue: 0.2).gradient, for: .navigation)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline) // a large title runs into the clock
            }
        }
    }
    var title: LocalizedStringKey { switch screen { case .night: "Last night"; case .week: "Your week"; case .bedtime: "Bedtime" } }
}

struct Time: View {
    var text: String
    var body: some View { Text(text).font(.system(size: 32, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6) }
}
struct NightView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Time(text: hours(452))
            Bars(values: [30, 60, 90, 70, 100, 80, 95, 60, 40, 75, 50, 20])
            HStack { Text("Deep sleep").foregroundStyle(.secondary); Spacer(); Text(hours(98)).bold() }.font(.footnote).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}
struct WeekView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Average").font(.footnote).foregroundStyle(.secondary)
            Time(text: hours(441))
            Bars(values: [70, 80, 65, 90, 75, 100, 95], days: true)
        }
    }
}
struct BedtimeView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(demoDate, format: .dateTime.hour().minute()).font(.system(size: 44, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            Text("Remind me 30 minutes before").font(.footnote).foregroundStyle(.secondary)
            Button("Start now") {}.buttonStyle(.borderedProminent).tint(accent)
        }
    }
}
struct Bars: View {
    @Environment(\.calendar) var calendar
    var values: [CGFloat]; var days = false
    var body: some View {
        GeometryReader { area in
            HStack(alignment: .bottom, spacing: 4) { ForEach(values.indices, id: \.self) { i in VStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 4).fill(accent.gradient).frame(height: values[i] / 100 * (area.size.height - (days ? 16 : 0)))
                if days { Text(calendar.veryShortStandaloneWeekdaySymbols[i]).font(.system(size: 11)).frame(height: 14) }
            } } }.frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}
