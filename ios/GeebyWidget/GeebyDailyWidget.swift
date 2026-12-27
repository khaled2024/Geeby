import SwiftUI
import WidgetKit

// MARK: - Geeby Cairo Paper Home Screen Widget (WidgetKit — iOS 16+)
// Attach this file to a Widget Extension target in Xcode with App Group:
// "group.com.geeby.shared" (enabled on both Runner & Widget Extension targets).

struct GeebyWidgetEntry: TimelineEntry {
  let date: Date
  let safeToSpendToday: Double
  let remainingBudget: Double
  let daysRemaining: Int
  let privacyHidden: Bool
  let isEnglish: Bool
}

struct GeebyWidgetProvider: TimelineProvider {
  private let appGroupId = "group.com.geeby.shared"

  func placeholder(in context: Context) -> GeebyWidgetEntry {
    GeebyWidgetEntry(
      date: Date(),
      safeToSpendToday: 500,
      remainingBudget: 8500,
      daysRemaining: 12,
      privacyHidden: false,
      isEnglish: false
    )
  }

  func getSnapshot(in context: Context, completion: @escaping (GeebyWidgetEntry) -> Void) {
    completion(loadEntry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<GeebyWidgetEntry>) -> Void) {
    let entry = loadEntry()
    let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
    completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
  }

  private func loadEntry() -> GeebyWidgetEntry {
    let defaults = UserDefaults(suiteName: appGroupId) ?? UserDefaults.standard
    return GeebyWidgetEntry(
      date: Date(),
      safeToSpendToday: defaults.double(forKey: "safeToSpendToday"),
      remainingBudget: defaults.double(forKey: "remainingBudget"),
      daysRemaining: defaults.integer(forKey: "daysRemaining"),
      privacyHidden: defaults.bool(forKey: "privacyHidden"),
      isEnglish: (defaults.string(forKey: "localeCode") ?? "ar") == "en"
    )
  }
}

struct GeebyDailyWidgetView: View {
  @Environment(\.colorScheme) var scheme
  let entry: GeebyWidgetEntry

  private var paperBg: Color {
    scheme == .dark ? Color(red: 0.08, green: 0.07, blue: 0.06) : Color(red: 0.97, green: 0.95, blue: 0.93)
  }
  private var ink: Color {
    scheme == .dark ? Color(red: 0.96, green: 0.94, blue: 0.90) : Color(red: 0.11, green: 0.10, blue: 0.09)
  }
  private var sage: Color {
    scheme == .dark ? Color(red: 0.26, green: 0.66, blue: 0.49) : Color(red: 0.18, green: 0.48, blue: 0.36)
  }
  private var terra: Color {
    scheme == .dark ? Color(red: 0.88, green: 0.43, blue: 0.27) : Color(red: 0.65, green: 0.25, blue: 0.12)
  }

  private func formatAmount(_ value: Double) -> String {
    if entry.privacyHidden { return "••••" }
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 0
    let num = formatter.string(from: NSNumber(value: value)) ?? "0"
    return entry.isEnglish ? "EGP \(num)" : "\(num) ج.م"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(entry.isEnglish ? "Geeby" : "جَيْبي")
          .font(.system(size: 13, weight: .bold, design: .serif))
          .foregroundColor(terra)
        Spacer()
        Link(destination: URL(string: "geeby://quick-add")!) {
          Image(systemName: "plus.circle.fill")
            .font(.system(size: 20))
            .foregroundColor(ink)
        }
      }

      Text(entry.isEnglish ? "Safe to Spend Today" : "المتاح تصرفه النهارده")
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(sage)

      Text(formatAmount(entry.safeToSpendToday))
        .font(.system(size: 22, weight: .bold, design: .serif))
        .foregroundColor(ink)
        .minimumScaleFactor(0.7)
        .lineLimit(1)

      Spacer()

      HStack {
        Text(entry.isEnglish ? "Cycle left" : "متبقي بالشهر")
          .font(.system(size: 10, weight: .medium))
          .foregroundColor(.secondary)
        Spacer()
        Text(formatAmount(entry.remainingBudget))
          .font(.system(size: 11, weight: .semibold, design: .monospaced))
          .foregroundColor(ink)
      }
    }
    .padding(14)
    .background(paperBg)
    .widgetURL(URL(string: "geeby://quick-add"))
  }
}

struct GeebyDailyWidget: Widget {
  let kind: String = "GeebyDailyWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: GeebyWidgetProvider()) { entry in
      GeebyDailyWidgetView(entry: entry)
    }
    .configurationDisplayName("جَيْبي • المتاح لليوم")
    .description("تابع المتاح تصرفه النهارده والمتبقي من ميزانية الشهر بضغطة واحدة.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
