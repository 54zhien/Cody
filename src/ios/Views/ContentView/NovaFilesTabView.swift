import SwiftUI

struct NovaFilesTabView: View {
    let bottomClearance: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var selectedRoot: Root = .shared

    var body: some View {
        VStack(spacing: 0) {
            rootSelector

            FileBrowserView(
                rootPath: selectedRoot.url, rootLabel: selectedRoot.linuxPath,
                showsCloseButton: false, usesCompactBreadcrumb: true
            )
            .id(selectedRoot)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(NovaBottomScrollEdgeHost(clearance: bottomClearance))
        }
        .background(PsycheColors.bgCanvas)
        .navigationTitle("Files")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Each root is its own floating capsule, leading-aligned with the
    /// navigation bar's back control so the row reads as part of the chrome.
    private var rootSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Root.allCases, id: \.self) { root in
                    let selected = root == selectedRoot
                    Button {
                        withAnimation(PsycheMotion.resolved(PsycheMotion.quick, reduceMotion: reduceMotion)) {
                            selectedRoot = root
                        }
                    } label: {
                        Text(LocalizedStringKey(root.rawValue))
                            .font(PsycheTypography.labelMedium)
                            .foregroundStyle(selected ? PsycheColors.textPrimary : PsycheColors.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(selected ? PsycheColors.interactiveSecondaryBg : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PsychePressableButtonStyle())
                    .modifier(PsycheNovaGlassCapsule(reduceTransparency: reduceTransparency))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 16)
            .padding(.vertical, 8)
        }
    }

    private enum Root: String, CaseIterable {
        case shared = "Shared"
        case skills = "Skills"
        case memory = "Memory"
        case linux = "Linux Root"

        var url: URL {
            switch self {
            case .shared: AIChatViewModel.psycheSharedPersistentDir
            case .skills: AIChatViewModel.psycheSkillsPersistentDir
            case .memory: AIChatViewModel.psycheMemoryPersistentDir
            case .linux: RootfsManager.shared.dataPath
            }
        }

        var linuxPath: String {
            switch self {
            case .shared: AIChatViewModel.psycheSharedLinuxDir
            case .skills: AIChatViewModel.psycheSkillsLinuxDir
            case .memory: AIChatViewModel.psycheMemoryLinuxDir
            case .linux: "/"
            }
        }
    }
}
