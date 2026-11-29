import SwiftUI
import UIKit

@MainActor
private final class NovaToolDragItem {
    static let typeIdentifier = "app.cody.explore-tool"
    let state: CodyNovaPinDragState
    var sessionID: UUID?
    var updatePreview: ((UIDragItem, Bool) -> Void)?

    init(state: CodyNovaPinDragState) {
        self.state = state
    }
}

/// Each card supplies UIKit with a local-only drag item. UIKit arbitrates
/// the lift against scrolling and owns the cancellation/return animation.
struct NovaToolDragSource: UIViewRepresentable {
    let tool: CodyNovaPinnedTool
    let state: CodyNovaPinDragState
    let store: CodyNovaTabStore
    let allowsReordering: Bool
    let onTap: () -> Void
    let onLift: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(source: self) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        let interaction = UIDragInteraction(delegate: context.coordinator)
        interaction.isEnabled = true
        view.addInteraction(interaction)
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap)))
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.source = self
        state.setCardSurface(view, for: tool)
    }

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) {
        coordinator.source.state.removeCardSurface(view, for: coordinator.source.tool)
    }

    final class Coordinator: NSObject, UIDragInteractionDelegate {
        var source: NovaToolDragSource

        init(source: NovaToolDragSource) {
            self.source = source
        }

        @objc func tap() {
            if source.state.draggingTool == nil { source.onTap() }
        }

        func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: any UIDragSession) -> [UIDragItem] {
            guard source.state.draggingTool == nil else { return [] }
            let provider = NSItemProvider()
            let data = Data(source.tool.rawValue.utf8)
            provider.registerDataRepresentation(forTypeIdentifier: NovaToolDragItem.typeIdentifier,
                                                visibility: .ownProcess) { completion in
                completion(data, nil)
                return nil
            }
            let item = UIDragItem(itemProvider: provider)
            let local = NovaToolDragItem(state: source.state)
            item.localObject = local
            session.localContext = local
            let size = interaction.view?.bounds.size ?? .zero
            local.updatePreview = { [weak self] item, compact in
                item.previewProvider = { [weak self] in
                    guard let self else { return nil }
                    return UIDragPreview(view: self.preview(sourceSize: size, compact: compact))
                }
            }
            local.updatePreview?(item, false)
            return [item]
        }

        func dragInteraction(_ interaction: UIDragInteraction, previewForLifting item: UIDragItem,
                             session: any UIDragSession) -> UITargetedDragPreview? {
            guard let view = interaction.view, let window = view.window else { return nil }
            let frame = view.convert(view.bounds, to: window)
            let target = UIPreviewTarget(container: window, center: CGPoint(x: frame.midX, y: frame.midY))
            let parameters = UIPreviewParameters()
            parameters.backgroundColor = .clear
            return UITargetedDragPreview(view: preview(sourceSize: view.bounds.size, compact: false), parameters: parameters, target: target)
        }

        func dragInteraction(_ interaction: UIDragInteraction, sessionWillBegin session: any UIDragSession) {
            guard let local = session.localContext as? NovaToolDragItem else { return }
            local.sessionID = source.state.begin(tool: source.tool, order: source.store.exploreOrder,
                                                 allowsReordering: source.allowsReordering)
            if local.sessionID != nil { source.onLift() }
        }

        func dragInteraction(_ interaction: UIDragInteraction, session: any UIDragSession, didEndWith operation: UIDropOperation) {
            if let local = session.localContext as? NovaToolDragItem, let id = local.sessionID {
                local.state.finishDrag(id: id)
            }
        }

        func dragInteraction(_ interaction: UIDragInteraction,
                             sessionIsRestrictedToDraggingApplication session: any UIDragSession) -> Bool { true }

        func dragInteraction(_ interaction: UIDragInteraction, sessionAllowsMoveOperation session: any UIDragSession) -> Bool { true }

        private func preview(sourceSize: CGSize, compact: Bool) -> UIView {
            let size = compact ? CGSize(width: 48, height: 44)
                : CGSize(width: max(64, sourceSize.width), height: max(64, sourceSize.height))
            let effect: UIBlurEffect? = UIAccessibility.isReduceTransparencyEnabled ? nil : UIBlurEffect(style: .systemMaterial)
            let view = UIVisualEffectView(effect: effect)
            view.frame = CGRect(origin: .zero, size: size)
            view.layer.cornerRadius = 22
            view.clipsToBounds = true
            if effect == nil { view.backgroundColor = .secondarySystemBackground }

            let image = UIImage(systemName: source.tool.iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 24))
            let glyph = UIImageView(image: image)
            glyph.tintColor = .secondaryLabel
            glyph.contentMode = .center
            glyph.frame = view.bounds
            glyph.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.contentView.addSubview(glyph)
            return view
        }
    }
}

/// Reports the rendered bar's bounds without intercepting its buttons.
struct NovaToolBarMarker: UIViewRepresentable {
    let state: CodyNovaPinDragState
    let rightToLeft: Bool

    func makeCoordinator() -> CodyNovaPinDragState { state }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        state.setBarSurface(view, rightToLeft: rightToLeft)
    }

    static func dismantleUIView(_ view: UIView, coordinator: CodyNovaPinDragState) {
        coordinator.removeBarSurface(view)
    }
}

/// The drop receiver stays mounted independently of the bar's keyboard
/// visibility. One UIKit session owns movement from the grid into the bar.
struct NovaToolDropSurface: UIViewRepresentable {
    let state: CodyNovaPinDragState
    let store: CodyNovaTabStore
    let reduceMotion: Bool

    func makeCoordinator() -> Coordinator { Coordinator(surface: self) }

    func makeUIView(context: Context) -> Marker {
        let marker = Marker()
        marker.coordinator = context.coordinator
        marker.isUserInteractionEnabled = false
        marker.accessibilityElementsHidden = true
        return marker
    }

    func updateUIView(_ marker: Marker, context: Context) {
        context.coordinator.surface = self
        context.coordinator.attach(to: marker.window)
    }

    static func dismantleUIView(_ marker: Marker, coordinator: Coordinator) {
        coordinator.attach(to: nil)
        marker.coordinator = nil
    }

    final class Marker: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            coordinator?.attach(to: window)
        }
    }

    final class Coordinator: NSObject, UIDropInteractionDelegate {
        var surface: NovaToolDropSurface
        private weak var window: UIWindow?
        private weak var host: UIView?
        private lazy var dropInteraction = UIDropInteraction(delegate: self)

        init(surface: NovaToolDropSurface) {
            self.surface = surface
        }

        func attach(to window: UIWindow?) {
            let next = window?.rootViewController?.viewIfLoaded ?? window
            guard host !== next else { return }
            host?.removeInteraction(dropInteraction)
            host = next
            self.window = window
            host?.addInteraction(dropInteraction)
        }

        private func localItem(in session: any UIDropSession) -> NovaToolDragItem? {
            guard let localSession = session.localDragSession,
                  let item = localSession.localContext as? NovaToolDragItem,
                  item.state === surface.state else { return nil }
            return item
        }

        func dropInteraction(_ interaction: UIDropInteraction, canHandle session: any UIDropSession) -> Bool {
            localItem(in: session) != nil
        }

        func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: any UIDropSession) -> UIDropProposal {
            guard let window, let local = localItem(in: session), let id = local.sessionID else {
                return UIDropProposal(operation: .forbidden)
            }
            let wasOverBar = surface.state.isHoveringTabBar
            let permitted = surface.state.update(id: id, location: session.location(in: window), in: window,
                                                 pinned: surface.store.pinnedTools, reduceMotion: surface.reduceMotion)
            if wasOverBar != surface.state.isHoveringTabBar {
                for item in session.items {
                    local.updatePreview?(item, surface.state.isHoveringTabBar)
                }
            }
            return UIDropProposal(operation: permitted ? .move : .forbidden)
        }

        func dropInteraction(_ interaction: UIDropInteraction, performDrop session: any UIDropSession) {
            guard let window, let local = localItem(in: session), let id = local.sessionID else { return }
            surface.state.performDrop(id: id, at: session.location(in: window), in: window, store: surface.store,
                                      reduceMotion: surface.reduceMotion)
        }

        func dropInteraction(_ interaction: UIDropInteraction, previewForDropping item: UIDragItem,
                             withDefault defaultPreview: UITargetedDragPreview) -> UITargetedDragPreview? {
            // The window-level Cody flight takes over from the system preview.
            surface.state.isFlying ? nil : defaultPreview
        }
    }
}
