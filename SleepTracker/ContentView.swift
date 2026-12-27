import SwiftUI

enum Screen: String, CaseIterable { case night, week, bedtime }

let demoDate = Date(timeIntervalSince1970: 1_797_800_000)
let accent = Color(red: 0.42, green: 0.45, blue: 0.98)
/// The same screens drawn larger on iPad, where the phone sizes would fill only the top half.
#if os(iOS)
let isPad = UIDevice.current.userInterfaceIdiom == .pad
#else
let isPad = false
#endif
let zoom: CGFloat = isPad ? 1.9 : 1

struct ContentView: View {
    var screen: Screen = Screen(rawValue: UserDefaults.standard.string(forKey: "screen") ?? "") ?? .night
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20 * zoom) {
                    Text(demoDate, format: .dateTime.weekday(.wide).day().month(.wide)).foregroundStyle(.secondary)
                    switch screen {
                    case .night: NightView()
                    case .week: WeekView()
                    case .bedtime: BedtimeView()
                    }
                }.font(isPad ? .title : .body).padding(isPad ? 20 : 16).frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(title)
            .background(Color(red: 0.05, green: 0.06, blue: 0.14))
        }.preferredColorScheme(.dark)
    }
    var title: LocalizedStringKey { switch screen { case .night: "Last night"; case .week: "Your week"; case .bedtime: "Bedtime" } }
}

struct Card<C: View>: View {
    @ViewBuilder var content: C
    var body: some View { VStack(alignment: .leading, spacing: 14 * zoom) { content }.padding(20 * zoom).frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(0.08), in: .rect(cornerRadius: 24 * zoom)) }
}
func hours(_ minutes: Int) -> String { Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)) }

struct NightView: View {
    var body: some View {
        Card { Text(hours(452)).font(.system(size: 52 * zoom, weight: .bold)); Bars(values: [30, 60, 90, 70, 100, 80, 95, 60, 40, 75, 50, 20]) }
        ForEach([("Deep sleep", 98), ("Light sleep", 320), ("Awake", 34)], id: \.0) { row in
            Card { HStack { Text(LocalizedStringKey(row.0)); Spacer(); Text(hours(row.1)).bold() } }
        }
    }
}
struct WeekView: View {
    var body: some View {
        Card { Text("Average").foregroundStyle(.secondary); Text(hours(441)).font(.system(size: 44 * zoom, weight: .bold)); Bars(values: [70, 80, 65, 90, 75, 100, 95], days: true) }
    }
}
struct BedtimeView: View {
    var body: some View {
        Card { Text(demoDate, format: .dateTime.hour().minute()).font(.system(size: 60 * zoom, weight: .bold)); Toggle("Remind me 30 minutes before", isOn: .constant(true)).tint(accent) }
        Card { Text("Wind down").font(isPad ? .largeTitle.bold() : .title2.bold()); Button("Start now") {}.buttonStyle(.borderedProminent).controlSize(isPad ? .extraLarge : .regular).tint(accent) }
    }
}
struct Bars: View {
    @Environment(\.calendar) var calendar
    var values: [CGFloat]; var days = false
    var body: some View {
        HStack(alignment: .bottom) { ForEach(values.indices, id: \.self) { i in VStack {
            RoundedRectangle(cornerRadius: 6 * zoom).fill(accent.gradient).frame(height: values[i] * (isPad ? 4.4 : 1.8))
            if days { Text(calendar.veryShortStandaloneWeekdaySymbols[i]).font(isPad ? .title2 : .caption) }
        } } }
    }
}

#Preview("night") { ContentView(screen: .night) }
#Preview("week") { ContentView(screen: .week) }
#Preview("bedtime") { ContentView(screen: .bedtime) }
