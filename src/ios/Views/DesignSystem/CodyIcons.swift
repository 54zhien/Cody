import SwiftUI
import UIKit

/// Self-drawn vector SVG icon catalog compiled into `Assets.xcassets/CodyIcons/`.
/// Every icon is stored as a template SVG with preserved vector representation so it scales
/// cleanly at any point size and inherits Light/Dark foreground tinting automatically.
enum CodyIcon: String, CaseIterable {
    case drawer = "cody_drawer"
    case home = "cody_home"
    case homeFilled = "cody_home_filled"
    case more = "cody_more"
    case moreFilled = "cody_more_filled"
    case folder = "cody_folder"
    case folderPlus = "cody_folder_plus"
    case terminal = "cody_terminal"
    case skills = "cody_skills"
    case mcp = "cody_mcp"
    case layers = "cody_layers"
    case globe = "cody_globe"
    case wrench = "cody_wrench"
    case bot = "cody_bot"
    case sparkles = "cody_sparkles"
    case sparklesFilled = "cody_sparkles_filled"
    case brain = "cody_brain"
    case cpu = "cody_cpu"
    case chart = "cody_chart"
    case alarm = "cody_alarm"
    case settings = "cody_settings"
    case sliders = "cody_sliders"
    case compose = "cody_compose"
    case search = "cody_search"
    case close = "cody_close"
    case info = "cody_info"
    case plus = "cody_plus"
    case mic = "cody_mic"
    case arrowUp = "cody_arrow_up"
    case stop = "cody_stop"
    case ellipsis = "cody_ellipsis"
    case copy = "cody_copy"
    case refresh = "cody_refresh"
    case sync = "cody_sync"
    case speaker = "cody_speaker"
    case branch = "cody_branch"
    case share = "cody_share"
    case trash = "cody_trash"
    case pin = "cody_pin"
    case cloud = "cody_cloud"
    case storage = "cody_storage"
    case moon = "cody_moon"
    case shieldCheck = "cody_shield_check"
    case doc = "cody_doc"
    case chatBubbles = "cody_chat_bubbles"
    case chevronRight = "cody_chevron_right"
    case chevronDown = "cody_chevron_down"
    case chevronUp = "cody_chevron_up"
    case chevronLeft = "cody_chevron_left"
    case chevronUpDown = "cody_chevron_up_down"
    case waveform = "cody_waveform"
    case check = "cody_check"
    case checkCircle = "cody_check_circle"
    case checkCircleFilled = "cody_check_circle_filled"
    case warning = "cody_warning"
    case warningCircle = "cody_warning_circle"
    case warningFilled = "cody_warning_filled"
    case pencil = "cody_pencil"
    case eye = "cody_eye"
    case eyeSlash = "cody_eye_slash"
    case externalLink = "cody_external_link"
    case undo = "cody_undo"
    case arrowRight = "cody_arrow_right"
    case quote = "cody_quote"
    case ellipsisCircle = "cody_ellipsis_circle"
    case phone = "cody_phone"
    case minusCircle = "cody_minus_circle"
    case keyboard = "cody_keyboard"
    case code = "cody_code"
    case camera = "cody_camera"
    case photo = "cody_photo"
    case photos = "cody_photos"
    case speakerMuted = "cody_speaker_muted"
    case speakerQuiet = "cody_speaker_quiet"
    case closeCircleFilled = "cody_close_circle_filled"
    case pause = "cody_pause"
    case pauseCircleFilled = "cody_pause_circle_filled"
    case play = "cody_play"
    case playCircleFilled = "cody_play_circle_filled"
    case stopCircleFilled = "cody_stop_circle_filled"
    case hourglass = "cody_hourglass"
    case clock = "cody_clock"
    case infoCircleFilled = "cody_info_circle_filled"
    case lightbulb = "cody_lightbulb"
    case sun = "cody_sun"
    case speedometer = "cody_speedometer"
    case download = "cody_download"
    case upload = "cody_upload"
    case expand = "cody_expand"
    case collapse = "cody_collapse"
    case playCircle = "cody_play_circle"
    case stopCircle = "cody_stop_circle"
    case closeCircle = "cody_close_circle"
    case film = "cody_film"
    case archiveBox = "cody_archive_box"
    case cycle = "cody_cycle"
    case restore = "cody_restore"
    case arrowDownCircle = "cody_arrow_down_circle"
    case arrowDownCircleFilled = "cody_arrow_down_circle_filled"
    case arrowUpCircleFilled = "cody_arrow_up_circle_filled"
    case routeSplit = "cody_route_split"
    case viewport = "cody_viewport"
    case bolt = "cody_bolt"
    case boltCircle = "cody_bolt_circle"
    case boltCheck = "cody_bolt_check"
    case cloudAlert = "cody_cloud_alert"
    case cloudCheck = "cody_cloud_check"
    case cloudUpload = "cody_cloud_upload"
    case cloudDownload = "cody_cloud_download"
    case cloudSync = "cody_cloud_sync"
    case docUpload = "cody_doc_upload"
    case indentList = "cody_indent_list"
    case braces = "cody_braces"
    case monitor = "cody_monitor"
    case pencilLine = "cody_pencil_line"
    case link = "cody_link"
    case key = "cody_key"
    case memoryChip = "cody_memory_chip"
    case lock = "cody_lock"
    case hand = "cody_hand"
    case handCircle = "cody_hand_circle"
    case chatAdd = "cody_chat_add"
    case chatWarning = "cody_chat_warning"
    case chatQuestion = "cody_chat_question"
    case questionCircle = "cody_question_circle"
    case dictation = "cody_dictation"
    case group = "cody_group"
    case pieChart = "cody_pie_chart"
    case brush = "cody_brush"
    case numberCircle = "cody_number_circle"
    case translate = "cody_translate"
    case heart = "cody_heart"
    case banknote = "cody_banknote"
    case map = "cody_map"
    case book = "cody_book"
    case palette = "cody_palette"
    case calendarCheck = "cody_calendar_check"
    case unlock = "cody_unlock"
    case pinOff = "cody_pin_off"
    case paperclip = "cody_paperclip"
    case textAlignLeft = "cody_text_align_left"
    case plusCircle = "cody_plus_circle"
    case alertMark = "cody_alert_mark"
    case arrowDown = "cody_arrow_down"
    case speakerPlain = "cody_speaker_plain"
    case trashFilled = "cody_trash_filled"
    case command = "cody_command"
    case pictureInPicture = "cody_picture_in_picture"
    case textBubble = "cody_text_bubble"
    case shippingBox = "cody_shipping_box"
    case folderShared = "cody_folder_shared"
    case horizontalRange = "cody_horizontal_range"
    case arrowUpToLine = "cody_arrow_up_to_line"
    case arrowUpCircle = "cody_arrow_up_circle"
    case percent = "cody_percent"
    case repeatCycle = "cody_repeat_cycle"
    case person = "cody_person"
    case personFilled = "cody_person_filled"
    case star = "cody_star"
    case starFilled = "cody_star_filled"
    case calendar = "cody_calendar"
    case accountVerified = "cody_account_verified"
    case mountains = "cody_mountains"
    case cube = "cody_cube"
    case folderMinus = "cody_folder_minus"
    case keyOutline = "cody_key_outline"
    case videoCamera = "cody_video_camera"
    case photoGenerate = "cody_photo_generate"
    case videoGenerate = "cody_video_generate"
    case barChart = "cody_bar_chart"
    case keyOff = "cody_key_off"

    case navFiles = "cody_nav_files"
    case navTerminal = "cody_nav_terminal"
    case navSkills = "cody_nav_skills"
    case navMcp = "cody_nav_mcp"
    case navBrowser = "cody_nav_browser"
    case navTools = "cody_nav_tools"
    case navSubAgents = "cody_nav_sub_agents"
    case navSoul = "cody_nav_soul"
    case navMemory = "cody_nav_memory"
    case navProviders = "cody_nav_providers"
    case navUsage = "cody_nav_usage"
    case navAlarms = "cody_nav_alarms"
    case navCustomize = "cody_nav_customize"
    case navAppearance = "cody_nav_appearance"
    case navModelGroups = "cody_nav_model_groups"
    case navEnvironment = "cody_nav_environment"
    case navCloudSync = "cody_nav_cloud_sync"
    case navBackup = "cody_nav_backup"
    case navStorage = "cody_nav_storage"
    case navFeedback = "cody_nav_feedback"
    case navOpenBrowser = "cody_nav_open_browser"

    /// Maps an existing SF Symbol name to its matching self-drawn vector SVG asset, if available.
    static func fromSystemName(_ systemName: String) -> CodyIcon? {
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
struct CodyAppIconPreview: View {
    @AppStorage("appIconMode") private var mode = 0
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if mode == 2 || (mode != 1 && colorScheme == .dark) {
            Image("LadySereneIconDark")
                .resizable()
                .scaledToFit()
                .scaleEffect(1.2)
                .background(Color.black)
                .clipped()
        } else if let light = UIImage(named: "AppIcon60x60") {
            Image(uiImage: light).resizable().scaledToFit()
        } else {
            Image("LadySereneIconLight").resizable().scaledToFit()
        }
    }
}

/// A catalog glyph next to Dynamic Type text, sized with the same text style.
struct CodyInlineIcon: View {
    let systemName: String
    @ScaledMetric private var size: CGFloat

    init(_ systemName: String, size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) {
        self.systemName = systemName
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    var body: some View {
        CodyIconView(systemName: systemName, size: size)
    }
}

/// Renders a crisp template vector icon from `Assets.xcassets/CodyIcons/` at an exact square point size.
struct CodyIconView: View {
    private let icon: CodyIcon?
    private let fallbackSystemName: String?
    private let size: CGFloat
    private let fallbackWeight: Font.Weight

    init(_ icon: CodyIcon, size: CGFloat = 20) {
        self.icon = icon
        self.fallbackSystemName = nil
        self.size = size
        self.fallbackWeight = .regular
    }

    init(systemName: String, size: CGFloat = 20, fallbackWeight: Font.Weight = .regular) {
        self.icon = CodyIcon.fromSystemName(systemName)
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

/// Multicolor layered vector icon catalog compiled into `Assets.xcassets/CodyIcons/`
/// (`template-rendering-intent: original`) for Explore category cards.
enum CodyExploreIcon: String, CaseIterable {
    case files = "cody_mc_files"
    case terminal = "cody_mc_terminal"
    case skills = "cody_mc_skills"
    case mcp = "cody_mc_mcp"
    case browser = "cody_mc_browser"
    case agentTools = "cody_mc_tools"
    case subAgents = "cody_mc_agents"
    case soul = "cody_mc_soul"
    case memory = "cody_mc_memory"
    case providers = "cody_mc_providers"
    case usage = "cody_mc_usage"
    case alarms = "cody_mc_alarms"
}

/// Renders a full-color layered vector icon from `Assets.xcassets/CodyIcons/` without template tinting.
struct CodyExploreIconView: View {
    let icon: CodyExploreIcon
    let size: CGFloat

    init(_ icon: CodyExploreIcon, size: CGFloat = 34) {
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

/// Colorful file-type vector icons (`Assets.xcassets/CodyIcons/cody_file_*.imageset`)
/// matching the attachment & file-browser icon taxonomy.
enum CodyFileTypeIcon: String, CaseIterable {
    case folder = "cody_mc_files"
    case pdf = "cody_file_pdf"
    case word = "cody_file_word"
    case doc = "cody_file_doc"
    case excel = "cody_file_excel"
    case sheet = "cody_file_sheet"
    case ppt = "cody_file_ppt"
    case slide = "cody_file_slide"
    case photo = "cody_file_photo"
    case code = "cody_file_code"
    case archive = "cody_file_archive"
    case audio = "cody_file_audio"
    case video = "cody_file_video"
    case generic = "cody_file_generic"

    static func forExtension(_ ext: String) -> CodyFileTypeIcon {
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

    static func forFileName(_ fileName: String, isDirectory: Bool = false) -> CodyFileTypeIcon {
        if isDirectory { return .folder }
        return forExtension((fileName as NSString).pathExtension)
    }
}

/// Renders a colorful file-type vector SVG at an exact point size.
struct CodyFileTypeIconView: View {
    let icon: CodyFileTypeIcon
    let size: CGFloat

    init(_ icon: CodyFileTypeIcon, size: CGFloat = 24) {
        self.icon = icon
        self.size = size
    }

    init(fileName: String, isDirectory: Bool = false, size: CGFloat = 24) {
        self.icon = CodyFileTypeIcon.forFileName(fileName, isDirectory: isDirectory)
        self.size = size
    }

    init(fileExtension: String, size: CGFloat = 24) {
        self.icon = CodyFileTypeIcon.forExtension(fileExtension)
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
