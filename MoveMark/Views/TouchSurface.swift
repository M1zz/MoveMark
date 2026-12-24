import SwiftUI
import UIKit

/// Reads raw touches so one finger draws and two fingers zoom and pan.
/// A second finger landing mid-stroke cancels the stroke instead of leaving a stray shape.
struct TouchSurface: UIViewRepresentable {
    enum Event {
        case began(CGPoint)
        case moved(CGPoint)
        case ended(CGPoint)
        case cancelled
        /// The midpoint between two fingers moved `from` → `to` while their spread changed by `scale`.
        case pinched(from: CGPoint, to: CGPoint, scale: CGFloat)
    }

    let onEvent: (Event) -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.onEvent = onEvent
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) {
        view.onEvent = onEvent
    }

    final class TouchView: UIView {
        var onEvent: (Event) -> Void = { _ in }

        private var active: [UITouch] = []
        private var isDrawing = false
        private var pinch: (center: CGPoint, spread: CGFloat)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = true
            backgroundColor = .clear
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            let wasEmpty = active.isEmpty
            active.append(contentsOf: touches)
            if wasEmpty, active.count == 1 {
                isDrawing = true
                onEvent(.began(active[0].location(in: self)))
            } else {
                cancelDrawing()
                pinch = measure()
            }
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            if isDrawing, let touch = active.first {
                onEvent(.moved(touch.location(in: self)))
            } else if let old = pinch, let new = measure() {
                onEvent(.pinched(from: old.center, to: new.center,
                                 scale: old.spread > 0 ? new.spread / old.spread : 1))
                pinch = new
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            if isDrawing, let touch = active.first, touches.contains(touch) {
                isDrawing = false
                onEvent(.ended(touch.location(in: self)))
            }
            release(touches)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            cancelDrawing()
            release(touches)
        }

        private func cancelDrawing() {
            guard isDrawing else { return }
            isDrawing = false
            onEvent(.cancelled)
        }

        private func release(_ touches: Set<UITouch>) {
            active.removeAll { touches.contains($0) }
            pinch = measure()
        }

        private func measure() -> (center: CGPoint, spread: CGFloat)? {
            guard active.count >= 2 else { return nil }
            let a = active[0].location(in: self)
            let b = active[1].location(in: self)
            return ((a + b) * 0.5, a.distance(to: b))
        }
    }
}
