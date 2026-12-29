import SwiftUI
import UIKit

/// Supply the signed civil-day distance to the target, before inclusive-count adjustments.
enum PhotoRevealProgress {
    // Keep both endpoints readable even when SwiftUI skips intermediate frames.
    static let initialHold = 0.65
    static let duration = 7.0
    static let total = initialHold + duration + 1.4

    static func preview(at elapsed: TimeInterval) -> Double {
        min(1, max(0, (elapsed - initialHold) / duration))
    }

    static func progress(days: Int) -> Double {
        1 - Double(min(365, max(0, days))) / 365
    }
}

/// Width-normalized visual values shared by live, preview and compact rendering.
struct PhotoRevealEffects {
    let amount: Double
    let subjectBlur: Double
    let edgeBlur: Double
    let saturation: Double
    let contrast: Double
    let veilOpacity: Double
    let subjectOpacity: Double
    let edgeOpacity: Double

    init(progress: Double, width: Double) {
        let boundedProgress = progress.isFinite ? min(1, max(0, progress)) : 1
        let normalizedWidth = width.isNaN ? 0 : min(480, max(0, width))
        amount = 1 - boundedProgress
        // Keep the softened copies fixed; reveal the crisp original by fading them.
        subjectBlur = normalizedWidth * 0.007
        edgeBlur = normalizedWidth * 0.016
        saturation = 0.62
        contrast = 0.83
        veilOpacity = 0.10
        subjectOpacity = 0.90 * amount
        edgeOpacity = 0.56 * amount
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
    @State private var previewStart: Date?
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
                    ZStack {
                        if let start = previewStart {
                            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                                let amount = PhotoRevealProgress.preview(at: timeline.date.timeIntervalSince(start))
                                PhotoRevealSurface(image: image, progress: amount, width: width, height: height, previewing: true)
                            }
                        } else {
                            PhotoRevealSurface(image: image, progress: displayedProgress, width: width, height: height)
                        }
                    }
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
        previewStart = nil
        guard !reduceMotion else {
            setImmediately(progress)
            lastPreviewID = previewID
            appeared = true
            return
        }
        if previewID > 0 && previewID != lastPreviewID {
            lastPreviewID = previewID
            appeared = true
            setImmediately(1)
            previewStart = Date()
            do { try await Task.sleep(for: .seconds(PhotoRevealProgress.total)) } catch { return }
            previewStart = nil
            await Task.yield()
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.65)) { displayedProgress = progress }
        } else {
            if !appeared {
                // Focus settles gently on entry. Due/past photos start fully crisp.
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
        let effects = PhotoRevealEffects(progress: progress, width: Double(width))
        ZStack {
            // The original remains crisp underneath throughout the entire year.
            photo
            if effects.amount > 0 {
                photo
                    .blur(radius: effects.subjectBlur, opaque: true)
                    .saturation(effects.saturation)
                    .contrast(effects.contrast)
                    .overlay(Color.white.opacity(effects.veilOpacity))
                    .opacity(effects.subjectOpacity)
                photo
                    .blur(radius: effects.edgeBlur, opaque: true)
                    .saturation(effects.saturation)
                    .contrast(effects.contrast)
                    .overlay(Color.white.opacity(effects.veilOpacity))
                    .mask {
                        ZStack {
                            edgeGradient(start: .top, end: .bottom)
                            edgeGradient(start: .leading, end: .trailing)
                        }
                    }
                    .opacity(effects.edgeOpacity)
            }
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

    /// Feather extra edge softness to zero before the central subject area.
    private func edgeGradient(start: UnitPoint, end: UnitPoint) -> some View {
        LinearGradient(stops: [
            .init(color: .white, location: 0),
            .init(color: .clear, location: 0.38),
            .init(color: .clear, location: 0.62),
            .init(color: .white, location: 1)
        ], startPoint: start, endPoint: end)
    }
}
