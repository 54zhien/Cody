import SwiftUI

struct NovaFilesTabView: View {
    let bottomClearance: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var selectedRoot: Root = .shared

    var body: some View {
        let browser = FileBrowserView(
            rootPath: selectedRoot.url, rootLabel: selectedRoot.linuxPath,
            showsCloseButton: false, usesCompactBreadcrumb: true
        )
        .id(selectedRoot)
        .modifier(NovaBottomScrollEdgeHost(clearance: bottomClearance))

        Group {
            if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive {
                browser.safeAreaBar(edge: .top, spacing: 0) { rootSelector }
            } else {
                browser.safeAreaInset(edge: .top, spacing: 0) { rootSelector }
            }
        }
        .background(CodyColors.bgCanvas)
        .navigationTitle("Files")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rootSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                ForEach(Root.allCases, id: \.self) { root in
                    let selected = root == selectedRoot
                    Button {
                        withAnimation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion)) {
                            selectedRoot = root
                        }
                    } label: {
                        Text(LocalizedStringKey(root.rawValue))
                            .font(CodyTypography.labelMedium)
                            .foregroundStyle(selected ? CodyColors.textPrimary : CodyColors.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .background(selected ? CodyColors.interactiveSecondaryBg : .clear, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(CodyPressableButtonStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(4)
            .frame(minWidth: 0, maxWidth: .infinity)
        }
        .frame(maxWidth: 370)
        .modifier(CodyNovaGlassCapsule(reduceTransparency: reduceTransparency))
        .padding(.horizontal, CodySpacing.lg)
        .padding(.vertical, CodySpacing.sm)
        .frame(maxWidth: .infinity)
    }

    private enum Root: String, CaseIterable {
        case shared = "Shared"
        case skills = "Skills"
        case memory = "Memory"
        case linux = "Linux Root"

        var url: URL {
            switch self {
            case .shared: AIChatViewModel.codySharedPersistentDir
            case .skills: AIChatViewModel.codySkillsPersistentDir
            case .memory: AIChatViewModel.codyMemoryPersistentDir
            case .linux: RootfsManager.shared.dataPath
            }
        }

        var linuxPath: String {
            switch self {
            case .shared: AIChatViewModel.codySharedLinuxDir
            case .skills: AIChatViewModel.codySkillsLinuxDir
            case .memory: AIChatViewModel.codyMemoryLinuxDir
            case .linux: "/"
            }
        }
    }
}
