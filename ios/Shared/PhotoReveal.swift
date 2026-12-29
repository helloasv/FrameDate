import SwiftUI
import UIKit

/// Supply the signed civil-day distance to the target, before inclusive-count adjustments.
enum PhotoRevealProgress {
    static func progress(days: Int) -> Double {
        1 - Double(min(365, max(0, days))) / 365
    }
}

/// A clipped, aspect-fill photo. Give this view a finite frame, as with any photo card.
/// Increment `previewID` to play D365 → D0 once, then restore the actual day state.
/// Compact WidgetKit rendering is always static; Reduce Motion skips animated previews.
struct RevealingPhoto: View {
    let image: UIImage
    let days: Int
    var compact: Bool = false
    var previewID: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayedProgress: Double
    @State private var appeared = false
    @State private var previewing = false
    @State private var lastPreviewID = 0

    init(image: UIImage, days: Int, compact: Bool = false, previewID: Int = 0) {
        self.image = image
        self.days = days
        self.compact = compact
        self.previewID = previewID
        _displayedProgress = State(initialValue: PhotoRevealProgress.progress(days: days))
    }

    private var progress: Double { PhotoRevealProgress.progress(days: days) }
    private var request: Request {
        Request(days: days, previewID: previewID, reduceMotion: reduceMotion)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = max(0, geometry.size.width)
            let height = max(0, geometry.size.height)
            Group {
                if compact {
                    PhotoRevealSurface(image: image, progress: progress, width: width, height: height)
                } else {
                    PhotoRevealSurface(image: image, progress: displayedProgress, width: width, height: height, previewing: previewing)
                        .task(id: request) { await updatePresentation() }
                }
            }
            .frame(width: width, height: height)
            .clipped()
        }
        .clipped()
        .accessibilityHidden(true)
    }

    @MainActor private func updatePresentation() async {
        previewing = false
        guard !reduceMotion else {
            setImmediately(progress)
            lastPreviewID = previewID
            appeared = true
            return
        }
        if previewID > 0 && previewID != lastPreviewID {
            lastPreviewID = previewID
            appeared = true
            previewing = true
            setImmediately(0)
            // Yield one frame before starting the full, user-requested reveal.
            do { try await Task.sleep(for: .milliseconds(40)) } catch { return }
            withAnimation(.linear(duration: 7)) { displayedProgress = 1 }
            do { try await Task.sleep(for: .milliseconds(7860)) } catch { return }
            previewing = false
            withAnimation(.easeInOut(duration: 0.65)) { displayedProgress = progress }
        } else {
            if !appeared {
                // Only the edge frost settles on entry. Due/past photos start fully crisp.
                setImmediately(progress < 1 ? max(0, progress - 0.12) : 1)
                appeared = true
                do { try await Task.sleep(for: .milliseconds(40)) } catch { return }
            }
            withAnimation(.easeInOut(duration: 0.9)) { displayedProgress = progress }
        }
    }

    @MainActor private func setImmediately(_ value: Double) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { displayedProgress = value }
    }

    private struct Request: Equatable {
        let days: Int
        let previewID: Int
        let reduceMotion: Bool
    }
}

/// Animating the scalar keeps the mask and frost continuous, including the last day.
private struct PhotoRevealSurface: View, Animatable {
    let image: UIImage
    var progress: Double
    let width: CGFloat
    let height: CGFloat

    var previewing = false

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private var photo: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .clipped()
    }

    var body: some View {
        let remaining = min(1, max(0, 1 - progress))
        ZStack {
            photo
            photo
                .blur(radius: 4.5, opaque: true)
                .overlay(Color.white.opacity(0.085))
                .mask {
                    ZStack {
                        edgeGradient(start: .top, end: .bottom)
                        edgeGradient(start: .leading, end: .trailing)
                    }
                }
                .opacity(0.51 * remaining)
            if previewing {
                let count = Int((remaining * 365).rounded(.up))
                Text(count == 0 ? "显影预览 · 当天" : "显影预览 · 还有 \(count) 天")
                    .font(.caption.weight(.medium)).monospacedDigit()
                    .foregroundStyle(.white).padding(.horizontal, 11).padding(.vertical, 6)
                    .background(.black.opacity(0.58), in: Capsule()).padding(10)
                    .frame(width: width, height: height, alignment: .bottomLeading)
            }
        }
        .frame(width: width, height: height)
        .clipped()
    }

    /// The middle 56% on both axes never receives a blur or white veil.
    private func edgeGradient(start: UnitPoint, end: UnitPoint) -> some View {
        LinearGradient(stops: [
            .init(color: .white, location: 0),
            .init(color: .clear, location: 0.22),
            .init(color: .clear, location: 0.78),
            .init(color: .white, location: 1)
        ], startPoint: start, endPoint: end)
    }
}
