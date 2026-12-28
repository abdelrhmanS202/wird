import WidgetKit
import SwiftUI
import AppIntents

struct WirdWidgetEntry: TimelineEntry {
    let date: Date
    let prayerTitle: String
    let prayerSubtext: String
    let prayerTime: String
    let isPrayerActive: Bool
    let wirdSummary: String
    let wirds: [(id: Int, title: String, isDone: Bool)]
    let bookmarkText: String
    let bookmarkPage: Int
}

struct WirdTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> WirdWidgetEntry {
        WirdWidgetEntry(
            date: Date(),
            prayerTitle: "باقي على صلاة المغرب",
            prayerSubtext: "35 دقيقة",
            prayerTime: "05:05 م",
            isPrayerActive: false,
            wirdSummary: "2 من 3 أوراد مكتملة",
            wirds: [
                (1, "ورد القرآن الكريم", true),
                (2, "أذكار المساء", false),
                (3, "سورة الملك", false)
            ],
            bookmarkText: "متابعة القراءة: سورة الكهف - ص 293",
            bookmarkPage: 293
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (WirdWidgetEntry) -> ()) {
        completion(loadCurrentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WirdWidgetEntry>) -> ()) {
        let entry = loadCurrentEntry()
        // Refresh every 15 minutes
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func loadCurrentEntry() -> WirdWidgetEntry {
        let prefs = UserDefaults(suiteName: "group.com.wird.app.wirdApp")
        let prayerTitle = prefs?.string(forKey: "prayer_title") ?? "مواقيت الصلاة"
        let prayerSubtext = prefs?.string(forKey: "prayer_subtext") ?? "باقي على الصلاة"
        let prayerTime = prefs?.string(forKey: "prayer_time") ?? "--:--"
        let isPrayerActive = prefs?.bool(forKey: "prayer_is_active") ?? false
        let wirdSummary = prefs?.string(forKey: "wird_summary") ?? "أوراد اليوم"

        var wirdsList: [(id: Int, title: String, isDone: Bool)] = []
        if let jsonStr = prefs?.string(forKey: "wirds_json"),
           let data = jsonStr.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            for item in arr.prefix(3) {
                let id = (item["id"] as? Int) ?? Int("\(item["id"] ?? 0)") ?? 0
                let title = (item["title"] as? String) ?? "ورد"
                let isDone = (item["is_completed_today"] as? Bool) ?? (item["done"] as? Bool) ?? false
                wirdsList.append((id: id, title: title, isDone: isDone))
            }
        }
        if wirdsList.isEmpty {
            for i in 0..<3 {
                if prefs?.bool(forKey: "wird_\(i)_exists") == true {
                    let id = prefs?.integer(forKey: "wird_\(i)_id") ?? 0
                    let title = prefs?.string(forKey: "wird_\(i)_title") ?? "ورد"
                    let isDone = prefs?.bool(forKey: "wird_\(i)_done") ?? false
                    wirdsList.append((id: id, title: title, isDone: isDone))
                }
            }
        }

        let bookmarkText = prefs?.string(forKey: "quran_bookmark") ?? "متابعة القراءة: سورة الفاتحة - ص 1"
        let rawPage = prefs?.integer(forKey: "quran_page") ?? 1
        let bookmarkPage = max(1, min(604, rawPage))

        return WirdWidgetEntry(
            date: Date(),
            prayerTitle: prayerTitle,
            prayerSubtext: prayerSubtext,
            prayerTime: prayerTime,
            isPrayerActive: isPrayerActive,
            wirdSummary: wirdSummary,
            wirds: wirdsList,
            bookmarkText: bookmarkText,
            bookmarkPage: bookmarkPage
        )
    }
}

// Interactive Intent for iOS 17+
@available(iOS 17.0, *)
struct ToggleWirdIntent: AppIntent {
    static var title: LocalizedStringResource = "تبديل حالة الورد"

    @Parameter(title: "Wird ID")
    var wirdId: Int

    init() {
        self.wirdId = 0
    }

    init(wirdId: Int) {
        self.wirdId = wirdId
    }

    func perform() async throws -> some IntentResult {
        let prefs = UserDefaults(suiteName: "group.com.wird.app.wirdApp")
        if let jsonStr = prefs?.string(forKey: "wirds_json"),
           let data = jsonStr.data(using: .utf8),
           var arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            for idx in arr.indices {
                let itemId = (arr[idx]["id"] as? Int) ?? Int("\(arr[idx]["id"] ?? 0)") ?? 0
                if itemId == wirdId {
                    let current = (arr[idx]["is_completed_today"] as? Bool) ?? (arr[idx]["done"] as? Bool) ?? false
                    arr[idx]["is_completed_today"] = !current
                    arr[idx]["done"] = !current
                    break
                }
            }
            if let updatedData = try? JSONSerialization.data(withJSONObject: arr),
               let updatedStr = String(data: updatedData, encoding: .utf8) {
                prefs?.set(updatedStr, forKey: "wirds_json")
            }
        }
        // Keep legacy keys synchronized as well
        for i in 0..<3 {
            if prefs?.integer(forKey: "wird_\(i)_id") == wirdId {
                let current = prefs?.bool(forKey: "wird_\(i)_done") ?? false
                prefs?.set(!current, forKey: "wird_\(i)_done")
                break
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct WirdWidgetEntryView: View {
    var entry: WirdTimelineProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            // 1. Prayer Times Banner (Top Section)
            HStack(spacing: 8) {
                Text(entry.prayerTime)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "FDE68A"))

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(entry.prayerTitle)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text(entry.prayerSubtext)
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "A7F3D0"))
                }

                Image(systemName: "moon.stars.fill")
                    .foregroundColor(Color(hex: "FBBF24"))
                    .font(.system(size: 16))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(hex: "0F5B46"))
            .cornerRadius(12)

            // 2. Wirds List Header
            HStack {
                Text(entry.wirdSummary)
                    .font(.system(size: 10))
                    .foregroundColor(Color(hex: "9CA3AF"))
                Spacer()
                Text("أوراد اليوم")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "E5E7EB"))
            }

            // Wird Items
            VStack(spacing: 6) {
                ForEach(entry.wirds, id: \.id) { item in
                    HStack {
                        Spacer()
                        Text(item.title)
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "F3F4F6"))
                            .lineLimit(1)

                        if #available(iOS 17.0, *) {
                            Button(intent: ToggleWirdIntent(wirdId: item.id)) {
                                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(item.isDone ? Color(hex: "10B981") : Color(hex: "6EE7B7"))
                                    .font(.system(size: 15))
                            }
                            .buttonStyle(.plain)
                        } else {
                            Link(destination: URL(string: "wird://toggle?id=\(item.id)")!) {
                                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(item.isDone ? Color(hex: "10B981") : Color(hex: "6EE7B7"))
                                    .font(.system(size: 15))
                            }
                        }
                    }
                }
            }

            Spacer()

            // 3. Last Read Bookmark Link
            Link(destination: URL(string: "wird://open_quran?page=\(entry.bookmarkPage)")!) {
                HStack(spacing: 4) {
                    Spacer()
                    Text(entry.bookmarkText)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(hex: "FDE68A"))
                        .lineLimit(1)
                    Image(systemName: "bookmark.fill")
                        .foregroundColor(Color(hex: "F59E0B"))
                        .font(.system(size: 11))
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(Color(hex: "23322D"))
                .cornerRadius(6)
            }
        }
        .padding(12)
        .environment(\.layoutDirection, .rightToLeft)
        .modifier(WirdWidgetBackgroundModifier())
    }
}

private struct WirdWidgetBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(Color(hex: "1A2421"), for: .widget)
        } else {
            content.background(Color(hex: "1A2421"))
        }
    }
}

@main
struct WirdWidget: Widget {
    let kind: String = "WirdWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WirdTimelineProvider()) { entry in
            WirdWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("وِرد - مواقيت الصلاة والأوراد")
        .description("متابعة مواقيت الصلاة والعد التنازلي مع قائمة الأوراد اليومية وإتمامها.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// Hex color extension
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)

        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }
}
