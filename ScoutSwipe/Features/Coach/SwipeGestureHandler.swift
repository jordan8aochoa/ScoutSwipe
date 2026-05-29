import SwiftUI
import ParadoxUI

// MARK: - Swipe State

enum SwipeState: Sendable {
    case idle
    case dragging(offset: CGSize, rotation: Double)
    case flyingOff(direction: SwipeDirection)
}

// MARK: - Swipe Card Modifier

/// Attaches drag gesture + spring snap-back + fly-off animation to any view.
/// Call `onSwipe` when the card is committed in either direction.
struct SwipeGestureModifier: ViewModifier {
    @Environment(\.paradoxTheme) var theme

    @Binding var offset: CGSize
    @Binding var rotation: Double

    let onSwipe: (SwipeDirection) -> Void

    private let swipeThreshold: CGFloat = 120

    func body(content: Content) -> some View {
        content
            .offset(offset)
            .rotationEffect(.degrees(rotation))
            .gesture(dragGesture)
            .overlay(swipeIndicators)
    }

    // MARK: - Drag Gesture

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                withAnimation(.interactiveSpring()) {
                    offset = value.translation
                    rotation = Double(value.translation.width / 20)
                }
            }
            .onEnded { value in
                let dx = value.translation.width
                let vx = value.predictedEndTranslation.width

                if dx > swipeThreshold || vx > swipeThreshold * 2 {
                    flyOff(direction: .interested)
                } else if dx < -swipeThreshold || vx < -swipeThreshold * 2 {
                    flyOff(direction: .pass)
                } else {
                    snapBack()
                }
            }
    }

    // MARK: - Indicators

    private var swipeIndicators: some View {
        ZStack {
            // Interested (right) — green
            VStack {
                HStack {
                    Spacer()
                    SwipeLabel(text: "INTERESTED", color: .green)
                        .opacity(min(max(offset.width / 80, 0), 1))
                        .padding(.top, 40)
                        .padding(.trailing, 24)
                }
                Spacer()
            }

            // Pass (left) — red
            VStack {
                HStack {
                    SwipeLabel(text: "PASS", color: .red)
                        .opacity(min(max(-offset.width / 80, 0), 1))
                        .padding(.top, 40)
                        .padding(.leading, 24)
                    Spacer()
                }
                Spacer()
            }
        }
    }

    // MARK: - Animations

    private func flyOff(direction: SwipeDirection) {
        let targetX: CGFloat = direction == .interested ? 600 : -600
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            offset = CGSize(width: targetX, height: -100)
            rotation = direction == .interested ? 20 : -20
        }
        // Notify after fly-off starts
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            onSwipe(direction)
        }
    }

    private func snapBack() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            offset = .zero
            rotation = 0
        }
    }
}

// MARK: - Swipe Label

struct SwipeLabel: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 22, weight: .black))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(color, lineWidth: 3)
            )
            .rotationEffect(.degrees(text == "PASS" ? 15 : -15))
    }
}

// MARK: - View Extension

extension View {
    func swipeGesture(
        offset: Binding<CGSize>,
        rotation: Binding<Double>,
        onSwipe: @escaping (SwipeDirection) -> Void
    ) -> some View {
        modifier(SwipeGestureModifier(offset: offset, rotation: rotation, onSwipe: onSwipe))
    }
}
