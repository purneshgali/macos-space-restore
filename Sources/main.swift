import Cocoa

// These undocumented interfaces can change between macOS versions.
@_silgen_name("CGSMainConnectionID") func connection() -> Int32
@_silgen_name("CGSCopyManagedDisplaySpaces") func displays(_ c: Int32) -> NSArray?
@_silgen_name("CGSCopySpacesForWindows") func spaces(_ c: Int32, _ mask: Int32, _ windows: NSArray)
  -> NSArray?
@_silgen_name("_AXUIElementGetWindow") func windowNumber(
  _ element: AXUIElement, _ id: UnsafeMutablePointer<UInt32>
) -> Int32
@_silgen_name("requestMove") func requestMove(_ n: UInt32, _ d: UInt64) -> Int32

struct Slot: Codable {
  let bundle: String
  let desktop: Int
  let portion: CGRect
  init(bundle: String, desktop: Int, rect: CGRect, screen: CGRect) {
    self.bundle = bundle
    self.desktop = desktop
    portion = CGRect(
      x: (rect.minX - screen.minX) / screen.width, y: (rect.minY - screen.minY) / screen.height,
      width: rect.width / screen.width, height: rect.height / screen.height)
  }
  func target(_ b: CGRect) -> CGRect {
    let x = (portion.minX * b.width).rounded()
    let y = (portion.minY * b.height).rounded()
    let w = min(b.width, max(200, (portion.maxX * b.width).rounded() - x))
    let h = min(b.height, max(150, (portion.maxY * b.height).rounded() - y))
    return CGRect(
      x: b.minX + max(0, min(x, b.width - w)), y: b.minY + max(0, min(y, b.height - h)), width: w,
      height: h)
  }
}
struct Window {
  let id: UInt32, pid: Int32, bundle: String, desktop: Int, rect: CGRect
  var key: String { "\(pid)-\(id)" }
}
struct Display: Equatable {
  let id: CGDirectDisplayID
  let builtIn: Bool
  let frame: CGRect

  init(id: CGDirectDisplayID, builtIn: Bool, frame: CGRect) {
    self.id = id
    self.builtIn = builtIn
    self.frame = frame
  }
  init?(_ screen: NSScreen) {
    guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
      as? CGDirectDisplayID else { return nil }
    self.init(id: id, builtIn: CGDisplayIsBuiltin(id) != 0, frame: screen.frame)
  }
  var name: String { builtIn ? "builtin" : "external" }
  var layoutName: String { "layout-\(name).json" }
}
struct Snapshot {
  let display: Display
  let screen: CGRect, ids: [Int], active: Int, windows: [Window]
}
struct Failure: Error, CustomStringConvertible {
  let description: String
  init(_ message: String) { description = message }
}
func scan(only bundles: Set<String>? = nil) throws -> Snapshot {
  let c = connection()
  guard NSScreen.screens.count == 1, let screen = NSScreen.screens.first,
    let display = Display(screen),
    let groups = displays(c) as? [[String: Any]], groups.count == 1, let g = groups.first
  else { throw Failure("Use a single active display. No changes made.") }
  let ids = (g["Spaces"] as? [[String: Any]] ?? []).filter { ($0["type"] as? Int) == 0 }.compactMap
  { $0["id64"] as? Int }
  guard let active = (g["Current Space"] as? [String: Any])?["id64"] as? Int,
    let index = ids.firstIndex(of: active)
  else { throw Failure("Switch to a regular desktop first.") }
  let f = screen.visibleFrame
  let bounds = CGRect(x: f.minX, y: screen.frame.maxY - f.maxY, width: f.width, height: f.height)
  var running = [Int32: String]()
  for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
    if let bundle = app.bundleIdentifier, bundles?.contains(bundle) != false {
      running[app.processIdentifier] = bundle
    }
  }
  var windows = [Window]()
  for row in CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], 0)
    as? [[String: Any]] ?? []
  {
    guard row["kCGWindowLayer"] as? Int == 0, let pid = row["kCGWindowOwnerPID"] as? Int32,
      let app = running[pid],
      let id = row["kCGWindowNumber"] as? UInt32,
      let data = row["kCGWindowBounds"] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: data),
      eligible(rect, alpha: row["kCGWindowAlpha"] as? Double ?? 1, screen: bounds),
      let list = spaces(c, 7, [id]) as? [Int], list.count == 1,
      let pos = ids.firstIndex(of: list[0])
    else { continue }
    windows.append(Window(id: id, pid: pid, bundle: app, desktop: pos + 1, rect: rect))
  }
  return Snapshot(display: display, screen: bounds, ids: ids, active: index + 1, windows: windows)
}
func eligible(_ rect: CGRect, alpha: Double, screen: CGRect) -> Bool {
  alpha > 0 && rect.height >= 150 && rect.width >= 200 && rect.intersects(screen)
}
func near(_ a: CGRect, _ b: CGRect) -> Bool {
  abs(a.minX - b.minX) <= 2 && abs(a.minY - b.minY) <= 2 && abs(a.width - b.width) <= 2
    && abs(a.height - b.height) <= 2
}
func attribute(_ e: AXUIElement, _ key: String) -> AnyObject? {
  var result: CFTypeRef?
  AXUIElementCopyAttributeValue(e, key as CFString, &result)
  return result
}
func resize(_ window: Window, _ target: CGRect, _ screen: CGRect) -> Bool {
  let ax = AXUIElementCreateApplication(window.pid)
  AXUIElementSetMessagingTimeout(ax, 0.5)
  guard
    let e = (attribute(ax, "AXWindows") as? [AXUIElement])?.first(where: {
      var n: UInt32 = 0
      return windowNumber($0, &n) == 0 && n == window.id
    }), attribute(e, "AXMinimized") as? Bool != true, attribute(e, "AXFullScreen") as? Bool != true,
    attribute(e, "AXSubrole") as? String == "AXStandardWindow"
  else { return false }
  // Some apps clamp growth at the current screen edge.
  var origin = target.origin
  _ = AXUIElementSetAttributeValue(e, "AXPosition" as CFString, AXValueCreate(.cgPoint, &origin)!)
  var size = target.size
  let set = AXUIElementSetAttributeValue(e, "AXSize" as CFString, AXValueCreate(.cgSize, &size)!)
  if let value = attribute(e, "AXSize"), CFGetTypeID(value) == AXValueGetTypeID() {
    AXValueGetValue(value as! AXValue, .cgSize, &size)
  }
  var point = CGPoint(
    x: max(screen.minX, min(target.minX, screen.maxX - size.width)),
    y: max(screen.minY, min(target.minY, screen.maxY - size.height)))
  let moved = AXUIElementSetAttributeValue(
    e, "AXPosition" as CFString, AXValueCreate(.cgPoint, &point)!)
  return moved == .success && set == .success
}

// For multiple windows, only match a unique pair on the same Space.
// Never guess which of several browser windows should move to another desktop.
func match(_ slot: Slot, _ saved: [Slot], _ current: [Window], allowMove: Bool = true) -> Window? {
  let candidates = current.filter { $0.bundle == slot.bundle }
  let same = saved.filter { $0.bundle == slot.bundle }
  if allowMove && same.count == 1 && candidates.count == 1 { return candidates.first }
  let here = candidates.filter { $0.desktop == slot.desktop }
  guard here.count == 1 && same.filter({ $0.desktop == slot.desktop }).count == 1 else {
    return nil
  }
  return here.first
}
let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
  "Library/Application Support/macOS Space Restore")
let file = dir.appendingPathComponent("layout.json")
// The original layout remains the fallback for either display type.
func loadLayout(_ url: URL, secure: Bool) throws -> [Slot] {
  let slots = try JSONDecoder().decode([Slot].self, from: privateData(url, repair: secure))
  guard !slots.isEmpty else { throw Failure("Empty layout.") }
  return slots
}
func selectLayout(_ display: Display, fallback: [Slot], secure: Bool, folder: URL = dir) throws -> [Slot] {
  let url = folder.appendingPathComponent(display.layoutName)
  do { return try loadLayout(url, secure: secure) }
  catch POSIXError.ENOENT { return fallback }
  catch { throw Failure("Cannot load \(url.lastPathComponent). No windows changed.") }
}
// Validate and read the same descriptor. Reject links and special files without blocking.
func privateHandle(_ url: URL, directory: Bool = false, repair: Bool = true) throws -> FileHandle {
  let fd = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC | (directory ? O_DIRECTORY : 0))
  if fd < 0 && errno == ENOENT { throw POSIXError(.ENOENT) }
  guard fd >= 0 else { throw Failure("Cannot open private data. Check the file and folder permissions.") }
  let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
  var info = stat()
  let mode: mode_t = directory ? 0o700 : 0o600
  guard fstat(fd, &info) == 0, info.st_uid == getuid(),
    directory || (info.st_mode & S_IFMT == S_IFREG && info.st_nlink == 1),
    info.st_mode & 0o7777 == mode || (repair && fchmod(fd, mode) == 0)
  else { throw Failure("Cannot secure private data.") }
  return handle
}

func restrictAccess(_ url: URL, directory: Bool = false) throws {
  try privateHandle(url, directory: directory).close()
}

func privateData(_ url: URL, repair: Bool) throws -> Data {
  let handle = try privateHandle(url, repair: repair)
  defer { try? handle.close() }
  return try handle.readToEnd() ?? Data()
}
// Admit windows during startup. Pending windows on unvisited Spaces stay eligible.
struct Pass {
  let deadline = Date().addingTimeInterval(120)
  var admitted = Set<String>()
  var finished = [String: String]()
  var requested = Set<String>()
  private var attempts = [String: (original: CGRect, until: Date, count: Int, next: Date, visit: Int)]()
  private var activeSpace: Int?
  private var visit = 0
  private(set) var settlingUntil = Date.distantPast
  private var frames = [String: CGRect]()
  private var retried = Set<String>()

  // A Space can be reported active before its windows are accessible. Only
  // start resizing after two matching samples on that Space.
  mutating func observe(space: Int, windows: [Window]) -> [String: CGRect] {
    if activeSpace != space {
      activeSpace = space
      frames.removeAll()
      visit += 1
      settlingUntil = Date().addingTimeInterval(5)
    }
    // A window can be missing from the first scan or leave mid-retry.
    for w in windows {
      guard let attempt = attempts[w.key], attempt.visit != visit,
        finished[w.key] == nil || finished[w.key] == "size constrained or unavailable",
        near(attempt.original, w.rect), retried.insert(w.key).inserted else { continue }
      finished[w.key] = nil
      attempts[w.key] = nil
    }
    let previous = frames
    frames = [:]
    for w in windows { frames[w.key] = w.rect }
    return previous
  }

  // AX success only acknowledges a request. Verify on a fresh screen scan.
  mutating func adjust(_ w: Window, target: CGRect, at now: Date, send: () -> Bool) -> String {
    let key = w.key
    if near(w.rect, target) {
      finished[key] = "aligned"
      return "aligned"
    }
    var attempt = attempts[key] ?? (original: w.rect, until: now.addingTimeInterval(15), count: 0, next: now, visit: visit)
    // Accept a partial move or resize, but leave a new user-selected frame alone.
    let moved = CGRect(origin: target.origin, size: attempt.original.size)
    let sized = CGRect(origin: attempt.original.origin, size: target.size)
    if ![attempt.original, moved, sized].contains(where: { near(w.rect, $0) }) {
      finished[key] = "changed after request"
    } else if attempt.count >= 6 || now > attempt.until {
      finished[key] = "size constrained or unavailable"
    }
    if let state = finished[key] { return state }
    if now < attempt.next { return "waiting to retry" }
    attempt.next = now.addingTimeInterval(Double(1 + attempt.count / 2))
    attempt.count += 1
    attempts[key] = attempt
    return send() ? "resize requested" : "resize unavailable"
  }
  mutating func admit(_ key: String, at time: Date) -> Bool {
    if time <= deadline { admitted.insert(key) }
    return admitted.contains(key)
  }
}
var pass = Pass()
func report(_ text: String) {
  if CommandLine.arguments.last == "--watch" {
    let line = "PID \(ProcessInfo.processInfo.processIdentifier) \(text)"
    let status = dir.appendingPathComponent("status.txt")
    do {
      try restrictAccess(dir, directory: true)
      try line.write(to: status, atomically: true, encoding: .utf8)
      try restrictAccess(status)
    } catch { fputs("Cannot save private status.\n", stderr) }
  } else {
    print(text)
  }
}
@discardableResult
func restore(_ fallback: [Slot], dry: Bool) throws -> Bool {
  let snapshot = try scan()
  let saved = try selectLayout(snapshot.display, fallback: fallback, secure: !dry)
  guard saved.allSatisfy({ (1...snapshot.ids.count).contains($0.desktop) }) else {
    throw Failure("A saved desktop is missing. No windows changed.")
  }
  if !dry && !AXIsProcessTrusted() {
    throw Failure("Accessibility required for Space Restore. No windows changed.")
  }
  let pinMap = resolvePins(try loadPins(), snapshot)
  var verify = !dry && enforcePins(pinMap, snapshot)
  let previous = dry ? [:] : pass.observe(space: snapshot.ids[snapshot.active - 1],
    windows: snapshot.windows.filter { $0.desktop == snapshot.active })
  let settling = !dry && Date() < pass.settlingUntil
  func outcome(_ slot: Slot) -> String {
    guard let w = pinMap.window(slot, saved: saved, current: snapshot.windows) else {
      if settling && slot.desktop == snapshot.active { verify = true }
      return "missing or ambiguous"
    }
    if !dry && !pass.admit(w.key, at: Date()) { return "opened later" }
    if !dry, let state = pass.finished[w.key] {
      if w.desktop == slot.desktop && near(w.rect, slot.target(snapshot.screen)) {
        pass.finished[w.key] = "aligned"
        return "aligned"
      }
      if state == "aligned" {
        return "changed after restore"
      }
      return state
    }
    if w.desktop != slot.desktop {
      if dry { return "would move" }
      if pinMap.boundIDs.contains(w.id) { return "pin pending" }
      guard pass.requested.insert(w.key).inserted,
        requestMove(w.id, UInt64(snapshot.ids[slot.desktop - 1])) == 1
      else { return "move pending or unavailable" }
      return "move requested"
    }
    let target = slot.target(snapshot.screen)
    if dry || snapshot.active != w.desktop {
      if near(w.rect, target) {
        return "aligned"
      }
      return dry && snapshot.active == w.desktop ? "would resize" : "visit desktop to resize"
    }
    guard let prior = previous[w.key], near(prior, w.rect) else {
      if settling || previous[w.key] == nil { verify = true }
      return "waiting for stable window"
    }
    let result = pass.adjust(w, target: target, at: Date()) {
      resize(w, target, snapshot.screen)
    }
    if pass.finished[w.key] == nil { verify = true }
    return result
  }
  var summary = [String: Int]()
  let details = dry && ProcessInfo.processInfo.environment["SPACE_RESTORE_DETAILS"] == "1"
  for slot in saved {
    let result = outcome(slot)
    summary[result, default: 0] += 1
    if details && result != "aligned" {
      let name = NSWorkspace.shared.urlForApplication(withBundleIdentifier: slot.bundle)?
        .deletingPathExtension().lastPathComponent ?? slot.bundle
      print("Desktop \(slot.desktop) · \(name) · \(result)")
    }
  }
  report(
    "Display: \(snapshot.display.name). Accessibility: \(AXIsProcessTrusted()). "
      + summary.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: ", "))
  return verify
}
func watch(_ saved: [Slot]) {
  let app = NSApplication.shared
  app.setActivationPolicy(.accessory)
  var pending: DispatchWorkItem?
  var followUp: DispatchWorkItem?
  func apply() {
    do {
      if try restore(saved, dry: false) { schedule() }
    } catch { report(String(describing: error)) }
  }
  func schedule(_ reset: Bool = false) {
    if reset {
      pass = Pass()
      // The first scan may still see a transitional display or Space.
      followUp?.cancel()
      let check = DispatchWorkItem(block: apply)
      followUp = check
      DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: check)
    }
    pending?.cancel()
    let work = DispatchWorkItem(block: apply)
    pending = work
    DispatchQueue.main.asyncAfter(deadline: .now() + (reset ? 2 : 1), execute: work)
  }
  let ws = NSWorkspace.shared.notificationCenter
  for event in [
    NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didLaunchApplicationNotification,
    NSWorkspace.didActivateApplicationNotification, NSWorkspace.didWakeNotification,
  ] {
    ws.addObserver(forName: event, object: nil, queue: .main) { _ in schedule() }
  }
  func configuration() -> [Display?] { NSScreen.screens.map(Display.init) }
  var lastDisplays = configuration()
  NotificationCenter.default.addObserver(
    forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
  ) { _ in
    let current = configuration()
    guard current != lastDisplays else { return }
    lastDisplays = current
    schedule(true)
  }
  for delay in [1, 4, 15, 45] {
    DispatchQueue.main.asyncAfter(deadline: .now() + Double(delay)) { apply() }
  }
  Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in pollPins() }
  app.run()
}
func selfTest() throws {
  let b = CGRect(x: 0, y: 30, width: 2000, height: 1200)
  let a = Slot(
    bundle: "example.test", desktop: 1, rect: CGRect(x: 0, y: 30, width: 1400, height: 1200),
    screen: b)
  let other = Slot(bundle: a.bundle, desktop: 2, rect: b, screen: b)
  let small = CGRect(x: 0, y: 40, width: 1000, height: 700)
  precondition(a.target(small) == CGRect(x: 0, y: 40, width: 700, height: 700))
  precondition(other.target(small) == small)
  let laptop = Display(id: 1, builtIn: true, frame: b)
  let monitor = Display(id: 2, builtIn: false, frame: b)
  precondition(laptop != monitor) // Same resolution, different screens.
  let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
  defer { try? FileManager.default.removeItem(at: folder) }
  let pins = folder.appendingPathComponent("pins.json")
  let original = folder.appendingPathComponent("original")
  try Data("[]".utf8).write(to: original)
  func rejectPins() {
    do { _ = try loadPins(from: pins); preconditionFailure("Unsafe pins accepted") }
    catch is Failure {} catch { preconditionFailure("Unexpected pin error") }
  }
  let fs = FileManager.default
  try fs.createSymbolicLink(at: pins, withDestinationURL: original)
  rejectPins()
  try fs.removeItem(at: original)
  rejectPins()
  try fs.removeItem(at: pins)
  try Data("[]".utf8).write(to: pins)
  try fs.setAttributes([.posixPermissions: 0o644], ofItemAtPath: pins.path)
  rejectPins()
  func width(_ display: Display) throws -> CGFloat {
    try selectLayout(display, fallback: [a], secure: true, folder: folder)[0].target(small).width
  }
  let builtinFile = folder.appendingPathComponent("layout-builtin.json")
  try JSONEncoder().encode([other]).write(to: builtinFile)
  let widths = try [width(laptop), width(monitor), width(laptop)]
  precondition(widths == [1000, 700, 1000])
  try JSONEncoder().encode([other]).write(to: folder.appendingPathComponent("layout-external.json"))
  let externalWidth = try width(monitor)
  precondition(externalWidth == 1000)
  try Data("[]".utf8).write(to: builtinFile)
  do {
    _ = try width(laptop)
    preconditionFailure("Invalid profile must not restore a different layout")
  } catch is Failure {}
  let minimum = a.target(CGRect(x: 0, y: 0, width: 220, height: 150))
  precondition(minimum.width == 200 && minimum.height == 150)
  let w = Window(id: 1, pid: 2, bundle: a.bundle, desktop: 2, rect: b)
  precondition(match(a, [a], [w])?.id == 1)
  precondition(match(a, [a, other], [w]) == nil)
  precondition(match(other, [a, other], [w])?.id == 1)
  precondition(match(other, [other], [w, w]) == nil)
  precondition(match(a, [a], []) == nil)
  let first = Window(id: 2, pid: 2, bundle: a.bundle, desktop: 1, rect: b)
  let third = Window(id: 3, pid: 2, bundle: a.bundle, desktop: 3, rect: b)
  precondition(match(a, [a, other], [first, w])?.id == first.id)
  precondition(match(other, [a, other], [first, w])?.id == w.id)
  precondition(match(a, [a], [w, third]) == nil)
  let large = Slot(bundle: a.bundle, desktop: 1, rect: b.insetBy(dx: -100, dy: -100), screen: b)
  precondition(large.target(small) == small)
  let tiny = CGRect(x: 0, y: 0, width: 100, height: 80)
  precondition(a.target(tiny) == tiny)
  precondition(eligible(minimum, alpha: 1, screen: b))
  precondition(!eligible(b, alpha: 0, screen: b))
  precondition(!eligible(b.offsetBy(dx: b.width, dy: 0), alpha: 1, screen: b))
  precondition(near(b, b.offsetBy(dx: 2, dy: -2)) && !near(b, b.offsetBy(dx: 3, dy: 0)))
  var testPass = Pass()
  let later = testPass.deadline.addingTimeInterval(1)
  precondition(testPass.admit(first.key, at: Date()))
  precondition(testPass.admit(first.key, at: later))
  precondition(!testPass.admit(third.key, at: later))
  let now = Date()
  let goal = b.insetBy(dx: 200, dy: 100)
  var requests = 0
  func adjust(_ rect: CGRect, _ seconds: Double, accepted: Bool = true) -> String {
    let window = Window(id: first.id, pid: first.pid, bundle: a.bundle, desktop: 1, rect: rect)
    return testPass.adjust(window, target: goal, at: now.addingTimeInterval(seconds)) {
      requests += 1
      return accepted
    }
  }
  precondition(adjust(b, 0) == "resize requested")
  precondition(adjust(b, 1) == "resize requested")
  precondition(adjust(goal, 2) == "aligned" && requests == 2)
  testPass = Pass()
  precondition(adjust(b, 0, accepted: false) == "resize unavailable")
  precondition(adjust(CGRect(origin: goal.origin, size: b.size), 1) == "resize requested")
  precondition(adjust(b.insetBy(dx: 10, dy: 10), 2) == "changed after request" && requests == 4)
  testPass = Pass()
  // An app can acknowledge requests while its Space is still transitioning.
  precondition(testPass.observe(space: 1, windows: [first]).isEmpty)
  precondition(testPass.observe(space: 1, windows: [first])[first.key] == b)
  for i in [0, 1, 2, 4] { precondition(adjust(b, Double(i)) == "resize requested") }
  precondition(adjust(b, 5) == "waiting to retry")
  precondition(adjust(b, 6) == "resize requested")
  precondition(adjust(goal, 7) == "aligned" && requests == 9)
  testPass = Pass()
  for i in [0, 1, 2, 4, 6, 9] { precondition(adjust(b, Double(i)) == "resize requested") }
  precondition(adjust(b, 10) == "size constrained or unavailable" && requests == 15)
  _ = testPass.observe(space: 2, windows: [])
  _ = testPass.observe(space: 1, windows: [])
  precondition(testPass.observe(space: 1, windows: [first]).isEmpty)
  precondition(testPass.finished[first.key] == nil)
  precondition(adjust(b, 30) == "resize requested")
  precondition(adjust(goal, 31) == "aligned")
  _ = testPass.observe(space: 2, windows: [])
  _ = testPass.observe(space: 1, windows: [first])
  precondition(testPass.finished[first.key] == "aligned")
  testPass = Pass()
  precondition(adjust(b, 0) == "resize requested")
  precondition(adjust(b, 16) == "size constrained or unavailable" && requests == 17)
  let manual = Window(id: first.id, pid: first.pid, bundle: a.bundle, desktop: 1, rect: goal.insetBy(dx: 8, dy: 0))
  _ = testPass.observe(space: 2, windows: [])
  _ = testPass.observe(space: 1, windows: [manual])
  precondition(testPass.finished[first.key] == "size constrained or unavailable")
  print("Display selection, scaling, matching and restore tests passed.")
}
func run() throws {
  umask(0o077)
  if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--forget-pin" {
    try editPin(remove: true, forget: CommandLine.arguments[2])
    return
  }
  guard CommandLine.arguments.count == 2 else {
    throw Failure("Use --pin, --unpin, --pins, --forget-pin ID, --preview, --capture, --capture-display, --check, --authorize, --watch or --test.")
  }
  let mode = CommandLine.arguments[1]
  switch mode {
  case "--pin", "--unpin": try editPin(remove: mode == "--unpin")
  case "--pins":
    let pins = try loadPins()
    if pins.isEmpty { print("No pinned browser windows.") }
    for pin in pins { print(pin.label) }
  case "--test": testPins(); try selfTest()
  case "--preview", "--capture", "--capture-display":
    let s = try scan()
    let slots = s.windows.map {
      Slot(bundle: $0.bundle, desktop: $0.desktop, rect: $0.rect, screen: s.screen)
    }
    guard !slots.isEmpty else { throw Failure("No eligible windows.") }
    print("\(slots.count) candidate windows across \(s.ids.count) desktops.")
    if mode == "--preview" { return }
    try FileManager.default.createDirectory(
      at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    try restrictAccess(dir, directory: true)
    let destination = mode == "--capture-display" ? dir.appendingPathComponent(s.display.layoutName) : file
    if mode == "--capture-display" { _ = try loadLayout(file, secure: false) }
    guard !FileManager.default.fileExists(atPath: destination.path) else {
      throw Failure("A layout already exists. Stop the helper and back it up before replacing it.")
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    try encoder.encode(slots).write(to: destination, options: .withoutOverwriting)
    try restrictAccess(destination)
    print("Saved \(destination.lastPathComponent).")
  case "--authorize":
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
  case "--watch", "--check":
    if mode == "--watch" {
      try restrictAccess(dir, directory: true)
      report("Waiting for first scan.")
    }
    let saved = try loadLayout(file, secure: mode == "--watch")
    if mode == "--check" { try restore(saved, dry: true) } else { watch(saved) }
  default: throw Failure("Unknown option.")
  }
}
do { try run() } catch {
  if CommandLine.arguments.last == "--watch" { report("Cannot load layout. Check the saved file.") }
  fputs("\(error)\n", stderr)
  exit(1)
}
