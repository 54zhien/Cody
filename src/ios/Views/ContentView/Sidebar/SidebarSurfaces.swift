//
//  SidebarSurfaces.swift
//  Psyche - home screen (session list, navigation, settings entry)
//
//  View modifiers and backgrounds of the sidebar: selection opt-out, folder
//  header visibility probe, folder card / member-row surfaces (one source of
//  truth for the folder look), and the search bar / FAB glass styling.
//
//  Map of the ContentView files: ContentView/ContentView.swift.
//

import SwiftUI
import UIKit

@MainActor
private enum SidebarSoftMistAssets {
    static let templateImage: Image? = buildTemplateImage()

    private static func buildTemplateImage() -> Image? {
        let dim = 160
        var pixels = [UInt8](repeating: 0, count: dim * dim * 4)
        let center = Float(dim - 1) * 0.5
        let invRadius = 1.0 / max(center, 1)

        for y in 0..<dim {
            let dy = (Float(y) - center) * invRadius
            for x in 0..<dim {
                let dx = (Float(x) - center) * invRadius
                let r2 = dx * dx + dy * dy
                if r2 >= 1.0 { continue }
                let r = sqrt(r2)
                // Pure continuous radial Gaussian halo tapering smoothly to 0 at r = 1
                // so stretching horizontally produces an edgeless ellipse with no corners.
                let t = min(max((r - 0.52) / 0.48, 0), 1)
                let cutoff = 1.0 - t * t * (3.0 - 2.0 * t)
                let gaussian = exp(-3.6 * r2)
                let alpha = UInt8(min(max((gaussian * cutoff * 255.0).rounded(), 0), 255))
                let offset = (y * dim + x) * 4
                pixels[offset] = alpha
                pixels[offset + 1] = alpha
                pixels[offset + 2] = alpha
                pixels[offset + 3] = alpha
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let cgImage = CGImage(
                width: dim,
                height: dim,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: dim * 4,
                space: colorSpace,
                bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
                provider: provider,
                decode: nil,
                shouldInterpolate: true,
                intent: .defaultIntent
              ) else {
            return nil
        }

        let image = UIImage(cgImage: cgImage, scale: 1, orientation: .up)
            .resizableImage(withCapInsets: .zero, resizingMode: .stretch)
            .withRenderingMode(.alwaysTemplate)
        return Image(uiImage: image)
    }
}

/// Edgeless elliptical Gaussian mist placed tightly behind each drawer option's
/// icon + text so labels stay crisp over the ASCII field without any visible
/// rectangular edge or per-row live blur overhead.
struct SidebarContentSoftMask: ViewModifier {
    var isHighlighted: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background {
                if let mist = SidebarSoftMistAssets.templateImage {
                    let outerOpacity = reduceTransparency ? 0.96 : (colorScheme == .dark ? 0.86 : 0.90)
                    let innerOpacity = reduceTransparency ? 0.98 : (colorScheme == .dark ? 0.94 : 0.95)
                    ZStack {
                        mist
                            .foregroundStyle(PsycheColors.bgCanvas)
                            .opacity(outerOpacity)
                            .padding(.horizontal, -48)
                            .padding(.vertical, -18)

                        mist
                            .foregroundStyle(PsycheColors.bgCanvas)
                            .opacity(innerOpacity)
                            .padding(.horizontal, -24)
                            .padding(.vertical, -8)
                    }
                    .allowsHitTesting(false)
                }
            }
    }
}

struct SidebarListCanvas: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(PsycheColors.bgCanvas)
    }
}

struct SidebarSectionHeaderStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(PsycheTypography.sectionHeader)
            .foregroundStyle(PsycheColors.textSecondary)
            .textCase(nil)
            .padding(.horizontal, PsycheMetrics.Sidebar.rowPaddingH)
            .frame(maxWidth: .infinity, minHeight: PsycheMetrics.Sidebar.sectionHeaderHeight, alignment: .leading)
            .listRowInsets(EdgeInsets())
    }
}

/// List-selection opt-out with an availability floor. The folder card row
/// must never become the List(selection:)'s selected value — its "tap" is
/// collapse/expand, not navigation — but .selectionDisabled is iOS 17+ and
/// the app floors at 16 (where the plain Button row doesn't self-select).
struct SelectionDisabledIfAvailable: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.selectionDisabled()
        } else {
            content
        }
    }
}

/// Tracks whether an expanded folder's header card has scrolled out above
/// the list's visible top, reporting only on TRANSITIONS (Bool onChange) so
/// scroll frames don't churn ContentView state. Lives in the header row's
/// background — geometry is read in .global and compared against the
/// threshold the mini-bar overlay measured, which sidesteps the known-flaky
/// preference propagation across List cell hosting boundaries entirely.
///
/// `lastMaxY` exists for the CULLING edge: when the List recycles the header
/// cell far offscreen, onDisappear is the only signal left, and it alone
/// can't tell "culled above" from "culled below". The last observed frame
/// disambiguates. onDisappear also fires on collapse and on entering select
/// mode (the header row unmounts) — those reports are harmless because the
/// mini-bar's display guard independently requires an expanded folder
/// outside select mode.
struct FolderHeaderVisibilityProbe: View {
    let folderId: String
    let thresholdY: CGFloat
    let onVisibilityChange: (String, Bool) -> Void

    @State private var lastMaxY: CGFloat = .infinity

    var body: some View {
        GeometryReader { geo in
            let maxY = geo.frame(in: .global).maxY
            let hidden = maxY < thresholdY
            Color.clear
                .onAppear {
                    lastMaxY = maxY
                    onVisibilityChange(folderId, hidden)
                }
                .onChange(of: maxY) { newValue in
                    lastMaxY = newValue
                }
                .onChange(of: hidden) { newValue in
                    onVisibilityChange(folderId, newValue)
                }
                .onDisappear {
                    onVisibilityChange(folderId, lastMaxY < thresholdY)
                }
        }
    }
}

/// One row's share of the expanded container's OUTER border. The top kind
/// draws the top arc + upper side walls, middle draws side walls only, and
/// bottom draws the lower walls + bottom arc — tiled across the group's rows
/// they form one continuous rounded-rect highlight, with no horizontal lines
/// at the row boundaries (which a per-segment full stroke would create).
fileprivate struct FolderSegmentBorder: Shape {
    enum Kind { case top, middle, bottom }
    let kind: Kind
    var radius: CGFloat = PsycheRadius.surface

    func path(in rect: CGRect) -> Path {
        var p = Path()
        switch kind {
        case .top:
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
            p.addArc(center: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
                     radius: radius, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
            p.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
            p.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
                     radius: radius, startAngle: .degrees(270), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .middle:
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .bottom:
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
            p.addArc(center: CGPoint(x: rect.minX + radius, y: rect.maxY - radius),
                     radius: radius, startAngle: .degrees(180), endAngle: .degrees(90), clockwise: true)
            p.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.maxY))
            p.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.maxY - radius),
                     radius: radius, startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        }
        return p
    }
}

/// Expanded search uses one capsule surface around the field and controls.
struct SearchBarSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            if reduceTransparency {
                content
                    .background(PsycheColors.bgElevatedPrimary, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(PsycheColors.borderDefault, lineWidth: PsycheSpacing.px)
                            .allowsHitTesting(false)
                    }
            } else {
                content.glassEffect(.regular, in: .capsule)
            }
        } else {
            content
                .background(PsycheColors.bgSecondary, in: Capsule())
                .shadow(color: .black.opacity(0.1), radius: 6, x: 0, y: 2)
        }
    }
}

/// Tags the search FAB and the expanded search bar with ONE shared
/// `glassEffectID`.
///
/// Currently INERT: `glassEffectID` only does anything inside a
/// `GlassEffectContainer`, and the FAB row no longer has one — that container
/// suppressed the new-chat FAB's context menu, see the note on `fabRow`. The
/// modifier is kept (harmless, and it costs nothing) so that if the container
/// is ever reinstated with the menu problem solved, the morph works again
/// without re-deriving the id plumbing. The row's scale+opacity transition is
/// what actually animates the swap today.
struct FABGlassMorphID: ViewModifier {
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffectID("fabSearch", in: namespace)
        } else {
            content
        }
    }
}

enum DrawerCardSegmentKind {
    case lone, top, middle, bottom

    var shape: AnyShape {
        let radius = PsycheRadius.surface
        switch self {
        case .lone:
            return AnyShape(RoundedRectangle(cornerRadius: radius, style: .circular))
        case .top:
            return AnyShape(UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius, style: .circular))
        case .middle:
            return AnyShape(Rectangle())
        case .bottom:
            return AnyShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .circular))
        }
    }

    var border: AnyShape {
        switch self {
        case .lone:
            return AnyShape(RoundedRectangle(cornerRadius: PsycheRadius.surface, style: .circular))
        case .top:
            return AnyShape(FolderSegmentBorder(kind: .top))
        case .middle:
            return AnyShape(FolderSegmentBorder(kind: .middle))
        case .bottom:
            return AnyShape(FolderSegmentBorder(kind: .bottom))
        }
    }
}

/// A stable fill and hairline across collapsed and expanded folder rows.
private struct FolderSurface: ViewModifier {
    let kind: DrawerCardSegmentKind
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(kind.shape.fill(colorScheme == .dark ? PsycheColors.bgPrimary : PsycheColors.bgElevatedPrimary))
            .overlay {
                kind.border.stroke(PsycheColors.borderLight, lineWidth: PsycheSpacing.px)
                    .allowsHitTesting(false)
            }
    }
}

struct FolderCardBackground: ViewModifier {
    let isDropTarget: Bool
    let isExpanded: Bool

    private var dropShape: AnyShape {
        isExpanded
            ? AnyShape(UnevenRoundedRectangle(
                topLeadingRadius: PsycheRadius.surface, topTrailingRadius: PsycheRadius.surface, style: .circular))
            : AnyShape(RoundedRectangle(cornerRadius: PsycheRadius.surface, style: .circular))
    }

    func body(content: Content) -> some View {
        content
            .modifier(FolderSurface(kind: isExpanded ? .top : .lone))
            .overlay {
                if isDropTarget {
                    ZStack {
                        dropShape.fill(PsycheColors.textAccent.opacity(0.15))
                        dropShape.stroke(PsycheColors.textAccent, lineWidth: 1.5)
                    }
                    .allowsHitTesting(false)
                }
            }
    }
}

/// Middle/bottom rows of an expanded group: the SAME FolderSurface as the
/// collapsed card, with the corner segmentation and border tiling that
/// multi-row composition needs.
struct FolderMemberRowBackground: View {
    let isLast: Bool

    var body: some View {
        Color.clear
            .modifier(FolderSurface(kind: isLast ? .bottom : .middle))
            .padding(.horizontal, PsycheSpacing.xsPlus)
            .padding(.bottom, isLast ? PsycheSpacing.xs : 0)
    }
}

/// Translucent smoked-glass card surface for compact drawer sections (`Pinned`,
/// folders, and date-grouped `Chats`) so text stays crisp without opaque
/// per-row Gaussian fog blobs while letting Psyche's ASCII shimmer through.
struct DrawerGlassRowBackground: View {
    let kind: DrawerCardSegmentKind
    var isHighlighted: Bool = false
    var isDropTarget: Bool = false

    var body: some View {
        Color.clear
            .modifier(DrawerGlassCardSurface(
                kind: kind,
                isHighlighted: isHighlighted,
                isDropTarget: isDropTarget
            ))
            .padding(.horizontal, PsycheMetrics.Sidebar.drawerCardMarginH)
    }
}

private struct DrawerGlassCardSurface: ViewModifier {
    let kind: DrawerCardSegmentKind
    let isHighlighted: Bool
    let isDropTarget: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var fillColor: Color {
        if reduceTransparency {
            return colorScheme == .dark ? PsycheColors.bgPrimary : PsycheColors.bgElevatedPrimary
        }
        return colorScheme == .dark
            ? Color(red: 0.08, green: 0.09, blue: 0.14).opacity(0.56)
            : Color.white.opacity(0.72)
    }

    private var hairlineColor: Color {
        if reduceTransparency {
            return PsycheColors.borderDefault
        }
        return colorScheme == .dark ? Color.white.opacity(0.11) : Color.black.opacity(0.08)
    }

    private var highlightColor: Color {
        Color(red: 0.52, green: 0.55, blue: 0.96).opacity(colorScheme == .dark ? 0.22 : 0.14)
    }

    private var dividerColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.06)
    }

    func body(content: Content) -> some View {
        content
            .background(kind.shape.fill(fillColor))
            .overlay {
                if isHighlighted {
                    kind.shape.fill(highlightColor)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                kind.border.stroke(hairlineColor, lineWidth: PsycheSpacing.px)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .bottom) {
                if kind == .top || kind == .middle {
                    Rectangle()
                        .fill(dividerColor)
                        .frame(height: 0.5)
                        .padding(.leading, 48)
                        .padding(.trailing, 14)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                if isDropTarget {
                    ZStack {
                        kind.shape.fill(PsycheColors.textAccent.opacity(0.15))
                        kind.shape.stroke(PsycheColors.textAccent, lineWidth: 1.5)
                    }
                    .allowsHitTesting(false)
                }
            }
    }
}

/// Subtle translucent pill behind compact drawer section titles (`Pinned`, `Chats`, dates).
struct DrawerSectionLabelBadge: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let bg = reduceTransparency
            ? PsycheColors.bgElevatedPrimary
            : (colorScheme == .dark ? Color(red: 0.08, green: 0.09, blue: 0.14).opacity(0.52) : Color.white.opacity(0.66))
        let stroke = colorScheme == .dark ? Color.white.opacity(0.09) : Color.black.opacity(0.07)
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(bg, in: Capsule())
            .overlay {
                Capsule().strokeBorder(stroke, lineWidth: PsycheSpacing.px)
                    .allowsHitTesting(false)
            }
    }
}
