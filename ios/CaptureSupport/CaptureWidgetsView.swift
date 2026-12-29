#if FRAMEDATE_CAPTURE && FRAMEDATE_HOST && targetEnvironment(simulator)
import SwiftUI
import WidgetKit

/// Companion to the SpringBoard screenshots. Uses the widget's SwiftUI body
/// in a labelled host so variants can be inspected without editing preferences.
struct CaptureWidgetsView: View {
    private func panel(_ family: WidgetFamily, width: CGFloat, height: CGFloat,
                       privacy: Bool = false, photo: Bool = false) -> some View {
        var archive = CaptureFixture.archive
        archive.preferences.privacy = privacy
        archive.preferences.widgetPhoto = photo
        let entry = DayEntry(date: CaptureFixture.date, archive: archive, catalog: CaptureFixture.catalog, unavailable: false)
        return FrameWidgetView(entry: entry, previewFamily: family)
            .padding(14).frame(width: width, height: height)
            .foregroundStyle(Color.ink).background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.7)))
            .shadow(color: .black.opacity(0.12), radius: 8, x: 3, y: 6)
            .shadow(color: .white.opacity(0.9), radius: 7, x: -4, y: -5)
    }

    var body: some View {
        GeometryReader { proxy in
            let side: CGFloat = proxy.size.width >= 420 ? 174 : 164
            let wide: CGFloat = proxy.size.width >= 420 ? 372 : 350
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("组件预览").font(.title.bold())
                    Spacer()
                    Text("日帧").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: wide - side * 2) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("小号 · 倒计时").font(.subheadline)
                        panel(.systemSmall, width: side, height: side)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("小号 · 隐私模式").font(.subheadline)
                        panel(.systemSmall, width: side, height: side, privacy: true)
                    }
                }
                Spacer()
                Text("中号 · 倒计时与日签").font(.subheadline).padding(.bottom, 12)
                panel(.systemMedium, width: wide, height: side)
                Spacer()
                Text("中号 · 纪念照片").font(.subheadline).padding(.bottom, 12)
                panel(.systemMedium, width: wide, height: side, photo: true)
                Spacer()
            }.frame(width: wide).padding(.top, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }.foregroundStyle(Color.ink).background(Color.surface.ignoresSafeArea())
    }
}
#endif
