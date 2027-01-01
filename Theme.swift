import AppKit

// The look of Hidden Chat: smoked glass and purple. Whatever is behind the window shows through faintly
// (a drop-down menu, question bubbles, formatted answers, a floating input with a purple send button), with the
// editorial serif from DESIGN.md for headlines.

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
}

enum Theme {
    // The glass: how much of the frosting covers what's behind (less = clearer), and the smoky violet
    // shade over it (more = darker). The shade is what keeps text readable over a white page.
    static let frost: CGFloat = 0.86
    static let main = NSColor(hex: 0x181227, alpha: 0.42)
    // Everything on the glass is a lighter or darker layer of it, so the background carries through.
    static let raised = NSColor(white: 1, alpha: 0.07)       // the input box
    static let bubble = NSColor(white: 1, alpha: 0.11)       // the user's messages
    static let selected = NSColor(white: 1, alpha: 0.12)     // a highlighted menu row
    static let hover = NSColor(white: 1, alpha: 0.06)
    static let well = NSColor(white: 0, alpha: 0.30)         // segmented control track, code blocks
    static let divider = NSColor(white: 1, alpha: 0.08)
    static let border = NSColor(white: 1, alpha: 0.14)
    static let borderStrong = NSColor(white: 1, alpha: 0.20)
    // For small pieces that float on the screen by themselves, with no glass under them.
    static let solid = NSColor(hex: 0x0e0d12)
    static let solidRaised = NSColor(hex: 0x16141c)
    static let menu = NSColor(hex: 0x1a1626)         // drops down over the conversation, whose words mustn't show through
    // Text
    static let text = NSColor(hex: 0xffffff)
    static let body = NSColor(hex: 0xfcfbfe)         // answers
    static let muted = NSColor(hex: 0xe2ddec)
    static let faint = NSColor(hex: 0xd0cadd)
    // Purple accent
    static let accent = NSColor(hex: 0x8b5cf6)
    static let accentLight = NSColor(hex: 0xa78bfa)
    static let accentText = NSColor(hex: 0xd4c8ff)   // purple words and small icons, light enough for the glass
    static let accentDeep = NSColor(hex: 0x6d28d9)
    static let link = NSColor(hex: 0xd4c8ff)
    static let error = NSColor(hex: 0xffb8c6)
    static let selection = NSColor(hex: 0x3b2d63)

    // Fonts. DESIGN.md's PP Editorial Old / Inter / JetBrains Mono are used when installed,
    // otherwise New York, San Francisco and SF Mono.
    private static let families = Set(NSFontManager.shared.availableFontFamilies)

    static func display(_ size: CGFloat) -> NSFont {
        if families.contains("PP Editorial Old"), let f = NSFont(name: "PPEditorialOld-Regular", size: size) { return f }
        let system = NSFont.systemFont(ofSize: size)
        if let serif = system.fontDescriptor.withDesign(.serif), let f = NSFont(descriptor: serif, size: size) { return f }
        return NSFont(name: "Georgia", size: size) ?? system
    }

    static func ui(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
        if families.contains("Inter") {
            let d = NSFontDescriptor(fontAttributes: [.family: "Inter", .traits: [NSFontDescriptor.TraitKey.weight: weight]])
            if let f = NSFont(descriptor: d, size: size) { return f }
        }
        return .systemFont(ofSize: size, weight: weight)
    }

    static func mono(_ size: CGFloat) -> NSFont {
        if families.contains("JetBrains Mono"), let f = NSFont(name: "JetBrainsMono-Regular", size: size) { return f }
        return .monospacedSystemFont(ofSize: size, weight: .regular)
    }

    static func symbol(_ name: String, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    }

    /// A soft dark glow behind words, so they stay readable when something bright shows through the glass.
    static let halo: NSShadow = {
        let s = NSShadow()
        s.shadowColor = NSColor(hex: 0x0c0816, alpha: 0.6)
        s.shadowBlurRadius = 4
        s.shadowOffset = .zero
        return s
    }()

    /// Puts the glow behind whatever `view` draws.
    @discardableResult
    static func withHalo<V: NSView>(_ view: V) -> V {
        view.wantsLayer = true
        view.shadow = halo
        return view
    }

    static func label(_ text: String, _ font: NSFont, _ color: NSColor) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        l.font = font
        l.textColor = color
        return withHalo(l)
    }

    static func icon(_ name: String, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular) -> NSImageView {
        let v = NSImageView()
        v.image = symbol(name, size: size, color: color, weight: weight)
        v.setContentHuggingPriority(.required, for: .horizontal)
        return v
    }
}

// MARK: Surfaces

class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// A flat rectangle or rounded box: fill, optional 1 pt border, optional rule on one edge.
class SurfaceView: FlippedView {
    var fill: NSColor? { didSet { needsDisplay = true } }
    var border: NSColor? { didSet { needsDisplay = true } }
    var radius: CGFloat
    var topRule: NSColor?
    var rightRule: NSColor?

    init(fill: NSColor?, border: NSColor? = nil, radius: CGFloat = 0) {
        self.fill = fill
        self.border = border
        self.radius = radius
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
        if let fill { fill.setFill(); radius > 0 ? path.fill() : bounds.fill() }
        if let border { border.setStroke(); path.lineWidth = 1; path.stroke() }
        if let topRule { topRule.setFill(); NSRect(x: 0, y: 0, width: bounds.width, height: 1).fill() }
        if let rightRule { rightRule.setFill(); NSRect(x: bounds.width - 1, y: 0, width: 1, height: bounds.height).fill() }
    }
}

/// An input's box. Its border turns purple while the field inside has focus (and the window is active).
final class FieldBox: SurfaceView {
    private var observation: NSKeyValueObservation?
    private var tokens: [NSObjectProtocol] = []
    private var focused = false { didSet { if focused != oldValue { border = focused ? Theme.accent.withAlphaComponent(0.7) : Theme.border } } }

    init(radius: CGFloat) { super.init(fill: Theme.raised, border: Theme.border, radius: radius) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidMoveToWindow() {
        observation = nil
        tokens.forEach(NotificationCenter.default.removeObserver)
        tokens = []
        guard let window else { return }
        observation = window.observe(\.firstResponder) { [weak self] _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.refresh() } }
        }
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
            tokens.append(NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            })
        }
        refresh()
    }

    private func refresh() {
        guard let window, window.isKeyWindow, let responder = window.firstResponder as? NSView else { focused = false; return }
        let view = (responder as? NSText)?.delegate as? NSView ?? responder  // a text field edits through a field editor
        focused = view.isDescendant(of: self) || responder.isDescendant(of: self)
    }
}

/// Frosted glass filling a window: a soft blur of whatever is behind it. The window's content goes on top.
final class GlassView: NSVisualEffectView {
    init() {
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .behindWindow
        state = .active  // stay glass while another app is in front, which is most of the time
        alphaValue = Theme.frost
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Makes `window` see-through and lays the glass behind everything in `content`, with `shade` over it
    /// (nil when the views in `content` bring their own).
    static func install(in window: NSWindow, behind content: NSView, shade: NSColor? = nil) {
        window.isOpaque = false
        window.backgroundColor = .clear
        var below: NSView?
        for layer in [GlassView(), shade.map { SurfaceView(fill: $0) }].compactMap({ $0 }) as [NSView] {
            layer.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(layer, positioned: below == nil ? .below : .above, relativeTo: below)
            NSLayoutConstraint.activate([
                layer.topAnchor.constraint(equalTo: content.topAnchor),
                layer.bottomAnchor.constraint(equalTo: content.bottomAnchor),
                layer.leadingAnchor.constraint(equalTo: content.leadingAnchor),
                layer.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            ])
            below = layer
        }
    }
}

/// The app's mark: an orange rounded square with a symbol.
final class AppMark: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 24, height: 24) }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6)
        NSGradient(starting: Theme.accentLight, ending: Theme.accentDeep)?.draw(in: path, angle: -60)
        if let image = Theme.symbol("eye.slash.fill", size: 11, color: .white, weight: .semibold) {
            let s = image.size
            image.draw(in: NSRect(x: (bounds.width - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height))
        }
    }
}

// MARK: Controls

/// A clickable view: runs `onClick` on mouse-up inside, responds to the first click in an inactive window,
/// and tracks hover.
class ClickableView: FlippedView {
    var onClick: () -> Void = {}
    var isEnabled = true { didSet { needsDisplay = true } }
    private(set) var hovered = false
    private(set) var pressed = false

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { if isEnabled { addCursorRect(bounds, cursor: .pointingHand) } }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { hovered = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hovered = false; needsDisplay = true }
    override func mouseDown(with event: NSEvent) { guard isEnabled else { return }; pressed = true; needsDisplay = true }
    override func mouseUp(with event: NSEvent) {
        guard pressed else { return }
        pressed = false
        needsDisplay = true
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick() }
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityPerformPress() -> Bool { onClick(); return true }
}

/// A row in the menu: icon and title, plus an "on" dot for modes or a switch for toggles.
final class MenuRow: ClickableView {
    enum Kind { case action, mode, toggle }
    let kind: Kind
    var title: String { didSet { needsDisplay = true } }
    var symbol: String
    var isOn = false { didSet { needsDisplay = true } }
    var filled = false  // always highlighted (New chat)

    init(_ title: String, symbol: String, kind: Kind = .action) {
        self.title = title
        self.symbol = symbol
        self.kind = kind
        super.init(frame: .zero)
        heightAnchor.constraint(equalToConstant: 34).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func accessibilityLabel() -> String? { title }
    override func accessibilityValue() -> Any? { kind == .action ? nil : (isOn ? "on" : "off") }

    override func draw(_ dirtyRect: NSRect) {
        let highlighted = filled || (kind == .mode && isOn)
        if highlighted || hovered || pressed {
            (pressed ? Theme.borderStrong : highlighted ? Theme.selected : Theme.hover).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill()
        }
        let color = isEnabled ? Theme.text : Theme.faint
        if let image = Theme.symbol(kind == .mode && isOn ? "stop.fill" : symbol, size: 13, color: kind == .mode && isOn ? Theme.accent : color) {
            let s = image.size
            image.draw(in: NSRect(x: 10 + (18 - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height))
        }
        let attrs: [NSAttributedString.Key: Any] = [.font: Theme.ui(13.5), .foregroundColor: color, .shadow: Theme.halo]
        let size = (title as NSString).size(withAttributes: attrs)
        (title as NSString).draw(at: NSPoint(x: 38, y: (bounds.height - size.height) / 2), withAttributes: attrs)

        switch kind {
        case .action: break
        case .mode where isOn:
            // A live dot; on hover it says what clicking does.
            if hovered {
                let stop: [NSAttributedString.Key: Any] = [.font: Theme.ui(11.5, .medium), .foregroundColor: Theme.muted]
                let s = ("Stop" as NSString).size(withAttributes: stop)
                ("Stop" as NSString).draw(at: NSPoint(x: bounds.width - 12 - s.width, y: (bounds.height - s.height) / 2), withAttributes: stop)
            } else {
                let dot = NSRect(x: bounds.width - 18, y: bounds.midY - 3.5, width: 7, height: 7)
                Theme.accent.withAlphaComponent(0.25).setFill()
                NSBezierPath(ovalIn: dot.insetBy(dx: -3, dy: -3)).fill()
                Theme.accent.setFill()
                NSBezierPath(ovalIn: dot).fill()
            }
        case .mode: break
        case .toggle:
            let track = NSRect(x: bounds.width - 40, y: bounds.midY - 8, width: 28, height: 16)
            (isOn ? Theme.accent : Theme.borderStrong).setFill()
            NSBezierPath(roundedRect: track, xRadius: 8, yRadius: 8).fill()
            let knob = NSRect(x: isOn ? track.maxX - 14 : track.minX + 2, y: track.minY + 2, width: 12, height: 12)
            (isOn ? NSColor.white : Theme.muted).setFill()
            NSBezierPath(ovalIn: knob).fill()
        }
    }
}

/// The button at the top of the window that drops the menu down.
final class MenuButton: ClickableView {
    var isOpen = false { didSet { needsDisplay = true } }

    override var intrinsicContentSize: NSSize { NSSize(width: 84, height: 24) }
    override func accessibilityLabel() -> String? { "Menu" }
    override func accessibilityValue() -> Any? { isOpen ? "open" : "closed" }

    override func draw(_ dirtyRect: NSRect) {
        (pressed ? Theme.borderStrong : isOpen || hovered ? Theme.selected : Theme.raised).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 7, yRadius: 7).fill()
        func draw(_ symbol: String, size: CGFloat, centerX: CGFloat) {
            guard let image = Theme.symbol(symbol, size: size, color: Theme.text, weight: .semibold) else { return }
            let s = image.size
            image.draw(in: NSRect(x: centerX - s.width / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height))
        }
        draw("line.3.horizontal", size: 11, centerX: 15)
        let attrs: [NSAttributedString.Key: Any] = [.font: Theme.ui(12.5, .medium), .foregroundColor: Theme.text, .shadow: Theme.halo]
        let size = ("Menu" as NSString).size(withAttributes: attrs)
        ("Menu" as NSString).draw(at: NSPoint(x: 27, y: (bounds.height - size.height) / 2), withAttributes: attrs)
        draw(isOpen ? "chevron.up" : "chevron.down", size: 8, centerX: bounds.width - 12)
    }
}

/// A small panel that slides open downwards, over what's below it. `content` sets its size.
final class DropPanel: SurfaceView {
    private let content: NSView
    private var height: NSLayoutConstraint!
    private(set) var isOpen = false

    init(content: NSView, width: CGFloat) {
        self.content = content
        super.init(fill: Theme.menu, border: Theme.borderStrong, radius: 12)
        clipsToBounds = true
        isHidden = true
        alphaValue = 0
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        height = heightAnchor.constraint(equalToConstant: 0)
        NSLayoutConstraint.activate([
            height,
            widthAnchor.constraint(equalToConstant: width),
            content.topAnchor.constraint(equalTo: topAnchor),  // the bottom stays free: it's uncovered as the panel opens
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
            content.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func setOpen(_ open: Bool, animated: Bool = true) {
        guard open != isOpen else { return }
        isOpen = open
        if open { isHidden = false }
        superview?.layoutSubtreeIfNeeded()
        let target = open ? content.frame.height : 0
        guard animated, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            height.constant = target
            alphaValue = open ? 1 : 0
            isHidden = !open
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            height.animator().constant = target
            animator().alphaValue = open ? 1 : 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated { if let self, !self.isOpen { self.isHidden = true } }
        })
    }
}

/// Two or more segments in a dark track; the selected one is raised.
final class SegmentedControl: ClickableView {
    let titles: [String]
    var selectedIndex = 0 { didSet { needsDisplay = true } }
    var onChange: (Int) -> Void = { _ in }

    init(_ titles: [String]) {
        self.titles = titles
        super.init(frame: .zero)
        heightAnchor.constraint(equalToConstant: 34).isActive = true
        onClick = {}
    }
    required init?(coder: NSCoder) { fatalError() }

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        super.mouseUp(with: event)
        guard bounds.contains(point), !titles.isEmpty else { return }
        let index = min(titles.count - 1, Int(point.x / (bounds.width / CGFloat(titles.count))))
        if index != selectedIndex { selectedIndex = index; onChange(index) }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.well.setFill()
        let track = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 9, yRadius: 9)
        track.fill()
        Theme.divider.setStroke()
        track.lineWidth = 1
        track.stroke()
        let width = bounds.width / CGFloat(titles.count)
        for (i, title) in titles.enumerated() {
            let cell = NSRect(x: CGFloat(i) * width, y: 0, width: width, height: bounds.height)
            if i == selectedIndex {
                let pill = NSBezierPath(roundedRect: cell.insetBy(dx: 3, dy: 3), xRadius: 7, yRadius: 7)
                Theme.bubble.setFill(); pill.fill()
                Theme.borderStrong.setStroke(); pill.lineWidth = 1; pill.stroke()
            }
            let attrs: [NSAttributedString.Key: Any] = [.font: Theme.ui(13.5, i == selectedIndex ? .medium : .regular),
                                                        .foregroundColor: i == selectedIndex ? Theme.text : Theme.muted, .shadow: Theme.halo]
            let s = (title as NSString).size(withAttributes: attrs)
            (title as NSString).draw(at: NSPoint(x: cell.midX - s.width / 2, y: cell.midY - s.height / 2), withAttributes: attrs)
        }
    }
}

/// A square icon button: purple with a white symbol (Send), or dark.
final class IconButton: ClickableView {
    var symbol: String { didSet { needsDisplay = true } }
    var light: Bool
    let side: CGFloat

    init(symbol: String, light: Bool = true, side: CGFloat = 30) {
        self.symbol = symbol
        self.light = light
        self.side = side
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: NSSize { NSSize(width: side, height: side) }

    override func draw(_ dirtyRect: NSRect) {
        let fill: NSColor = !isEnabled ? Theme.bubble : light ? (pressed ? Theme.accentDeep : hovered ? Theme.accentLight : Theme.accent)
            : (hovered ? Theme.selected : Theme.bubble)
        fill.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill()
        let color: NSColor = !isEnabled ? Theme.faint : light ? .white : Theme.text
        if let image = Theme.symbol(symbol, size: 13, color: color, weight: .bold) {
            let s = image.size
            image.draw(in: NSRect(x: (bounds.width - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height))
        }
    }
}

/// A text button: purple (primary) or dark with a border (secondary). 8 pt corners.
final class ThemedButton: NSButton {
    enum Style { case primary, secondary }

    var style: Style { didSet { needsDisplay = true } }
    var symbol: String? { didSet { invalidateIntrinsicContentSize(); needsDisplay = true } }
    var compact = false { didSet { invalidateIntrinsicContentSize() } }
    var onClick: (() -> Void)?

    override var title: String { didSet { invalidateIntrinsicContentSize(); needsDisplay = true } }
    override var isHighlighted: Bool { didSet { needsDisplay = true } }
    override var isEnabled: Bool { didSet { needsDisplay = true } }
    override var wantsUpdateLayer: Bool { false }

    init(_ title: String, symbol: String? = nil, style: Style, target: AnyObject? = nil, action: Selector? = nil) {
        self.style = style
        self.symbol = symbol
        super.init(frame: .zero)
        self.title = title
        isBordered = false
        if let target, let action {
            self.target = target
            self.action = action
        } else {
            self.target = self
            self.action = #selector(clicked)
        }
        setContentHuggingPriority(.required, for: .horizontal)
    }
    required init?(coder: NSCoder) { fatalError() }

    @objc private func clicked() { onClick?() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    private var labelFont: NSFont { Theme.ui(compact ? 12.5 : 13, .medium) }
    private var hPad: CGFloat { title.isEmpty ? (compact ? 7 : 9) : (compact ? 10 : 16) }
    private var iconSize: CGFloat { compact ? 11 : 12 }
    private var colors: (fill: NSColor, border: NSColor?, text: NSColor) {
        if !isEnabled { return (Theme.bubble, nil, Theme.faint) }
        switch style {
        case .primary: return (isHighlighted ? Theme.accentDeep : Theme.accent, nil, .white)
        case .secondary: return (isHighlighted ? Theme.selected : Theme.bubble, Theme.borderStrong, Theme.text)
        }
    }
    private var titleAttributes: [NSAttributedString.Key: Any] { [.font: labelFont, .foregroundColor: colors.text] }

    override var intrinsicContentSize: NSSize {
        var width = hPad * 2
        if !title.isEmpty { width += ceil((title as NSString).size(withAttributes: titleAttributes).width) }
        if symbol != nil { width += iconSize + 2 + (title.isEmpty ? 0 : 6) }
        return NSSize(width: width, height: compact ? 26 : 32)
    }

    override func draw(_ dirtyRect: NSRect) {
        let c = colors
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
        c.fill.setFill(); path.fill()
        if let border = c.border { border.setStroke(); path.lineWidth = 1; path.stroke() }
        let text = title as NSString
        let textSize = title.isEmpty ? .zero : text.size(withAttributes: titleAttributes)
        let icon = symbol.flatMap { Theme.symbol($0, size: iconSize, color: c.text, weight: .semibold) }
        let iconWidth = icon == nil ? 0 : iconSize + 2
        let gap: CGFloat = icon != nil && !title.isEmpty ? 6 : 0
        var x = (bounds.width - (iconWidth + gap + textSize.width)) / 2
        if let icon {
            let s = icon.size
            icon.draw(in: NSRect(x: x + (iconWidth - s.width) / 2, y: (bounds.height - s.height) / 2, width: s.width, height: s.height))
            x += iconWidth + gap
        }
        if !title.isEmpty { text.draw(at: NSPoint(x: x, y: (bounds.height - textSize.height) / 2), withAttributes: titleAttributes) }
    }
}

/// A borderless, background-less scroll view around a text view.
func scrolling(_ textView: NSTextView) -> NSScrollView {
    let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.scrollerStyle = .overlay
    scroll.borderType = .noBorder
    scroll.drawsBackground = false
    textView.frame = NSRect(origin: .zero, size: scroll.contentSize)
    textView.minSize = .zero
    textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
    textView.isVerticallyResizable = true
    textView.isHorizontallyResizable = false
    textView.autoresizingMask = [.width]
    textView.textContainer?.widthTracksTextView = true
    textView.textContainer?.containerSize = NSSize(width: scroll.contentSize.width, height: .greatestFiniteMagnitude)
    textView.drawsBackground = false
    textView.selectedTextAttributes = [.backgroundColor: Theme.selection]
    textView.insertionPointColor = Theme.text
    scroll.documentView = textView
    return scroll
}
