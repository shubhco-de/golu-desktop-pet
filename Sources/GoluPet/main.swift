import AppKit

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

final class BubbleWindow: NSPanel {
    private let label = NSTextField(wrappingLabelWithString: "")
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 190, height: 54),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        level = .floating
        hasShadow = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        ignoresMouseEvents = true
        let bg = NSView(frame: NSRect(x: 0, y: 0, width: 190, height: 54))
        bg.wantsLayer = true
        bg.layer?.backgroundColor = NSColor.white.cgColor
        bg.layer?.cornerRadius = 14
        bg.layer?.borderWidth = 2
        bg.layer?.borderColor = NSColor(calibratedRed: 0.49, green: 0.30, blue: 1.0, alpha: 1).cgColor
        label.frame = NSRect(x: 10, y: 6, width: 170, height: 42)
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .black
        label.alignment = .center
        bg.addSubview(label)
        contentView = bg
    }
    func show(_ text: String, above pet: NSRect) {
        if !text.isEmpty { label.stringValue = text }
        var x = pet.midX - 95
        if let screen = NSScreen.main {
            x = min(max(x, screen.visibleFrame.minX + 4), screen.visibleFrame.maxX - 194)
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
    private var waterMenuItem: NSMenuItem?
    private var postureMenuItem: NSMenuItem?

    // 11 selectable pet types (menu: Pet chuno)
    private let petTypes: [(id: String, name: String)] = [
        ("classic", "Classic Golu 💜"), ("lime", "Lime Golu 💚"),
        ("red", "Red Golu ❤️"), ("blue", "Blue Golu 💙"),
        ("pink", "Pink Golu 🩷"), ("orange", "Orange Golu 🧡"),
        ("black", "Black Golu 🖤"), ("cat", "Cat Golu 🐱"),
        ("cap", "Cap Golu 🧢"), ("cool", "Cool Golu 🕶️"),
        ("party", "Party Golu 🎉")
    ]
    private var selectedPet: String {
        get { UserDefaults.standard.string(forKey: "selectedPet") ?? "classic" }
        set { UserDefaults.standard.set(newValue, forKey: "selectedPet") }
    }
    private var waterOn: Bool {
        get { UserDefaults.standard.object(forKey: "waterReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "waterReminder") }
    }
    private var postureOn: Bool {
        get { UserDefaults.standard.object(forKey: "postureReminder") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "postureReminder") }
    }
    private let waterPhrases = [
        "Paani pi le bhai 💧", "Drink water, Shubh 💧",
        "Ek glass paani, phir kaam 🥛", "Hydration check, bhai 💧",
        "Paani piya kya? Sach batao 👀", "Water break! Abhi ke abhi 💧"
    ]
    private let posturePhrases = [
        "Kamar seedhi kar le bhai 🪑", "Seedha baith ja bhai 🙏",
        "Sit straight, bhai 🪑", "Peeth dard degi, seedha baith 😖",
        "Posture check! Straight baitho 📐", "Tedha baitha hai tu, seedha ho ja 👀"
    ]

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
        panel.orderFrontRegardless()
        wireMouse()
        setupMenu()
        say("Hello Shubh! Main Golu 👋")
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
                    self.say("Pi liya? Good bhai 💧✅")
                } else if self.pendingReminder == "posture" {
                    self.say("Seedha baith gaya? Good bhai 🪑✅")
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
        menu.addItem(withTitle: "Golu se baat karo", action: #selector(talk), keyEquivalent: "")
        menu.addItem(withTitle: "Dance karo 🕺", action: #selector(dance), keyEquivalent: "")
        menu.addItem(withTitle: "So jao / Jaago", action: #selector(toggleSleep), keyEquivalent: "")
        menu.addItem(.separator())
        let petItem = NSMenuItem(title: "Pet chuno 🐾", action: nil, keyEquivalent: "")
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
        menu.addItem(.separator())
        waterMenuItem = NSMenuItem(title: "Paani reminder 💧", action: #selector(toggleWater), keyEquivalent: "")
        waterMenuItem?.state = waterOn ? .on : .off
        if let waterMenuItem { menu.addItem(waterMenuItem) }
        postureMenuItem = NSMenuItem(title: "Posture reminder 🪑", action: #selector(togglePosture), keyEquivalent: "")
        postureMenuItem?.state = postureOn ? .on : .off
        if let postureMenuItem { menu.addItem(postureMenuItem) }
        menu.addItem(withTitle: "Abhi paani yaad dilao 💧", action: #selector(remindWaterNow), keyEquivalent: "")
        menu.addItem(withTitle: "Abhi posture yaad dilao 🪑", action: #selector(remindPostureNow), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Update check karo ⬆️", action: #selector(checkUpdateMenu), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Size: Chhota", action: #selector(sizeSmall), keyEquivalent: "")
        menu.addItem(withTitle: "Size: Bada", action: #selector(sizeLarge), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Golu band karo", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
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
    @objc private func remindWaterNow() { remindWater() }
    @objc private func remindPostureNow() { remindPosture() }
    @objc private func checkUpdateMenu() { checkForUpdates(manual: true) }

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
    }
    private func remindWater() {
        guard waterOn else { return }
        pendingReminder = "water"
        state = .dance
        stateUntil = Date().addingTimeInterval(3)
        say(waterPhrases[waterIndex % waterPhrases.count], seconds: 8)
        waterIndex += 1
    }
    private func remindPosture() {
        guard postureOn else { return }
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
        alert.messageText = "Golu ka naya version v\(version) aa gaya hai"
        alert.informativeText = "Update karne par naya Golu download hoga, purana replace hoga aur Golu dobara khul jayega."
        alert.addButton(withTitle: "Update karo")
        alert.addButton(withTitle: "Baad me")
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
        bubble.show(text, above: panel.frame)
        bubbleUntil = Date().addingTimeInterval(seconds)
    }

    private func setSprite(_ name: String) {
        view.image = sprites.image(name, pet: selectedPet, flipped: direction < 0 && (name.hasPrefix("walk")))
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
            panel.setFrameOrigin(origin)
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
        if bubble.isVisible { bubble.show("", above: panel.frame) }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
