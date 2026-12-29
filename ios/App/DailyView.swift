import SwiftUI

struct DailyView: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var offset = 0
    @State private var showingInfo = false
    private let paper = Color(red: 0.99, green: 0.985, blue: 0.97)
    private let vermilion = Color(red: 0.68, green: 0.19, blue: 0.14)
    var day: CivilDay { (try? store.today.adding(offset)) ?? store.today }
    private var english: Bool { store.archive.preferences.language == "en" }

    var body: some View {
        let card = store.catalog.choose(day: day, archive: store.archive)
        GeometryReader { geometry in
            VStack(spacing: 0) {
                ScrollView {
                    if !english, !typeSize.isAccessibilitySize, let ink = card.validInk {
                        composition(card, ink: ink, width: geometry.size.width)
                            .frame(minHeight: max(geometry.size.width * 1.54, geometry.size.height - 62))
                    } else {
                    VStack(spacing: 0) {
                        calendarHeader(card)
                            .padding(.horizontal, 30).padding(.top, 26)
                        Spacer(minLength: 28)
                        Button { showingInfo = true } label: {
                            VStack(alignment: .leading, spacing: 14) {
                                Text(card.text(store.archive.preferences.language))
                                    .font(.custom(english ? "DayLatin-Regular" : "DayNote-Regular", size: english ? 34 : min(32, (geometry.size.width - 64) / 10.2), relativeTo: .title))
                                    .lineSpacing(9).fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if !houseCopy(card) {
                                    Text(card.by).font(.footnote).foregroundStyle(Color.ink.opacity(0.68))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }.multilineTextAlignment(.leading).padding(.horizontal, 30)
                        }.buttonStyle(.plain)
                            .accessibilityHint(english ? "Read original, translation and source" : "查看原文、译文与出处")
                        if let image = Artwork.image(card.art) {
                            WatercolorArt(image: image)
                                .padding(.top, -8)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(english ? "Watercolor of Xiaomao, a black cat with a red scarf" : "戴朱红领巾的小黑猫，小毛的水彩日签")
                        }
                        Spacer(minLength: 18)
                    }.frame(minHeight: max(560, geometry.size.height - 62))
                    }
                }
                .simultaneousGesture(DragGesture(minimumDistance: 35).onEnded { value in
                    guard value.startLocation.x > 30 else { return }
                    guard abs(value.translation.width) > abs(value.translation.height) * 1.5 else { return }
                    offset += value.translation.width < 0 ? 1 : -1
                })
                controls.frame(height: 62)
            }
        }
        .background(paper.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .environment(\.colorScheme, .light)
        .environment(\.calendar, store.archive.preferences.calendar)
        .environment(\.timeZone, store.archive.preferences.zone)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(paper, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingInfo = true } label: { Image(systemName: "info.circle").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel(english ? "About this daily page" : "日签原文与出处")
            }
        }
        .sheet(isPresented: $showingInfo) { information(card) }
    }

    private func composition(_ card: DailyCard, ink: DailyInk, width: CGFloat) -> some View {
        let scale = width / 1000
        let characters = Array(card.zh.filter { $0 != "\n" })
        return Button { showingInfo = true } label: {
            ZStack(alignment: .topLeading) {
                if let image = Artwork.image(card.art) {
                    WatercolorArt(image: image)
                        .frame(width: CGFloat(ink.art[2]) * scale)
                        .position(x: CGFloat(ink.art[0]) * scale,
                                  y: (CGFloat(ink.art[1]) + CGFloat(ink.art[2]) / 3) * scale)
                }
                VStack(spacing: 0) {
                    Text(formatted("MMMM", locale: "en_US_POSIX").uppercased())
                        .font(.system(size: 28 * scale, weight: .regular, design: .serif)).tracking(5 * scale)
                    Text("\(day.day)").font(.system(size: 260 * scale, weight: .ultraLight, design: .serif))
                        .monospacedDigit().padding(.vertical, -12 * scale)
                    Text(formatted("EEEE", locale: "zh_Hans_CN"))
                        .font(.system(size: 30 * scale)).foregroundStyle(Color.ink.opacity(0.7))
                }.frame(width: 290 * scale, height: 370 * scale)
                    .position(x: 785 * scale, y: 245 * scale)
                ForEach(Array(characters.enumerated()), id: \.offset) { index, character in
                    let glyph = ink.glyphs[index]
                    Text(String(character))
                        .font(.custom(glyph[3] == 1 ? "DayInk-Regular" : "DayNote-Regular", fixedSize: CGFloat(glyph[2]) * scale))
                        .fixedSize()
                        .position(x: CGFloat(glyph[0]) * scale, y: CGFloat(glyph[1]) * scale)
                }
                VStack(spacing: 0) {
                    ForEach(Array(sealText(card).enumerated()), id: \.offset) { _, character in
                        Text(String(character)).font(.system(size: 36 * scale, weight: .regular, design: .serif))
                    }
                }.foregroundStyle(paper).frame(width: 55 * scale, height: 108 * scale)
                    .background(vermilion)
                    .position(x: CGFloat(ink.stamp[0]) * scale, y: CGFloat(ink.stamp[1]) * scale)
                if let credit = ink.credit, !houseCopy(card) {
                    Text(card.by).font(.system(size: 30 * scale, design: .serif))
                        .foregroundStyle(Color.ink.opacity(0.7)).multilineTextAlignment(.leading)
                        .lineLimit(2).minimumScaleFactor(0.7)
                        .frame(width: CGFloat(1000 - credit[0]) * scale, alignment: .leading)
                        .position(x: CGFloat(credit[0] + 1000) / 2 * scale, y: CGFloat(credit[1]) * scale)
                }
            }.frame(width: width, height: width * 1.54).clipped()
                .foregroundStyle(Color.ink)
        }.buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(formatted("yyyy MMMM d EEEE", locale: "zh_Hans_CN"))。\(sealText(card))。\(card.zh)。\(card.by)")
            .accessibilityHint("查看原文、译文、旁白与出处")
    }

    private func calendarHeader(_ card: DailyCard) -> some View {
        HStack(alignment: .top) {
            VStack(spacing: 3) {
                ForEach(Array(sealText(card).enumerated()), id: \.offset) { _, character in
                    Text(String(character)).font(.system(size: 15, weight: .regular, design: .serif))
                }
            }.foregroundStyle(vermilion).padding(.vertical, 8).frame(width: 26)
                .overlay(Rectangle().stroke(vermilion, lineWidth: 1))
                .accessibilityElement(children: .ignore).accessibilityLabel(sealText(card))
            Spacer()
            VStack(alignment: .center, spacing: 0) {
                Text(formatted("MMMM", locale: "en_US_POSIX").uppercased())
                    .font(.system(size: 11, weight: .regular, design: .serif)).tracking(2)
                Text("\(day.day)").font(.system(size: 104, weight: .ultraLight, design: .serif))
                    .monospacedDigit().padding(.vertical, -5)
                Text(formatted("EEEE", locale: english ? "en_US" : "zh_Hans_CN"))
                    .font(.caption).foregroundStyle(Color.ink.opacity(0.7))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(formatted("yyyy MMMM d EEEE", locale: english ? "en_US" : "zh_Hans_CN"))
        }.frame(minHeight: 164, alignment: .top)
    }

    private var controls: some View {
        HStack {
            Button { offset -= 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                .accessibilityLabel(english ? "Previous day" : "前一天")
            Spacer()
            Button { offset = 0 } label: { Text(english ? "Today" : "今天").font(.footnote).frame(minWidth: 58, minHeight: 44) }
            Spacer()
            Button { offset += 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }
                .accessibilityLabel(english ? "Next day" : "后一天")
        }.buttonStyle(.plain).foregroundStyle(Color.ink.opacity(0.7)).padding(.horizontal, 30)
    }

    private func information(_ card: DailyCard) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    Text(card.zh).font(.custom("DayNote-Regular", size: 28, relativeTo: .title2)).lineSpacing(7)
                    Text(card.en).font(.custom("DayLatin-Regular", size: 28, relativeTo: .title2)).lineSpacing(5)
                    if let original = card.distinctOriginal, original != card.en {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(english ? "Original" : "原文").font(.caption).foregroundStyle(.secondary)
                            Text(original).font(.title3).lineSpacing(6)
                                .frame(maxWidth: .infinity, alignment: card.originalIsRTL ? .trailing : .leading)
                                .environment(\.layoutDirection, card.originalIsRTL ? .rightToLeft : .leftToRight)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(card.by).font(.footnote)
                        if let url = store.catalog.sourceURL(for: card), let host = url.host {
                            Link(destination: url) {
                                Label((english ? "Source · " : "出处 · ") + host, systemImage: "arrow.up.right.square")
                                    .font(.footnote).frame(minHeight: 44)
                            }
                        }
                    }
                    if let aside = card.aside, !aside.isEmpty {
                        Text(aside).font(.custom("DayNote-Regular", size: 23, relativeTo: .body)).lineSpacing(6)
                    }
                    if let fact = store.catalog.fact(day: day, preferences: store.archive.preferences) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(day.text).font(.caption.monospaced()).foregroundStyle(.secondary)
                            Text(fact.name).font(.body)
                            Text(fact.kind.localizedKind).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(28)
            }.background(paper).navigationTitle(english ? "About this page" : "这一页日签")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button(english ? "Done" : "完成") { showingInfo = false } } }
        }.environment(\.colorScheme, .light)
    }

    private func sealText(_ card: DailyCard) -> String {
        String(card.seal.replacingOccurrences(of: "^宜[\\s·：:]*", with: "", options: .regularExpression).prefix(2))
    }
    private func houseCopy(_ card: DailyCard) -> Bool {
        card.by.hasPrefix("日帧") || card.by.hasPrefix("FrameDate")
    }
    private func formatted(_ pattern: String, locale: String) -> String {
        let formatter = DateFormatter()
        formatter.calendar = store.archive.preferences.calendar
        formatter.timeZone = store.archive.preferences.zone
        formatter.locale = Locale(identifier: locale)
        formatter.dateFormat = pattern
        return formatter.string(from: day.date(in: store.archive.preferences.zone))
    }
}
