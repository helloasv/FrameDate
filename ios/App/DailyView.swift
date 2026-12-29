import SwiftUI

struct DailyView: View {
    @EnvironmentObject private var store: EventStore
    @State private var offset = 0
    var day: CivilDay { (try? store.today.adding(offset)) ?? store.today }
    var body: some View {
        let card = store.catalog.choose(day: day, archive: store.archive)
        ScrollView {
            VStack(spacing: 25) {
                VStack(alignment: .leading, spacing: 15) {
                    HStack(alignment: .top) {
                        Text("小毛日签").font(.system(.caption, design: .serif)).foregroundStyle(Color.ink.opacity(0.65))
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(day.date(in: store.archive.preferences.zone), format: .dateTime.month(.wide))
                                .environment(\.locale, Locale(identifier: store.archive.preferences.language == "en" ? "en_US" : "zh_Hans_CN"))
                                .font(.system(.caption, design: .serif))
                            Text("\(day.day)").font(.system(size: 76, weight: .light, design: .serif))
                            Text(day.text).font(.caption2.monospaced())
                        }
                    }
                    Group {
                        if let image = Artwork.image(card.art) {
                            Image(uiImage: image).resizable().aspectRatio(1.5, contentMode: .fit)
                        } else {
                            Color.white.aspectRatio(1.5, contentMode: .fit)
                        }
                    }.overlay { WatercolorVerse(card: card, language: store.archive.preferences.language) }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(card.text(store.archive.preferences.language))。\(card.by)。宜\(card.seal)。戴红领巾的小黑猫，小毛的水彩日签。")
                    if store.archive.preferences.language == "zh", let original = card.distinctOriginal {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(card.lang.map { Locale.current.localizedString(forLanguageCode: $0) ?? $0 } ?? "原文")
                                .font(.system(size: 10, weight: .medium)).tracking(2).foregroundStyle(Color(red: 0.72, green: 0.19, blue: 0.14))
                            Text(original).font(originalFont(card)).lineSpacing(6)
                                .frame(maxWidth: .infinity, alignment: card.originalIsRTL ? .trailing : .leading)
                                .environment(\.layoutDirection, card.originalIsRTL ? .rightToLeft : .leftToRight)
                        }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(red: 0.99, green: 0.975, blue: 0.94), in: RoundedRectangle(cornerRadius: 3))
                            .overlay(alignment: .leading) { Rectangle().fill(Color(red: 0.72, green: 0.19, blue: 0.14).opacity(0.6)).frame(width: 2) }
                    }
                    Text(card.by).font(.system(.caption, design: .serif)).foregroundStyle(Color.ink.opacity(0.72)).accessibilityHidden(true)
                    if let aside = card.aside, !aside.isEmpty { Text(aside).font(.custom("DayNote-Regular", size: 19, relativeTo: .body)).lineSpacing(5).foregroundStyle(Color.ink.opacity(0.72)) }
                    Text("小毛 · 日帧").font(.system(.caption, design: .serif)).frame(maxWidth: .infinity, alignment: .trailing)
                    Divider()
                    if let fact = store.catalog.fact(day: day, preferences: store.archive.preferences) { Text("\(fact.name) · \(fact.kind.localizedKind)").font(.footnote) }
                }.padding(16).foregroundStyle(Color.ink).environment(\.colorScheme, .light)
                    .environment(\.calendar, store.archive.preferences.calendar).environment(\.timeZone, store.archive.preferences.zone)
                    .background(.white, in: RoundedRectangle(cornerRadius: 7)).shadow(color: .black.opacity(0.15), radius: 3, y: 5)
                HStack {
                    Button { offset -= 1 } label: { Image(systemName: "chevron.left") }.accessibilityLabel("前一天")
                    Spacer(); Button("今天") { offset = 0 }; Spacer()
                    Button { offset += 1 } label: { Image(systemName: "chevron.right") }.accessibilityLabel("后一天")
                }.buttonStyle(.bordered).padding(.horizontal, 12)
            }.padding(16)
        }.background(Color.surface).foregroundStyle(Color.ink).navigationTitle("小毛日签").navigationBarTitleDisplayMode(.inline)
    }
    private func originalFont(_ card: DailyCard) -> Font {
        let language = (card.lang ?? "").split(separator: "-").first.map(String.init) ?? ""
        if ["fa", "ja", "ar", "he", "ur", "ps"].contains(language) { return .system(size: 20, design: .serif) }
        if language == "zh" { return .custom("DayNote-Regular", size: 21, relativeTo: .body) }
        return .custom("DayLatin-Regular", size: 23, relativeTo: .body)
    }
}

/// All registered treatments place the verse inside the watercolor's own bounds.
private struct WatercolorVerse: View {
    let card: DailyCard
    let language: String
    private let paper = Color(red: 1, green: 0.985, blue: 0.95)
    private let cinnabar = Color(red: 0.72, green: 0.19, blue: 0.14)
    private var vertical: Bool { card.layout == "vertical" && language == "zh" && [4, 6].contains(card.art) }
    private var columns: [String] {
        let lines = card.zh.split(separator: "\n").map(String.init)
        if lines.count == 2 { return lines }
        let characters = Array(lines.joined())
        let middle = (characters.count + 1) / 2
        return [String(characters.prefix(middle)), String(characters.dropFirst(middle))]
    }
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            if vertical {
                LinearGradient(stops: [.init(color: paper.opacity(0.94), location: 0), .init(color: paper.opacity(0.72), location: 0.23), .init(color: paper.opacity(0), location: 0.49)], startPoint: .leading, endPoint: .trailing)
                VStack(alignment: .center, spacing: 9) {
                    let longest = max(columns.map(\.count).max() ?? 1, 1)
                    let lineRatio = (UIFont(name: "DayInk-Regular", size: 22)?.lineHeight ?? 27) / 22
                    let fontSize = min(24, size.height * 0.68 / (CGFloat(longest) * lineRatio))
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(Array(columns.reversed().enumerated()), id: \.offset) { _, line in
                            VStack(spacing: 0) {
                                ForEach(Array(line.enumerated()), id: \.offset) { _, character in
                                    Text(String(character)).font(.custom("DayInk-Regular", fixedSize: fontSize))
                                }
                            }
                        }
                    }
                    seal(fontSize: max(10, fontSize * 0.58))
                }.foregroundStyle(Color.ink)
                    .frame(width: size.width * 0.39, height: size.height * 0.9, alignment: .top)
                    .padding(.top, size.height * 0.08)
            } else {
                let bottom = card.layout == "bottom"
                let english = language == "en"
                LinearGradient(colors: [paper.opacity(0.96), paper.opacity(0.86), paper.opacity(0)], startPoint: bottom ? .bottom : .top, endPoint: bottom ? .top : .bottom)
                    .frame(height: size.height * (english ? 0.63 : 0.55))
                    .frame(maxHeight: .infinity, alignment: bottom ? .bottom : .top)
                VStack(alignment: .leading, spacing: 7) {
                    if english {
                        Text(card.en).font(.custom("DayLatin-Regular", fixedSize: min(23, size.width * 0.073))).lineSpacing(2)
                    } else {
                        Text(card.zh).font(.custom([0, 2].contains(card.art) ? "DayInk-Regular" : "DayNote-Regular", fixedSize: min(25, size.width * 0.078))).lineSpacing(4)
                    }
                    seal(fontSize: 10)
                }.foregroundStyle(Color.ink).minimumScaleFactor(0.75)
                    .padding(.horizontal, size.width * 0.055).padding(.vertical, size.height * 0.065)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: bottom ? .bottomLeading : .topLeading)
            }
        }.clipped().allowsHitTesting(false)
    }
    private func seal(fontSize: CGFloat) -> some View {
        Text("宜 · \(card.seal)").font(.system(size: fontSize, weight: .medium, design: .serif))
            .foregroundStyle(paper).padding(.horizontal, 6).padding(.vertical, 4)
            .background(cinnabar, in: RoundedRectangle(cornerRadius: 2))
            .overlay(RoundedRectangle(cornerRadius: 2).inset(by: 2).stroke(paper.opacity(0.65), lineWidth: 0.5))
    }
}
