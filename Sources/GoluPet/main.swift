import AppKit
import AVFoundation
import IOKit.ps

// Golu — desktop pet for macOS. Transparent always-on-top character that
// walks, sits, sleeps, dances, can be dragged/thrown, and talks in bubbles.

enum PetState { case idle, walk, sit, sleep, dance, angry, falling, dragged }

final class SpriteStore {
    private var cache: [String: NSImage] = [:]
    private let dirs: [String]
    init() {
        var d: [String] = []
        if let r = Bundle.main.resourcePath { d.append(r + "/sprites") }
        d.append(FileManager.default.currentDirectoryPath + "/Resources/sprites")
        let exe = CommandLine.arguments.first ?? ""
        d.append((exe as NSString).deletingLastPathComponent + "/../../Resources/sprites")
        d.append((exe as NSString).deletingLastPathComponent + "/../Resources/sprites")
        dirs = d
    }
    func image(_ name: String, pet: String = "classic", flipped: Bool = false) -> NSImage? {
        let key = pet + "-" + name + (flipped ? "-flip" : "")
        if let c = cache[key] { return c }
        for dir in dirs {
            let path = dir + "/golu-\(pet)-\(name).png"
            let fallback = dir + "/golu-\(name).png"
            if let img = NSImage(contentsOfFile: path) ?? NSImage(contentsOfFile: fallback) {
                let out = flipped ? Self.flip(img) : img
                cache[key] = out
                return out
            }
        }
        return nil
    }
    static func flip(_ img: NSImage) -> NSImage {
        let out = NSImage(size: img.size)
        out.lockFocus()
        let t = NSAffineTransform()
        t.translateX(by: img.size.width, yBy: 0)
        t.scaleX(by: -1, yBy: 1)
        t.concat()
        img.draw(at: .zero, from: NSRect(origin: .zero, size: img.size),
                 operation: .sourceOver, fraction: 1)
        out.unlockFocus()
        return out
    }
}

final class PetView: NSImageView {
    var onMouseDown: ((NSEvent) -> Void)?
    var onMouseDragged: ((NSEvent) -> Void)?
    var onMouseUp: ((NSEvent) -> Void)?
    override func mouseDown(with event: NSEvent) { onMouseDown?(event) }
    override func mouseDragged(with event: NSEvent) { onMouseDragged?(event) }
    override func mouseUp(with event: NSEvent) { onMouseUp?(event) }
}

struct BubbleStyle {
    let id: String
    let name: String
    let material: NSVisualEffectView.Material
    let tint: NSColor
    let border: NSColor
    let text: NSColor
    let glass: Bool
}

let bubbleStyles: [BubbleStyle] = [
    BubbleStyle(id: "liquidLight", name: "Liquid Glass Light", material: .hudWindow,
                tint: NSColor.white.withAlphaComponent(0.35),
                border: NSColor.white.withAlphaComponent(0.85), text: .black, glass: true),
    BubbleStyle(id: "liquidDark", name: "Liquid Glass Dark", material: .hudWindow,
                tint: NSColor.black.withAlphaComponent(0.35),
                border: NSColor.white.withAlphaComponent(0.45), text: .white, glass: true),
    BubbleStyle(id: "frostedBlue", name: "Frosted Blue", material: .popover,
                tint: NSColor(calibratedRed: 0.55, green: 0.85, blue: 1, alpha: 0.35),
                border: NSColor.white.withAlphaComponent(0.85),
                text: NSColor(calibratedRed: 0.05, green: 0.2, blue: 0.4, alpha: 1), glass: true),
    BubbleStyle(id: "frostedPink", name: "Frosted Pink", material: .popover,
                tint: NSColor(calibratedRed: 1, green: 0.75, blue: 0.88, alpha: 0.4),
                border: NSColor.white.withAlphaComponent(0.85),
                text: NSColor(calibratedRed: 0.45, green: 0.15, blue: 0.35, alpha: 1), glass: true),
    BubbleStyle(id: "blackLimeGlass", name: "Black + Lime Glass", material: .hudWindow,
                tint: NSColor.black.withAlphaComponent(0.55),
                border: NSColor(calibratedRed: 0.75, green: 0.95, blue: 0.39, alpha: 1),
                text: NSColor(calibratedRed: 0.94, green: 1, blue: 0.86, alpha: 1), glass: true),
    BubbleStyle(id: "purpleGlass", name: "Purple Glass", material: .popover,
                tint: NSColor(calibratedRed: 0.8, green: 0.7, blue: 1, alpha: 0.4),
                border: NSColor.white.withAlphaComponent(0.85),
                text: NSColor(calibratedRed: 0.25, green: 0.12, blue: 0.45, alpha: 1), glass: true),
    BubbleStyle(id: "softGlass", name: "Soft Glass", material: .popover,
                tint: NSColor.white.withAlphaComponent(0.75),
                border: NSColor.white, text: NSColor(calibratedRed: 0.14, green: 0.16, blue: 0.24, alpha: 1), glass: true),
    BubbleStyle(id: "blackLime", name: "Black + Lime", material: .hudWindow,
                tint: NSColor(calibratedRed: 0.07, green: 0.07, blue: 0.09, alpha: 0.96),
                border: NSColor(calibratedRed: 0.75, green: 0.95, blue: 0.39, alpha: 1),
                text: NSColor(calibratedRed: 0.96, green: 1, blue: 0.88, alpha: 1), glass: false),
    BubbleStyle(id: "cuteCream", name: "Cute Cream", material: .popover,
                tint: NSColor(calibratedRed: 1, green: 0.98, blue: 0.94, alpha: 0.97),
                border: NSColor(calibratedRed: 1, green: 0.67, blue: 0.78, alpha: 1),
                text: NSColor(calibratedRed: 0.35, green: 0.2, blue: 0.27, alpha: 1), glass: false),
    BubbleStyle(id: "classic", name: "Classic Purple", material: .popover,
                tint: .white,
                border: NSColor(calibratedRed: 0.49, green: 0.30, blue: 1.0, alpha: 1),
                text: .black, glass: false),
]

final class BubbleWindow: NSPanel {
    private let label = NSTextField(wrappingLabelWithString: "")
    private let effect = NSVisualEffectView()
    private let tintView = NSView()
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 200, height: 58),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        level = .floating
        hasShadow = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        ignoresMouseEvents = true
        effect.frame = NSRect(x: 0, y: 0, width: 200, height: 58)
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 20
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1.5
        tintView.frame = effect.bounds
        tintView.wantsLayer = true
        label.frame = NSRect(x: 12, y: 8, width: 176, height: 42)
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.alignment = .center
        effect.addSubview(tintView)
        effect.addSubview(label)
        contentView = effect
        apply(styleId: UserDefaults.standard.string(forKey: "bubbleStyle") ?? "liquidLight")
    }
    func apply(styleId: String) {
        let style = bubbleStyles.first { $0.id == styleId } ?? bubbleStyles[0]
        effect.material = style.material
        effect.layer?.borderColor = style.border.cgColor
        tintView.layer?.backgroundColor = style.tint.cgColor
        label.textColor = style.text
    }
    func show(_ text: String, above pet: NSRect) {
        if !text.isEmpty { label.stringValue = text }
        var x = pet.midX - 100
        if let screen = NSScreen.main {
            x = min(max(x, screen.visibleFrame.minX + 4), screen.visibleFrame.maxX - 204)
        }
        setFrameOrigin(NSPoint(x: x, y: pet.maxY - 6))
        orderFrontRegardless()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: NSPanel!
    private var view: PetView!
    private var bubble = BubbleWindow()
    private var statusItem: NSStatusItem!
    private let sprites = SpriteStore()
    private var timer: Timer?
    private var state: PetState = .idle
    private var stateUntil = Date().addingTimeInterval(3)
    private var bubbleUntil = Date.distantPast
    private var velocity = NSPoint.zero
    private var direction: CGFloat = 1
    private var frameTick = 0
    private var dragOffset = NSPoint.zero
    private var lastDragPoint = NSPoint.zero
    private var lastDragTime = Date()
    private var size: CGFloat = 130
    private var waterTimer: Timer?
    private var postureTimer: Timer?
    private var waterIndex = 0
    private var postureIndex = 0
    private var pendingReminder: String?
    private var petMenuItems: [String: NSMenuItem] = [:]
    private var bubbleMenuItems: [String: NSMenuItem] = [:]
    private var waterMenuItem: NSMenuItem?
    private var postureMenuItem: NSMenuItem?
    private var stretchMenuItem: NSMenuItem?
    private var eyeMenuItem: NSMenuItem?
    private var voiceMenuItem: NSMenuItem?
    private var hideMenuItem: NSMenuItem?
    private var stretchTimer: Timer?
    private var eyeTimer: Timer?
    private var clockTimer: Timer?
    private var stretchIndex = 0
    private var eyeIndex = 0
    private var focusUntil: Date?
    private var wasIdle = false
    private var batteryLowWarned = false
    private var batteryFullWarned = false
    private var lastLunchDay = ""
    private var lastChaiDay = ""
    private let speech = AVSpeechSynthesizer()
    private var isHiddenPet = false
    private var lastSpriteKey = ""

    // 16 selectable pet skins, har ek ka shape alag (menu: Pet chuno)
    private let petTypes: [(id: String, name: String, gender: String)] = [
        ("shubh", "Shubh ❤️", "male"), ("capboy", "Cap Boy 🧢", "male"),
        ("coolboy", "Cool Boy 🕶️", "male"), ("bear", "Bear 🐻", "male"),
        ("robot", "Robot 🤖", "male"),
        ("pony", "Ponytail Girl 🎀", "female"), ("twin", "Twin Girl 💜", "female"),
        ("catgirl", "Cat Girl 🐱", "female"), ("bunny", "Bunny Girl 🐰", "female"),
        ("star", "Star Girl ⭐", "female"),
        ("panda", "Panda 🐼", "neutral"), ("frog", "Frog 🐸", "neutral"),
        ("penguin", "Penguin 🐧", "neutral"), ("ghost", "Ghost 👻", "neutral"),
        ("mushroom", "Mushroom 🍄", "neutral"), ("fox", "Fox 🦊", "neutral"),
        ("sprout", "Sprout 🌱", "neutral"), ("monster", "Monster 🎧", "male"),
        ("hoodie", "Hoodie 🧥", "male"), ("cloud", "Cloud ☁️", "female"),
        ("bot", "Bot 🤖", "neutral"), ("catbot", "Cat Bot 🐱", "female"),
        ("mintbot", "Mint Bot 💚", "neutral"), ("astro", "Astro 🚀", "male"),
        ("ginger", "Ginger 🐱", "female"), ("puppy", "Puppy 🐶", "male"),
        ("bunnypet", "Bunny 🐰", "female"), ("redpanda", "Red Panda 🐼", "neutral"),
        ("mango", "Mango 🐱", "male"), ("biscuit", "Biscuit 🐶", "male"),
        ("pebble", "Pebble 🐰", "neutral"), ("snow", "Snow 🐱", "female"),
        ("chiku", "Chiku 🐶", "male"), ("oreo", "Oreo 🐱", "male"),
        ("mochi", "Mochi 🐹", "female"), ("coco", "Coco 🐩", "female"),
        ("bruno", "Bruno 🐶", "male"), ("misty", "Misty 🐱", "female"),
        ("kiwi", "Kiwi 🐦", "female"), ("maple", "Maple 🦔", "neutral")
    ]
    private var petGender: String {
        petTypes.first(where: { $0.id == selectedPet })?.gender ?? "neutral"
    }
    private var selectedPet: String {
        get { UserDefaults.standard.string(forKey: "selectedPet") ?? "shubh" }
        set { UserDefaults.standard.set(newValue, forKey: "selectedPet") }
    }
    private var petName: String {
        get { UserDefaults.standard.string(forKey: "petName") ?? "Golu" }
        set { UserDefaults.standard.set(newValue, forKey: "petName") }
    }
    private var waterOn: Bool {
        get { UserDefaults.standard.object(forKey: "waterReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "waterReminder") }
    }
    private var postureOn: Bool {
        get { UserDefaults.standard.object(forKey: "postureReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "postureReminder") }
    }
    private var stretchOn: Bool {
        get { UserDefaults.standard.object(forKey: "stretchReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "stretchReminder") }
    }
    private var eyeOn: Bool {
        get { UserDefaults.standard.object(forKey: "eyeReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "eyeReminder") }
    }
    private var voiceOn: Bool {
        get { UserDefaults.standard.object(forKey: "voiceOn") as? Bool ?? false }
        set { UserDefaults.standard.set(newValue, forKey: "voiceOn") }
    }
    private var petAlpha: Double {
        get { UserDefaults.standard.object(forKey: "petAlpha") as? Double ?? 1.0 }
        set { UserDefaults.standard.set(newValue, forKey: "petAlpha") }
    }
    private var waterPhrases: [String] {
        if petGender == "female" {
            return ["Paani pi lo, main kab se bol rahi hu 💧", "Ek glass paani pi lo na 🥛",
                    "Drink water, Shubh 💧", "Paani piya kya? Sach batao 👀",
                    "Hydration check! Abhi paani piyo 💧", "Main dekh rahi hu, paani nahi piya tumne 👀"]
        }
        return ["Paani pi le bhai 💧", "Drink water, Shubh 💧",
                "Ek glass paani, phir kaam 🥛", "Hydration check, bhai 💧",
                "Paani piya kya? Sach batao 👀", "Water break! Abhi ke abhi 💧"]
    }
    private var posturePhrases: [String] {
        if petGender == "female" {
            return ["Kamar seedhi kar lo, main bol rahi hu 🪑", "Seedha baitho na, peeth dard degi 😖",
                    "Sit straight, Shubh 📐", "Posture check! Seedha baitho 🪑",
                    "Tedha baithe ho tum, seedha ho jao 👀", "Main dekh rahi hu, kamar tedhi hai 👀"]
        }
        return ["Kamar seedhi kar le bhai 🪑", "Seedha baith ja bhai 🙏",
                "Sit straight, bhai 🪑", "Peeth dard degi, seedha baith 😖",
                "Posture check! Straight baitho 📐", "Tedha baitha hai tu, seedha ho ja 👀"]
    }
    private var stretchPhrases: [String] {
        if petGender == "female" {
            return ["Uth ke 2 minute chal lo, main bol rahi hu 🚶", "Stretch kar lo, body thank you bolegi 🙆",
                    "Ek ghanta ho gaya, utho ab 🚶"]
        }
        return ["Uth ke 2 minute chal le bhai 🚶", "Stretch kar le, body thank you bolegi 🙆",
                "Ek ghanta ho gaya bhai, uth ab 🚶"]
    }
    private var eyePhrases: [String] {
        if petGender == "female" {
            return ["20 second door dekho, aankhein bachao 👀", "Screen se nazar hatao thodi der 🌿",
                    "Aankhein thak gayi hongi, door dekho 👀"]
        }
        return ["20 second door dekh le bhai 👀", "Screen se nazar hata thodi der 🌿",
                "Aankhein thak gayi hongi bhai, door dekh 👀"]
    }

    private let phrases = [
        "Kaam karo, Shubh! 💪", "Paani piya? 💧", "Badtameezi! 😤",
        "Ek aur edit, bas ek! 🎬", "13M views, yaad hai? 👀",
        "Hook strong rakho! 🪝", "Break bhi zaroori hai ☕",
        "Adstra mode ON 🚀", "Phone side me rakho 📱", "Main yahi hu, bhai 🤝"
    ]
    private let clickPhrases = ["Arre! 😳", "Badtameezi! 😤", "Chhodo mujhe! 🙈", "Dance karu? 🕺"]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // no Dock icon
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)
        panel = NSPanel(contentRect: NSRect(x: screen.midX, y: screen.minY, width: size, height: size),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        view = PetView(frame: NSRect(x: 0, y: 0, width: size, height: size))
        view.imageScaling = .scaleProportionallyUpOrDown
        view.image = sprites.image("idle")
        panel.contentView = view
        panel.alphaValue = CGFloat(petAlpha)
        panel.orderFrontRegardless()
        wireMouse()
        setupMenu()
        say(timeGreeting())
        startReminders()
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            self?.checkForUpdates(manual: false)
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func wireMouse() {
        view.onMouseDown = { [weak self] _ in
            self?.bubble.orderOut(nil) // reminder tag hides as soon as you touch/move the pet
            self?.bubbleUntil = Date.distantPast
            guard let self else { return }
            let mouse = NSEvent.mouseLocation
            self.dragOffset = NSPoint(x: mouse.x - self.panel.frame.minX,
                                      y: mouse.y - self.panel.frame.minY)
            self.lastDragPoint = mouse
            self.lastDragTime = Date()
            self.velocity = .zero
            self.state = .dragged
            self.setSprite("fall")
        }
        view.onMouseDragged = { [weak self] _ in
            guard let self else { return }
            let mouse = NSEvent.mouseLocation
            let now = Date()
            let dt = max(now.timeIntervalSince(self.lastDragTime), 0.001)
            self.velocity = NSPoint(x: (mouse.x - self.lastDragPoint.x) / CGFloat(dt) / 30,
                                    y: (mouse.y - self.lastDragPoint.y) / CGFloat(dt) / 30)
            self.lastDragPoint = mouse
            self.lastDragTime = now
            self.panel.setFrameOrigin(NSPoint(x: mouse.x - self.dragOffset.x,
                                              y: mouse.y - self.dragOffset.y))
        }
        view.onMouseUp = { [weak self] _ in
            guard let self else { return }
            if abs(self.velocity.x) < 0.6 && abs(self.velocity.y) < 0.6 {
                // plain click: react (and acknowledge a reminder if one is showing)
                self.state = .dance
                self.stateUntil = Date().addingTimeInterval(2.2)
                if self.pendingReminder == "water" {
                    let count = self.addWaterStreak()
                    self.say(self.petGender == "female"
                        ? "Pi liya? Good! Aaj \(count) baar paani piya 💧✅"
                        : "Pi liya? Good bhai! Aaj \(count) baar paani piya 💧✅", seconds: 5)
                } else if self.pendingReminder == "posture" {
                    self.say(self.petGender == "female" ? "Seedha baith gaye? Good 🪑✅" : "Seedha baith gaya? Good bhai 🪑✅")
                } else {
                    self.say(self.clickPhrases.randomElement() ?? "Arre!")
                }
                self.pendingReminder = nil
            } else {
                self.state = .falling // thrown: gravity takes over
            }
        }
    }

    private func setupMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.title = "🐾"
        let menu = NSMenu()
        menu.addItem(withTitle: "Talk to Pet", action: #selector(talk), keyEquivalent: "")
        menu.addItem(withTitle: "Dance 🕺", action: #selector(dance), keyEquivalent: "")
        menu.addItem(withTitle: "Sleep / Wake Up", action: #selector(toggleSleep), keyEquivalent: "")
        menu.addItem(.separator())
        let petItem = NSMenuItem(title: "Choose Pet 🐾", action: nil, keyEquivalent: "")
        let petMenu = NSMenu()
        for pet in petTypes {
            let item = NSMenuItem(title: pet.name, action: #selector(selectPet(_:)), keyEquivalent: "")
            item.representedObject = pet.id
            item.target = self
            item.state = pet.id == selectedPet ? .on : .off
            petMenu.addItem(item)
            petMenuItems[pet.id] = item
        }
        petItem.submenu = petMenu
        menu.addItem(petItem)
        let bubbleItem = NSMenuItem(title: "Bubble Style 💬", action: nil, keyEquivalent: "")
        let bubbleMenu = NSMenu()
        let currentStyle = UserDefaults.standard.string(forKey: "bubbleStyle") ?? "liquidLight"
        for style in bubbleStyles {
            let item = NSMenuItem(title: style.name, action: #selector(selectBubbleStyle(_:)), keyEquivalent: "")
            item.representedObject = style.id
            item.target = self
            item.state = style.id == currentStyle ? .on : .off
            bubbleMenu.addItem(item)
            bubbleMenuItems[style.id] = item
        }
        bubbleItem.submenu = bubbleMenu
        menu.addItem(bubbleItem)
        menu.addItem(.separator())
        waterMenuItem = NSMenuItem(title: "Water Reminder 💧", action: #selector(toggleWater), keyEquivalent: "")
        waterMenuItem?.state = waterOn ? .on : .off
        if let waterMenuItem { menu.addItem(waterMenuItem) }
        postureMenuItem = NSMenuItem(title: "Posture Reminder 🪑", action: #selector(togglePosture), keyEquivalent: "")
        postureMenuItem?.state = postureOn ? .on : .off
        if let postureMenuItem { menu.addItem(postureMenuItem) }
        stretchMenuItem = NSMenuItem(title: "Stretch Reminder 🚶", action: #selector(toggleStretch), keyEquivalent: "")
        stretchMenuItem?.state = stretchOn ? .on : .off
        if let stretchMenuItem { menu.addItem(stretchMenuItem) }
        eyeMenuItem = NSMenuItem(title: "Eye Rest Reminder 👀", action: #selector(toggleEye), keyEquivalent: "")
        eyeMenuItem?.state = eyeOn ? .on : .off
        if let eyeMenuItem { menu.addItem(eyeMenuItem) }
        menu.addItem(withTitle: "Remind Water Now 💧", action: #selector(remindWaterNow), keyEquivalent: "")
        menu.addItem(withTitle: "Remind Posture Now 🪑", action: #selector(remindPostureNow), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Focus Timer 25 min 🎯", action: #selector(startFocus), keyEquivalent: "")
        menu.addItem(withTitle: "Stop Focus", action: #selector(stopFocus), keyEquivalent: "")
        voiceMenuItem = NSMenuItem(title: "Voice On / Off 🔊", action: #selector(toggleVoice), keyEquivalent: "")
        voiceMenuItem?.state = voiceOn ? .on : .off
        if let voiceMenuItem { menu.addItem(voiceMenuItem) }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Rename Pet ✏️", action: #selector(renamePet), keyEquivalent: "")
        menu.addItem(withTitle: "Check for Updates ⬆️", action: #selector(checkUpdateMenu), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Size: Small", action: #selector(sizeSmall), keyEquivalent: "")
        menu.addItem(withTitle: "Size: Large", action: #selector(sizeLarge), keyEquivalent: "")
        let alphaItem = NSMenuItem(title: "Transparency", action: nil, keyEquivalent: "")
        let alphaMenu = NSMenu()
        for (label, value) in [("100%", 1.0), ("80%", 0.8), ("60%", 0.6)] {
            let item = NSMenuItem(title: label, action: #selector(setAlpha(_:)), keyEquivalent: "")
            item.representedObject = value
            item.target = self
            alphaMenu.addItem(item)
        }
        alphaItem.submenu = alphaMenu
        menu.addItem(alphaItem)
        hideMenuItem = NSMenuItem(title: "Hide Pet 🙈", action: #selector(toggleHide), keyEquivalent: "")
        if let hideMenuItem { menu.addItem(hideMenuItem) }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit GoluPet", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
    }

    @objc private func selectBubbleStyle(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        UserDefaults.standard.set(id, forKey: "bubbleStyle")
        bubble.apply(styleId: id)
        for (key, item) in bubbleMenuItems { item.state = key == id ? .on : .off }
        say("Style badal gaya! Kaisa laga? 💬", seconds: 4)
    }
    @objc private func talk() { say(phrases.randomElement() ?? "Hello!") }
    @objc private func dance() { state = .dance; stateUntil = Date().addingTimeInterval(4) }
    @objc private func toggleSleep() {
        if state == .sleep { state = .idle; say("Jaag gaya! ☀️") }
        else { state = .sleep; stateUntil = Date().addingTimeInterval(60) }
    }
    @objc private func sizeSmall() { resize(95) }
    @objc private func sizeLarge() { resize(170) }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func selectPet(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        selectedPet = id
        for (petId, item) in petMenuItems { item.state = petId == id ? .on : .off }
        state = .dance
        stateUntil = Date().addingTimeInterval(2.5)
        setSprite("dance")
        let name = petTypes.first(where: { $0.id == id })?.name ?? "Golu"
        say("Main hu \(name) 👋", seconds: 3.5)
    }
    @objc private func toggleWater() {
        waterOn.toggle()
        waterMenuItem?.state = waterOn ? .on : .off
        say(waterOn ? "Paani reminder ON 💧" : "Paani reminder OFF")
    }
    @objc private func togglePosture() {
        postureOn.toggle()
        postureMenuItem?.state = postureOn ? .on : .off
        say(postureOn ? "Posture reminder ON 🪑" : "Posture reminder OFF")
    }
    @objc private func toggleStretch() {
        stretchOn.toggle()
        stretchMenuItem?.state = stretchOn ? .on : .off
        say(stretchOn ? "Stretch reminder ON 🚶" : "Stretch reminder OFF")
    }
    @objc private func toggleEye() {
        eyeOn.toggle()
        eyeMenuItem?.state = eyeOn ? .on : .off
        say(eyeOn ? "Eye rest reminder ON 👀" : "Eye rest reminder OFF")
    }
    @objc private func toggleVoice() {
        voiceOn.toggle()
        voiceMenuItem?.state = voiceOn ? .on : .off
        say(voiceOn ? (petGender == "female" ? "Ab main awaaz me bhi bolungi 🔊" : "Ab main awaaz me bhi bolunga 🔊") : "Awaaz band, sirf bubble 🤫", seconds: 5)
    }
    @objc private func startFocus() {
        focusUntil = Date().addingTimeInterval(25 * 60)
        state = .sit
        stateUntil = Date().addingTimeInterval(25 * 60)
        say(petGender == "female" ? "Focus shuru! 25 minute main chup baithungi 🎯" : "Focus shuru bhai! 25 minute main chup baithunga 🎯", seconds: 6)
    }
    @objc private func stopFocus() {
        focusUntil = nil
        state = .idle
        say("Focus band kar diya")
    }
    @objc private func setAlpha(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? Double else { return }
        petAlpha = value
        panel.alphaValue = CGFloat(value)
    }
    @objc private func toggleHide() {
        isHiddenPet.toggle()
        if isHiddenPet {
            bubble.orderOut(nil)
            panel.orderOut(nil)
            hideMenuItem?.title = "Show Pet 👀"
        } else {
            panel.orderFrontRegardless()
            hideMenuItem?.title = "Hide Pet 🙈"
            say("Main wapas aa gaya 👋")
        }
    }
    @objc private func remindWaterNow() { remindWater() }
    @objc private func remindPostureNow() { remindPosture() }
    @objc private func checkUpdateMenu() { checkForUpdates(manual: true) }
    @objc private func renamePet() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "What should we name your pet?"
        alert.informativeText = "Your pet will introduce itself with this name."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24))
        field.stringValue = petName
        field.placeholderString = "Golu"
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn {
            let name = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty {
                petName = name
                state = .dance
                stateUntil = Date().addingTimeInterval(2.5)
                say("Ab main hu \(petName) 👋", seconds: 4)
            }
        }
    }

    private func startReminders() {
        // Paani har 25 minute, posture har 15 minute. Pehla reminder jaldi,
        // taaki Shubh ko install ke baad hi dikh jaye ki feature kaam kar raha hai.
        postureTimer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { [weak self] _ in
            self?.remindPosture()
        }
        waterTimer = Timer.scheduledTimer(withTimeInterval: 25 * 60, repeats: true) { [weak self] _ in
            self?.remindWater()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 7 * 60) { [weak self] in self?.remindPosture() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 12 * 60) { [weak self] in self?.remindWater() }
        stretchTimer = Timer.scheduledTimer(withTimeInterval: 60 * 60, repeats: true) { [weak self] _ in
            self?.remindStretch()
        }
        eyeTimer = Timer.scheduledTimer(withTimeInterval: 20 * 60, repeats: true) { [weak self] _ in
            self?.remindEye()
        }
        clockTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.clockTick()
        }
    }
    private var inFocus: Bool {
        if let focusUntil, focusUntil > Date() { return true }
        return false
    }
    private func remindStretch() {
        guard stretchOn, !inFocus else { return }
        pendingReminder = "stretch"
        state = .dance
        stateUntil = Date().addingTimeInterval(3)
        say(stretchPhrases[stretchIndex % stretchPhrases.count], seconds: 8)
        stretchIndex += 1
    }
    private func remindEye() {
        guard eyeOn, !inFocus else { return }
        pendingReminder = "eye"
        say(eyePhrases[eyeIndex % eyePhrases.count], seconds: 8)
        eyeIndex += 1
    }
    private func clockTick() {
        let now = Date()
        let cal = Calendar.current
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let today = fmt.string(from: now)
        if hour == 13, minute < 5, lastLunchDay != today, !inFocus {
            lastLunchDay = today
            say(petGender == "female" ? "Lunch ka time ho gaya, khana kha lo 🍱" : "Lunch ka time ho gaya bhai, khana kha le 🍱", seconds: 10)
        }
        if hour == 17, minute < 5, lastChaiDay != today, !inFocus {
            lastChaiDay = today
            say(petGender == "female" ? "Chai pi lo, break bhi ho jayega ☕" : "Chai pi le bhai, break bhi ho jayega ☕", seconds: 10)
        }
        if let focusUntil, focusUntil <= now {
            self.focusUntil = nil
            state = .dance
            stateUntil = Date().addingTimeInterval(4)
            say(petGender == "female" ? "Focus khatam! Break le lo, main bol rahi hu 🎉" : "Focus khatam bhai! Break le le 🎉", seconds: 10)
        }
        checkIdle()
        checkBattery()
    }
    private func checkIdle() {
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState,
            eventType: CGEventType(rawValue: UInt32.max)!)
        if idle > 180, !wasIdle {
            wasIdle = true
            state = .sleep
            stateUntil = Date().addingTimeInterval(3600)
        } else if idle < 5, wasIdle {
            wasIdle = false
            state = .dance
            stateUntil = Date().addingTimeInterval(2.5)
            say(petGender == "female" ? "Welcome back Shubh! Main wait kar rahi thi 👋" : "Welcome back bhai! Main wait kar raha tha 👋", seconds: 5)
        }
    }
    private func checkBattery() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for source in list {
            guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let capacity = desc[kIOPSCurrentCapacityKey as String] as? Int else { continue }
            let charging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false
            if capacity <= 20, !charging, !batteryLowWarned {
                batteryLowWarned = true
                say(petGender == "female" ? "Battery \(capacity)% hai, charger laga lo 🔋" : "Battery \(capacity)% hai bhai, charger laga le 🔋", seconds: 10)
            }
            if capacity > 30 { batteryLowWarned = false }
            if capacity >= 100, charging, !batteryFullWarned {
                batteryFullWarned = true
                say("Battery full charge ho gayi 🔋✅", seconds: 8)
            }
            if capacity < 95 { batteryFullWarned = false }
        }
    }
    private func remindWater() {
        guard waterOn, !inFocus else { return }
        pendingReminder = "water"
        state = .dance
        stateUntil = Date().addingTimeInterval(3)
        say(waterPhrases[waterIndex % waterPhrases.count], seconds: 8)
        waterIndex += 1
    }
    private func remindPosture() {
        guard postureOn, !inFocus else { return }
        pendingReminder = "posture"
        state = .dance
        stateUntil = Date().addingTimeInterval(3)
        say(posturePhrases[postureIndex % posturePhrases.count], seconds: 8)
        postureIndex += 1
    }

    // MARK: - Auto update (GitHub Releases)
    private var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }
    private func isNewer(_ remote: String, than local: String) -> Bool {
        let r = remote.split(separator: ".").map { Int($0) ?? 0 }
        let l = local.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(r.count, l.count) {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }
    private func checkForUpdates(manual: Bool) {
        guard let url = URL(string: "https://api.github.com/repos/shubhco-de/golu-desktop-pet/releases/latest") else { return }
        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            guard let self, let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String else {
                if manual {
                    DispatchQueue.main.async { self?.say("Update check nahi hua, net dekho 🌐", seconds: 5) }
                }
                return
            }
            let remote = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
            var assetURL: URL?
            if let assets = json["assets"] as? [[String: Any]] {
                for asset in assets where (asset["name"] as? String) == "GoluPet-mac.zip" {
                    if let s = asset["browser_download_url"] as? String { assetURL = URL(string: s) }
                }
            }
            DispatchQueue.main.async {
                if self.isNewer(remote, than: self.currentVersion) {
                    self.say("Naya version aa gaya bhai! v\(remote) ⬆️", seconds: 8)
                    self.offerUpdate(version: remote, assetURL: assetURL)
                } else if manual {
                    self.say("Latest version hai, v\(self.currentVersion) ✅", seconds: 5)
                }
            }
        }.resume()
    }
    private func offerUpdate(version: String, assetURL: URL?) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "A new GoluPet version v\(version) is available"
        alert.informativeText = "Updating downloads the new version, replaces the old one, and relaunches GoluPet."
        alert.addButton(withTitle: "Update Now")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn, let assetURL {
            downloadAndInstall(assetURL)
        }
    }
    private func downloadAndInstall(_ assetURL: URL) {
        say("Update download ho raha hai ⬇️", seconds: 10)
        URLSession.shared.downloadTask(with: assetURL) { [weak self] fileURL, _, _ in
            guard let self, let fileURL else {
                DispatchQueue.main.async { self?.say("Download fail hua, phir try karo 🌐", seconds: 6) }
                return
            }
            let fm = FileManager.default
            let tmp = fm.temporaryDirectory.appendingPathComponent("GoluUpdate-\(UUID().uuidString)")
            do {
                try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
                let zip = tmp.appendingPathComponent("GoluPet-mac.zip")
                try fm.copyItem(at: fileURL, to: zip)
                let unzip = Process()
                unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                unzip.arguments = ["-x", "-k", zip.path, tmp.path]
                try unzip.run()
                unzip.waitUntilExit()
                let newApp = tmp.appendingPathComponent("GoluPet.app")
                guard fm.fileExists(atPath: newApp.path) else { throw NSError(domain: "Golu", code: 1) }
                let xattr = Process()
                xattr.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
                xattr.arguments = ["-dr", "com.apple.quarantine", newApp.path]
                try? xattr.run()
                xattr.waitUntilExit()
                let current = URL(fileURLWithPath: Bundle.main.bundlePath)
                let backup = tmp.appendingPathComponent("GoluPet-old.app")
                try fm.moveItem(at: current, to: backup)
                do {
                    try fm.moveItem(at: newApp, to: current)
                } catch {
                    try? fm.moveItem(at: backup, to: current)
                    throw error
                }
                DispatchQueue.main.async {
                    NSWorkspace.shared.openApplication(at: current,
                        configuration: NSWorkspace.OpenConfiguration()) { _, _ in
                        DispatchQueue.main.async { NSApp.terminate(nil) }
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.say("Update install nahi hua, GitHub se download karo 🌐", seconds: 8)
                    if let page = URL(string: "https://github.com/shubhco-de/golu-desktop-pet/releases/latest") {
                        NSWorkspace.shared.open(page)
                    }
                }
            }
        }.resume()
    }

    private func resize(_ newSize: CGFloat) {
        size = newSize
        var f = panel.frame
        f.size = NSSize(width: size, height: size)
        panel.setFrame(f, display: true)
        view.frame = NSRect(x: 0, y: 0, width: size, height: size)
    }

    private func say(_ text: String, seconds: Double = 3.2) {
        if isHiddenPet { return }
        bubble.show(text, above: panel.frame)
        bubbleUntil = Date().addingTimeInterval(seconds)
        if voiceOn { speak(text) }
    }
    private func speak(_ text: String) {
        let clean = text.unicodeScalars.filter { $0.value < 0x2000 }.map(String.init).joined()
        let utterance = AVSpeechUtterance(string: clean)
        utterance.voice = AVSpeechSynthesisVoice(language: "hi-IN")
            ?? AVSpeechSynthesisVoice(language: "en-IN")
        utterance.pitchMultiplier = petGender == "female" ? 1.15 : 0.85
        utterance.rate = 0.48
        speech.stopSpeaking(at: .immediate)
        speech.speak(utterance)
    }
    private func timeGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let female = petGender == "female"
        switch hour {
        case 5..<12: return female ? "Good morning Shubh! Main \(petName), aa gayi hu ☀️" : "Good morning Shubh! Main \(petName) aa gaya ☀️"
        case 12..<17: return "Hello Shubh! Main \(petName) 👋 Kaam shuru karein?"
        case 17..<22: return "Good evening Shubh! Main \(petName) 🌆"
        default: return female ? "Bahut raat ho gayi Shubh, so jao na 🌙 Main \(petName) bol rahi hu" : "Bahut raat ho gayi bhai, so ja 🌙 Main \(petName) bol raha hu"
        }
    }
    private func addWaterStreak() -> Int {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let today = fmt.string(from: Date())
        var count = UserDefaults.standard.integer(forKey: "waterCount")
        if UserDefaults.standard.string(forKey: "waterDay") != today { count = 0 }
        count += 1
        UserDefaults.standard.set(count, forKey: "waterCount")
        UserDefaults.standard.set(today, forKey: "waterDay")
        return count
    }

    private func setSprite(_ name: String) {
        let flipped = direction < 0 && name.hasPrefix("walk")
        let key = selectedPet + "-" + name + (flipped ? "-flip" : "")
        if key == lastSpriteKey { return }
        lastSpriteKey = key
        view.image = sprites.image(name, pet: selectedPet, flipped: flipped)
    }

    private func pickNextState() {
        let roll = Int.random(in: 0..<100)
        switch roll {
        case 0..<45:
            state = .walk
            direction = Bool.random() ? 1 : -1
            stateUntil = Date().addingTimeInterval(Double.random(in: 2.5...6))
        case 45..<65:
            state = .idle; stateUntil = Date().addingTimeInterval(Double.random(in: 2...5))
        case 65..<80:
            state = .sit; stateUntil = Date().addingTimeInterval(Double.random(in: 3...7))
        case 80..<90:
            state = .dance; stateUntil = Date().addingTimeInterval(3)
            if Bool.random() { say(phrases.randomElement() ?? "") }
        default:
            state = .sleep; stateUntil = Date().addingTimeInterval(Double.random(in: 8...20))
        }
        if Int.random(in: 0..<4) == 0 { say(phrases.randomElement() ?? "") }
    }

    private func tick() {
        frameTick += 1
        // Battery saver: still states only need a check every 3rd frame
        if (state == .idle || state == .sit || state == .sleep || state == .angry),
           frameTick % 3 != 0 { return }
        if Date() > bubbleUntil { bubble.orderOut(nil) }
        guard let screen = NSScreen.main?.visibleFrame else { return }
        var origin = panel.frame.origin
        let floorY = screen.minY

        switch state {
        case .dragged:
            return
        case .falling:
            velocity.y -= 0.9 // gravity per frame
            origin.x += velocity.x
            origin.y += velocity.y
            if origin.x < screen.minX { origin.x = screen.minX; velocity.x = abs(velocity.x) * 0.6 }
            if origin.x > screen.maxX - size { origin.x = screen.maxX - size; velocity.x = -abs(velocity.x) * 0.6 }
            if origin.y <= floorY {
                origin.y = floorY
                if abs(velocity.y) > 6 {
                    velocity.y = -velocity.y * 0.45 // bounce
                    velocity.x *= 0.7
                    setSprite("fall")
                } else {
                    velocity = .zero
                    state = .angry
                    stateUntil = Date().addingTimeInterval(2.5)
                    say("Phurr. Badtameezi! 😤")
                }
            } else {
                setSprite("fall")
            }
            panel.setFrameOrigin(origin)
        case .walk:
            origin.x += direction * 1.6
            if origin.x < screen.minX { origin.x = screen.minX; direction = 1 }
            if origin.x > screen.maxX - size { origin.x = screen.maxX - size; direction = -1 }
            origin.y = floorY
            panel.setFrameOrigin(origin)
            setSprite((frameTick / 8) % 2 == 0 ? "walk1" : "walk2")
            if Date() > stateUntil { pickNextState() }
        case .idle, .sit, .sleep, .dance, .angry:
            origin.y = floorY
            if origin != panel.frame.origin { panel.setFrameOrigin(origin) }
            switch state {
            case .idle: setSprite("idle")
            case .sit: setSprite("sit")
            case .sleep: setSprite("sleep")
            case .dance: setSprite((frameTick / 10) % 2 == 0 ? "dance" : "idle")
            case .angry: setSprite("angry")
            default: break
            }
            if Date() > stateUntil { pickNextState() }
        }
        if bubble.isVisible, frameTick % 5 == 0 { bubble.show("", above: panel.frame) }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
