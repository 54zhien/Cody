//
//  DraggableFAB.swift
//  Psyche - home screen (session list, navigation, settings entry)
//
//  A floating action button that can be dragged horizontally and snaps to an
//  edge. Taps go through FABActionChannel, never a stored closure.
//
//  Map of the ContentView files: ContentView/ContentView.swift.
//

import SwiftUI

// MARK: - Draggable FAB

/// A floating action button that can be dragged horizontally and snaps to the left or right edge.
/// A simultaneous drag gesture keeps taps and long-press menus available.
struct DraggableFAB<Label: View>: View {
    @Binding var fabOnLeft: Bool
    @Binding var dragOffset: CGFloat
    @Binding var didDrag: Bool
    /// When true, this FAB sits on the opposite side of `fabOnLeft` and inverts the snap logic.
    var inverted: Bool = false
    var onTap: () -> Void
    @ViewBuilder var label: () -> Label

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let fabSize = PsycheSpacing.s56
    private let edgePadding = PsycheSpacing.lg

    var body: some View {
        GeometryReader { geo in
            let screenWidth = geo.size.width
            let leftX = edgePadding + fabSize / 2
            let rightX = screenWidth - edgePadding - fabSize / 2
            let onLeft = inverted ? !fabOnLeft : fabOnLeft
            let restingX = onLeft ? leftX : rightX

            label()
                .frame(width: fabSize, height: fabSize)
                .position(x: restingX + dragOffset, y: fabSize / 2)
                .onTapGesture {
                    onTap()
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onTap() }
                .simultaneousGesture(
                    DragGesture(minimumDistance: PsycheSpacing.smPlus)
                        .onChanged { value in
                            didDrag = true
                            dragOffset = value.translation.width
                        }
                        .onEnded { value in
                            let currentCenter = restingX + value.translation.width
                            let droppedOnLeft = currentCenter < screenWidth / 2
                            // For inverted FAB: dropping on left means the *other* FAB goes right
                            let newFabOnLeft = inverted ? !droppedOnLeft : droppedOnLeft
                            let changed = fabOnLeft != newFabOnLeft
                            withAnimation(PsycheMotion.resolved(PsycheMotion.house, reduceMotion: reduceMotion)) {
                                fabOnLeft = newFabOnLeft
                                dragOffset = 0
                            }
                            if changed {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                didDrag = false
                            }
                        }
                )
        }
        .frame(height: fabSize)
    }
}
