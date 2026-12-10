import SwiftUI
import UIKit

/// Self-drawn vector SVG icon catalog compiled into `Assets.xcassets/PsycheIcons/`.
/// Every icon is stored as a template SVG with preserved vector representation so it scales
/// cleanly at any point size and inherits Light/Dark foreground tinting automatically.
enum PsycheIcon: String, CaseIterable {
    case drawer = "psyche_drawer"
    case home = "psyche_home"
    case homeFilled = "psyche_home_filled"
    case more = "psyche_more"
    case moreFilled = "psyche_more_filled"
    case folder = "psyche_folder"
    case folderPlus = "psyche_folder_plus"
    case terminal = "psyche_terminal"
    case skills = "psyche_skills"
    case mcp = "psyche_mcp"
    case layers = "psyche_layers"
    case globe = "psyche_globe"
    case wrench = "psyche_wrench"
    case bot = "psyche_bot"
    case sparkles = "psyche_sparkles"
    case sparklesFilled = "psyche_sparkles_filled"
    case brain = "psyche_brain"
    case cpu = "psyche_cpu"
    case chart = "psyche_chart"
    case alarm = "psyche_alarm"
    case settings = "psyche_settings"
    case sliders = "psyche_sliders"
    case compose = "psyche_compose"
    case search = "psyche_search"
    case close = "psyche_close"
    case info = "psyche_info"
    case plus = "psyche_plus"
    case mic = "psyche_mic"
    case arrowUp = "psyche_arrow_up"
    case stop = "psyche_stop"
    case ellipsis = "psyche_ellipsis"
    case copy = "psyche_copy"
    case refresh = "psyche_refresh"
    case sync = "psyche_sync"
    case speaker = "psyche_speaker"
    case branch = "psyche_branch"
    case share = "psyche_share"
    case trash = "psyche_trash"
    case pin = "psyche_pin"
    case cloud = "psyche_cloud"
    case storage = "psyche_storage"
    case moon = "psyche_moon"
    case shieldCheck = "psyche_shield_check"
    case doc = "psyche_doc"
    case chatBubbles = "psyche_chat_bubbles"
    case chevronRight = "psyche_chevron_right"
    case chevronDown = "psyche_chevron_down"
    case chevronUp = "psyche_chevron_up"
    case chevronLeft = "psyche_chevron_left"
    case chevronUpDown = "psyche_chevron_up_down"
    case waveform = "psyche_waveform"
    case check = "psyche_check"
    case checkCircle = "psyche_check_circle"
    case checkCircleFilled = "psyche_check_circle_filled"
    case warning = "psyche_warning"
    case warningCircle = "psyche_warning_circle"
    case warningFilled = "psyche_warning_filled"
    case pencil = "psyche_pencil"
    case eye = "psyche_eye"
    case eyeSlash = "psyche_eye_slash"
    case externalLink = "psyche_external_link"
    case undo = "psyche_undo"
    case arrowRight = "psyche_arrow_right"
    case quote = "psyche_quote"
    case ellipsisCircle = "psyche_ellipsis_circle"
    case phone = "psyche_phone"
    case minusCircle = "psyche_minus_circle"
    case keyboard = "psyche_keyboard"
    case code = "psyche_code"
    case camera = "psyche_camera"
    case photo = "psyche_photo"
    case photos = "psyche_photos"
    case speakerMuted = "psyche_speaker_muted"
    case speakerQuiet = "psyche_speaker_quiet"
    case closeCircleFilled = "psyche_close_circle_filled"
    case pause = "psyche_pause"
    case pauseCircleFilled = "psyche_pause_circle_filled"
    case play = "psyche_play"
    case playCircleFilled = "psyche_play_circle_filled"
    case stopCircleFilled = "psyche_stop_circle_filled"
    case hourglass = "psyche_hourglass"
    case clock = "psyche_clock"
    case infoCircleFilled = "psyche_info_circle_filled"
    case lightbulb = "psyche_lightbulb"
    case sun = "psyche_sun"
    case speedometer = "psyche_speedometer"
    case download = "psyche_download"
    case upload = "psyche_upload"
    case expand = "psyche_expand"
    case collapse = "psyche_collapse"
    case playCircle = "psyche_play_circle"
    case stopCircle = "psyche_stop_circle"
    case closeCircle = "psyche_close_circle"
    case film = "psyche_film"
    case archiveBox = "psyche_archive_box"
    case cycle = "psyche_cycle"
    case restore = "psyche_restore"
    case arrowDownCircle = "psyche_arrow_down_circle"
    case arrowDownCircleFilled = "psyche_arrow_down_circle_filled"
    case arrowUpCircleFilled = "psyche_arrow_up_circle_filled"
    case routeSplit = "psyche_route_split"
    case viewport = "psyche_viewport"
    case bolt = "psyche_bolt"
    case boltCircle = "psyche_bolt_circle"
    case boltCheck = "psyche_bolt_check"
    case cloudAlert = "psyche_cloud_alert"
    case cloudCheck = "psyche_cloud_check"
    case cloudUpload = "psyche_cloud_upload"
    case cloudDownload = "psyche_cloud_download"
    case cloudSync = "psyche_cloud_sync"
    case docUpload = "psyche_doc_upload"
    case indentList = "psyche_indent_list"
    case braces = "psyche_braces"
    case monitor = "psyche_monitor"
    case pencilLine = "psyche_pencil_line"
    case link = "psyche_link"
    case key = "psyche_key"
    case memoryChip = "psyche_memory_chip"
    case lock = "psyche_lock"
    case hand = "psyche_hand"
    case handCircle = "psyche_hand_circle"
    case chatAdd = "psyche_chat_add"
    case chatWarning = "psyche_chat_warning"
    case chatQuestion = "psyche_chat_question"
    case questionCircle = "psyche_question_circle"
    case dictation = "psyche_dictation"
    case group = "psyche_group"
    case pieChart = "psyche_pie_chart"
    case brush = "psyche_brush"
    case numberCircle = "psyche_number_circle"
    case translate = "psyche_translate"
    case heart = "psyche_heart"
    case banknote = "psyche_banknote"
    case map = "psyche_map"
    case book = "psyche_book"
    case palette = "psyche_palette"
    case calendarCheck = "psyche_calendar_check"
    case unlock = "psyche_unlock"
    case pinOff = "psyche_pin_off"
    case paperclip = "psyche_paperclip"
    case textAlignLeft = "psyche_text_align_left"
    case plusCircle = "psyche_plus_circle"
    case alertMark = "psyche_alert_mark"
    case arrowDown = "psyche_arrow_down"
    case speakerPlain = "psyche_speaker_plain"
    case trashFilled = "psyche_trash_filled"
    case command = "psyche_command"
    case pictureInPicture = "psyche_picture_in_picture"
    case textBubble = "psyche_text_bubble"
    case shippingBox = "psyche_shipping_box"
    case folderShared = "psyche_folder_shared"
    case horizontalRange = "psyche_horizontal_range"
    case arrowUpToLine = "psyche_arrow_up_to_line"
    case arrowUpCircle = "psyche_arrow_up_circle"
    case percent = "psyche_percent"
    case repeatCycle = "psyche_repeat_cycle"
    case person = "psyche_person"
    case personFilled = "psyche_person_filled"
    case star = "psyche_star"
    case starFilled = "psyche_star_filled"
    case calendar = "psyche_calendar"
    case accountVerified = "psyche_account_verified"
    case mountains = "psyche_mountains"
    case cube = "psyche_cube"
    case folderMinus = "psyche_folder_minus"
    case keyOutline = "psyche_key_outline"
    case videoCamera = "psyche_video_camera"
    case photoGenerate = "psyche_photo_generate"
    case videoGenerate = "psyche_video_generate"
    case barChart = "psyche_bar_chart"
    case keyOff = "psyche_key_off"

    case navFiles = "psyche_nav_files"
    case navTerminal = "psyche_nav_terminal"
    case navSkills = "psyche_nav_skills"
    case navMcp = "psyche_nav_mcp"
    case navBrowser = "psyche_nav_browser"
    case navTools = "psyche_nav_tools"
    case navSubAgents = "psyche_nav_sub_agents"
    case navSoul = "psyche_nav_soul"
    case navMemory = "psyche_nav_memory"
    case navProviders = "psyche_nav_providers"
    case navUsage = "psyche_nav_usage"
    case navAlarms = "psyche_nav_alarms"
    case navCustomize = "psyche_nav_customize"
    case navAppearance = "psyche_nav_appearance"
    case navModelGroups = "psyche_nav_model_groups"
    case navEnvironment = "psyche_nav_environment"
    case navCloudSync = "psyche_nav_cloud_sync"
    case navBackup = "psyche_nav_backup"
    case navStorage = "psyche_nav_storage"
    case navFeedback = "psyche_nav_feedback"
    case navOpenBrowser = "psyche_nav_open_browser"

    /// Maps an existing SF Symbol name to its matching self-drawn vector SVG asset, if available.
    static func fromSystemName(_ systemName: String) -> PsycheIcon? {
        switch systemName {
        case "house": return .home
        case "house.fill": return .homeFilled
        case "square.grid.2x2": return .more
        case "square.grid.2x2.fill": return .moreFilled
        case "folder", "folder.fill": return .navFiles
        case "externaldrive.badge.plus", "folder.badge.plus": return .folderPlus
        case "terminal", "terminal.fill", "apple.terminal": return .navTerminal
        case "puzzlepiece.extension", "puzzlepiece.extension.fill", "puzzlepiece", "puzzlepiece.fill": return .navSkills
        case "square.stack.3d.up", "square.stack.3d.up.fill": return .mcp
        case "square.3.layers.3d": return .layers
        case "safari", "safari.fill", "globe", "globe.americas.fill", "globe.badge.chevron.backward": return .navBrowser
        case "wrench.and.screwdriver", "wrench.and.screwdriver.fill": return .navTools
        case "sparkles.rectangle.stack", "sparkles.rectangle.stack.fill": return .navSubAgents
        case "sparkles": return .sparkles
        case "brain.head.profile", "brain.head.profile.fill": return .navMemory
        case "cpu", "cpu.fill": return .cpu
        case "chart.line.uptrend.xyaxis": return .navUsage
        case "alarm", "alarm.fill": return .navAlarms
        case "gearshape", "gearshape.fill", "gear": return .settings
        case "slider.horizontal.3": return .sliders
        case "square.and.pencil": return .compose
        case "magnifyingglass": return .search
        case "xmark": return .close
        case "info.circle": return .info
        case "plus": return .plus
        case "mic", "mic.fill": return .mic
        case "arrow.up": return .arrowUp
        case "stop.fill": return .stop
        case "ellipsis": return .ellipsis
        case "doc.on.doc", "doc.on.clipboard", "doc.on.doc.fill", "document.on.clipboard": return .copy
        case "arrow.clockwise": return .refresh
        case "arrow.triangle.2.circlepath", "arrow.triangle.2.circlepath.circle.fill", "clock.arrow.circlepath": return .sync
        case "speaker.wave.2", "speaker.wave.2.fill": return .speakerQuiet
        case "arrow.branch": return .branch
        case "square.and.arrow.up": return .share
        case "trash": return .trash
        case "pin", "pin.fill": return .pin
        case "icloud", "icloud.fill": return .navCloudSync
        case "externaldrive", "externaldrive.fill", "externaldrive.badge.timemachine", "externaldrive.badge.questionmark": return .navStorage
        case "moon", "moon.stars": return .moon
        case "checkmark.shield", "checkmark.shield.fill": return .shieldCheck
        case "doc.text", "doc.text.fill", "doc", "arrow.down.doc.fill", "doc.fill", "doc.plaintext": return .doc
        case "bubble.left.and.bubble.right", "bubble.left.fill", "bubble.left.and.bubble.right.fill", "bubble.left.and.text.bubble.right": return .chatBubbles
        case "chevron.forward", "chevron.right", "chevron.compact.right": return .chevronRight
        case "chevron.backward", "chevron.left": return .chevronLeft
        case "chevron.down": return .chevronDown
        case "chevron.up": return .chevronUp
        case "chevron.up.chevron.down": return .chevronUpDown
        case "waveform": return .waveform
        case "checkmark": return .check
        case "checkmark.circle", "checkmark.seal": return .checkCircle
        case "checkmark.circle.fill", "checkmark.seal.fill": return .checkCircleFilled
        case "exclamationmark.triangle", "exclamationmark.circle": return .warning
        case "exclamationmark.triangle.fill", "exclamationmark.circle.fill": return .warningFilled
        case "pencil": return .pencil
        case "eye": return .eye
        case "eye.slash": return .eyeSlash
        case "arrow.up.right.square": return .externalLink
        case "arrow.uturn.backward", "arrow.uturn.backward.circle.fill": return .undo
        case "arrow.right": return .arrowRight
        case "text.quote": return .quote
        case "ellipsis.circle": return .ellipsisCircle
        case "iphone": return .phone
        case "minus.circle", "minus.circle.fill": return .minusCircle
        case "keyboard": return .keyboard
        case "chevron.left.forwardslash.chevron.right": return .code
        case "camera": return .camera
        case "photo": return .photo
        case "photo.on.rectangle": return .photos
        case "speaker.slash", "speaker.slash.fill": return .speakerMuted
        case "speaker.wave.1", "speaker.wave.1.fill": return .speakerQuiet
        case "xmark.circle.fill": return .closeCircleFilled
        case "pause.fill": return .pause
        case "pause.circle.fill": return .pauseCircleFilled
        case "play.fill": return .play
        case "play.circle.fill": return .playCircleFilled
        case "stop.circle.fill": return .stopCircleFilled
        case "hourglass": return .hourglass
        case "clock": return .clock
        case "info.circle.fill": return .infoCircleFilled
        case "lightbulb", "lightbulb.fill": return .lightbulb
        case "sun.max", "sun.max.fill": return .sun
        case "speedometer": return .speedometer
        case "square.and.arrow.down": return .download
        case "tray.and.arrow.up": return .upload
        case "arrow.up.left.and.arrow.down.right": return .expand
        case "arrow.down.right.and.arrow.up.left": return .collapse
        case "play.circle": return .playCircle
        case "stop.circle": return .stopCircle
        case "xmark.circle": return .closeCircle
        case "film": return .film
        case "archivebox", "archivebox.fill": return .archiveBox
        case "arrow.2.squarepath": return .cycle
        case "arrow.counterclockwise": return .restore
        case "arrow.down.circle": return .arrowDownCircle
        case "arrow.down.circle.fill": return .arrowDownCircleFilled
        case "arrow.up.circle.fill": return .arrowUpCircleFilled
        case "arrow.triangle.branch": return .routeSplit
        case "aspectratio": return .viewport
        case "bolt.fill", "bolt.horizontal.fill": return .bolt
        case "bolt.horizontal.circle": return .boltCircle
        case "bolt.badge.checkmark": return .boltCheck
        case "exclamationmark.icloud": return .cloudAlert
        case "checkmark.icloud", "checkmark.icloud.fill": return .cloudCheck
        case "icloud.and.arrow.up": return .cloudUpload
        case "icloud.and.arrow.down": return .cloudDownload
        case "arrow.triangle.2.circlepath.icloud": return .cloudSync
        case "doc.badge.arrow.up", "arrow.up.doc": return .docUpload
        case "list.bullet.indent": return .indentList
        case "curlybraces": return .braces
        case "desktopcomputer": return .monitor
        case "pencil.line": return .pencilLine
        case "link": return .link
        case "key.fill": return .key
        case "memorychip", "memorychip.fill": return .memoryChip
        case "lock.fill", "lock": return .lock
        case "hand.raised.fill": return .hand
        case "hand.raised.circle": return .handCircle
        case "plus.bubble": return .chatAdd
        case "exclamationmark.bubble": return .chatWarning
        case "questionmark.bubble": return .chatQuestion
        case "questionmark.circle": return .questionCircle
        case "waveform.and.mic", "waveform.badge.mic": return .dictation
        case "person.2", "person.2.fill": return .group
        case "chart.pie", "chart.pie.fill": return .pieChart
        case "paintbrush", "paintbrush.pointed.fill": return .brush
        case "number.circle.fill": return .numberCircle
        case "character.bubble": return .translate
        case "heart.fill": return .heart
        case "banknote.fill": return .banknote
        case "map.fill": return .map
        case "book.closed.fill": return .book
        case "paintpalette.fill": return .palette
        case "calendar.badge.checkmark": return .calendarCheck
        case "lock.open", "lock.open.fill": return .unlock
        case "pin.slash": return .pinOff
        case "paperclip": return .paperclip
        case "text.alignleft": return .textAlignLeft
        case "plus.circle": return .plusCircle
        case "exclamationmark": return .alertMark
        case "arrow.down": return .arrowDown
        case "speaker.fill": return .speakerPlain
        case "trash.fill": return .trashFilled
        case "command": return .command
        case "pip": return .pictureInPicture
        case "text.bubble": return .textBubble
        case "shippingbox", "shippingbox.fill": return .shippingBox
        case "folder.badge.person.crop": return .folderShared
        case "arrow.left.and.right": return .horizontalRange
        case "arrow.up.to.line": return .arrowUpToLine
        case "arrow.up.circle": return .arrowUpCircle
        case "percent": return .percent
        case "repeat": return .repeatCycle
        case "person": return .person
        case "person.fill": return .personFilled
        case "star": return .star
        case "star.fill": return .starFilled
        case "calendar": return .calendar
        case "person.badge.shield.checkmark": return .accountVerified
        case "mountain.2": return .mountains
        case "cube": return .cube
        case "folder.badge.minus": return .folderMinus
        case "key": return .keyOutline
        case "video": return .videoCamera
        case "photo.badge.plus": return .photoGenerate
        case "video.badge.plus": return .videoGenerate
        case "chart.bar": return .barChart
        case "key.slash": return .keyOff
        default: return nil
        }
    }

    /// Returns a template-rendered `UIImage` scaled cleanly for UIKit surfaces (menus, nav bar items).
    static func uiImage(for systemName: String, pointSize: CGFloat) -> UIImage? {
        fromSystemName(systemName)?.uiImage(pointSize: pointSize)
            ?? UIImage(systemName: systemName, withConfiguration: UIImage.SymbolConfiguration(pointSize: pointSize))
    }

    func uiImage(pointSize: CGFloat = 20) -> UIImage? {
        guard let raw = UIImage(named: rawValue) else { return nil }
        let target = CGSize(width: pointSize, height: pointSize)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            raw.draw(in: CGRect(origin: .zero, size: target))
        }.withRenderingMode(.alwaysTemplate)
    }
}

/// The flat preview inside the app follows its appearance or the explicit icon choice.
struct PsycheAppIconPreview: View {
    @AppStorage("appIconMode") private var mode = 0
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if mode == 2 || (mode != 1 && colorScheme == .dark) {
            Image("PsycheSereneIconDark")
                .resizable()
                .scaledToFit()
                .scaleEffect(1.2)
                .background(Color.black)
                .clipped()
        } else if let light = UIImage(named: "AppIcon60x60") {
            Image(uiImage: light).resizable().scaledToFit()
        } else {
            Image("PsycheSereneIconLight").resizable().scaledToFit()
        }
    }
}

/// A catalog glyph next to Dynamic Type text, sized with the same text style.
struct PsycheInlineIcon: View {
    let systemName: String
    @ScaledMetric private var size: CGFloat

    init(_ systemName: String, size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) {
        self.systemName = systemName
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    var body: some View {
        PsycheIconView(systemName: systemName, size: size)
    }
}

/// Renders a crisp template vector icon from `Assets.xcassets/PsycheIcons/` at an exact square point size.
struct PsycheIconView: View {
    private let icon: PsycheIcon?
    private let fallbackSystemName: String?
    private let size: CGFloat
    private let fallbackWeight: Font.Weight

    init(_ icon: PsycheIcon, size: CGFloat = 20) {
        self.icon = icon
        self.fallbackSystemName = nil
        self.size = size
        self.fallbackWeight = .regular
    }

    init(systemName: String, size: CGFloat = 20, fallbackWeight: Font.Weight = .regular) {
        self.icon = PsycheIcon.fromSystemName(systemName)
        self.fallbackSystemName = systemName
        self.size = size
        self.fallbackWeight = fallbackWeight
    }

    var body: some View {
        if let icon {
            Image(icon.rawValue)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else if let fallbackSystemName {
            Image(systemName: fallbackSystemName)
                .font(.system(size: size * 0.92, weight: fallbackWeight))
                .frame(width: size, height: size)
        }
    }
}

/// Multicolor layered vector icon catalog compiled into `Assets.xcassets/PsycheIcons/`
/// (`template-rendering-intent: original`) for Explore category cards.
enum PsycheExploreIcon: String, CaseIterable {
    case files = "psyche_mc_files"
    case terminal = "psyche_mc_terminal"
    case skills = "psyche_mc_skills"
    case mcp = "psyche_mc_mcp"
    case browser = "psyche_mc_browser"
    case agentTools = "psyche_mc_tools"
    case subAgents = "psyche_mc_agents"
    case soul = "psyche_mc_soul"
    case memory = "psyche_mc_memory"
    case providers = "psyche_mc_providers"
    case usage = "psyche_mc_usage"
    case alarms = "psyche_mc_alarms"
}

/// Renders a full-color layered vector icon from `Assets.xcassets/PsycheIcons/` without template tinting.
struct PsycheExploreIconView: View {
    let icon: PsycheExploreIcon
    let size: CGFloat

    init(_ icon: PsycheExploreIcon, size: CGFloat = 34) {
        self.icon = icon
        self.size = size
    }

    var body: some View {
        Image(icon.rawValue)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

/// Colorful file-type vector icons (`Assets.xcassets/PsycheIcons/psyche_file_*.imageset`)
/// matching the attachment & file-browser icon taxonomy.
enum PsycheFileTypeIcon: String, CaseIterable {
    case folder = "psyche_mc_files"
    case pdf = "psyche_file_pdf"
    case word = "psyche_file_word"
    case doc = "psyche_file_doc"
    case excel = "psyche_file_excel"
    case sheet = "psyche_file_sheet"
    case ppt = "psyche_file_ppt"
    case slide = "psyche_file_slide"
    case photo = "psyche_file_photo"
    case code = "psyche_file_code"
    case archive = "psyche_file_archive"
    case audio = "psyche_file_audio"
    case video = "psyche_file_video"
    case generic = "psyche_file_generic"

    static func forExtension(_ ext: String) -> PsycheFileTypeIcon {
        switch ext.lowercased() {
        case "pdf":
            return .pdf
        case "doc", "docx":
            return .word
        case "pages", "rtf", "rtfd", "txt", "md", "markdown", "log":
            return .doc
        case "xls", "xlsx":
            return .excel
        case "csv", "tsv", "numbers":
            return .sheet
        case "ppt", "pptx":
            return .ppt
        case "key":
            return .slide
        case "png", "jpg", "jpeg", "gif", "webp", "bmp", "tiff", "heic", "svg":
            return .photo
        case "swift", "py", "js", "ts", "jsx", "tsx", "c", "cpp", "cc", "h", "hpp",
             "rs", "go", "java", "kt", "rb", "php", "sh", "bash", "zsh",
             "html", "htm", "css", "scss", "sql", "json", "yaml", "yml", "toml", "xml", "plist":
            return .code
        case "zip", "tar", "gz", "bz2", "xz", "7z", "rar":
            return .archive
        case "mp3", "m4a", "wav", "aac", "ogg", "flac":
            return .audio
        case "mp4", "mov", "m4v", "avi", "mkv", "webm":
            return .video
        default:
            return .generic
        }
    }

    static func forFileName(_ fileName: String, isDirectory: Bool = false) -> PsycheFileTypeIcon {
        if isDirectory { return .folder }
        return forExtension((fileName as NSString).pathExtension)
    }
}

/// Renders a colorful file-type vector SVG at an exact point size.
struct PsycheFileTypeIconView: View {
    let icon: PsycheFileTypeIcon
    let size: CGFloat

    init(_ icon: PsycheFileTypeIcon, size: CGFloat = 24) {
        self.icon = icon
        self.size = size
    }

    init(fileName: String, isDirectory: Bool = false, size: CGFloat = 24) {
        self.icon = PsycheFileTypeIcon.forFileName(fileName, isDirectory: isDirectory)
        self.size = size
    }

    init(fileExtension: String, size: CGFloat = 24) {
        self.icon = PsycheFileTypeIcon.forExtension(fileExtension)
        self.size = size
    }

    var body: some View {
        Image(icon.rawValue)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}
