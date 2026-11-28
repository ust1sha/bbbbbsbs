import SwiftUI
import WidgetKit

private let widgetGroupId = "group.com.barashik.barashik"

struct BarashikEntry: TimelineEntry {
  let date: Date
  let mood: String
  let note: String
  let noteSender: String
  let satiety: String
  let streak: String
  let imagePath: String?
}

struct BarashikProvider: TimelineProvider {
  func placeholder(in context: Context) -> BarashikEntry {
    BarashikEntry(
      date: Date(),
      mood: "Сыт и спокоен ✨",
      note: "Скучаю 🩷",
      noteSender: "От партнёра",
      satiety: "🥛 85%",
      streak: "🔥 3 дн.",
      imagePath: nil
    )
  }

  func getSnapshot(in context: Context, completion: @escaping (BarashikEntry) -> Void) {
    let data = UserDefaults(suiteName: widgetGroupId)
    let mood = data?.string(forKey: "calf_mood") ?? "Сыт и спокоен ✨"
    let note = data?.string(forKey: "calf_note") ?? "Напиши тёплую записку партнёру 💌"
    let sender = data?.string(forKey: "calf_note_sender") ?? "Телёнок-курьер"
    let satiety = data?.string(forKey: "calf_satiety") ?? "🥛 80%"
    let streak = data?.string(forKey: "calf_streak") ?? "🔥 0 дн."
    let imagePath = data?.string(forKey: "calf_image")

    completion(
      BarashikEntry(
        date: Date(),
        mood: mood,
        note: note,
        noteSender: sender,
        satiety: satiety,
        streak: streak,
        imagePath: imagePath
      )
    )
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<BarashikEntry>) -> Void) {
    getSnapshot(in: context) { entry in
      let timeline = Timeline(entries: [entry], policy: .atEnd)
      completion(timeline)
    }
  }
}

struct BarashikWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  var entry: BarashikProvider.Entry

  private let creamBg = Color(red: 0.992, green: 0.973, blue: 0.949)
  private let pillBg = Color(red: 0.965, green: 0.925, blue: 0.875)
  private let cocoa = Color(red: 0.290, green: 0.208, blue: 0.165)
  private let cocoaSoft = Color(red: 0.478, green: 0.361, blue: 0.302)

  var body: some View {
    let content = Group {
      if family == .systemSmall {
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 6) {
            calfAvatar(size: 46)
            VStack(alignment: .leading, spacing: 2) {
              Text(entry.streak)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(cocoa)
              Text(entry.satiety)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(cocoaSoft)
            }
          }
          Text(entry.mood)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(cocoa)
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(pillBg)
            .clipShape(Capsule())
          Text(entry.note)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundColor(cocoa)
            .lineLimit(2)
        }
        .padding(12)
      } else {
        HStack(spacing: 12) {
          calfAvatar(size: 84)
          VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
              Text(entry.mood)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(cocoa)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(pillBg)
                .clipShape(Capsule())
              Spacer(minLength: 2)
              Text(entry.satiety)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(cocoaSoft)
              Text(entry.streak)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(cocoa)
            }
            Text(entry.noteSender)
              .font(.system(size: 11, weight: .semibold, design: .rounded))
              .foregroundColor(cocoaSoft)
              .lineLimit(1)
            Text(entry.note)
              .font(.system(size: 14, weight: .bold, design: .rounded))
              .foregroundColor(cocoa)
              .lineLimit(2)
          }
          Spacer(minLength: 0)
        }
        .padding(14)
      }
    }
    .widgetURL(URL(string: "barashik://open"))

    if #available(iOSApplicationExtension 17.0, *) {
      content.containerBackground(creamBg, for: .widget)
    } else {
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(creamBg)
    }
  }

  @ViewBuilder
  private func calfAvatar(size: CGFloat) -> some View {
    if let path = entry.imagePath, let uiImage = UIImage(contentsOfFile: path) {
      Image(uiImage: uiImage)
        .resizable()
        .scaledToFit()
        .frame(width: size, height: size)
    } else {
      ZStack {
        Circle()
          .fill(pillBg)
          .frame(width: size, height: size)
        Text("🐮")
          .font(.system(size: size * 0.54))
      }
    }
  }
}

@main
struct BarashikWidget: Widget {
  let kind: String = "BarashikWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: BarashikProvider()) { entry in
      BarashikWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("Пушистый телёнок")
    .description("Настроение телёнка и последняя записка от партнёра.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
