import Cocoa

private let browsers = ["com.google.Chrome": "Google Chrome", "com.brave.Browser": "Brave"]
private let pinFile = dir.appendingPathComponent("pins.json")

struct Pin: Codable {
  let bundle: String, marker: String, desktop: Int
  let pid: Int32, number: UInt32, launch: Date
  var label: String { "\(browsers[bundle] ?? bundle) · \(marker) → Desktop \(desktop)" }

  func matches(_ title: String) -> Bool {
    guard let browser = browsers[bundle] else { return false }
    let base = "\(marker) - \(browser)"
    return title == marker || title == base || title.hasPrefix(base + " - ")
  }
}

// Use a private, separate file. Never append a pin to a captured layout.
func loadPins(from url: URL = pinFile) throws -> [Pin] {
  let data: Data
  do { data = try privateData(url, repair: false) }
  catch POSIXError.ENOENT { return [] }
  let pins = try JSONDecoder().decode([Pin].self, from: data)
  guard Set(pins.map(\.marker)).count == pins.count, pins.allSatisfy({
    browsers[$0.bundle] != nil && $0.desktop > 0 &&
    $0.marker.range(of: "^Space Restore [A-F0-9]{12}$", options: .regularExpression) != nil
  }) else { throw Failure("Invalid pins.json. Check the saved pins.") }
  return pins
}

private func savePins(_ pins: [Pin]) throws {
  if pins.isEmpty { try FileManager.default.removeItem(at: pinFile); return }
  try JSONEncoder().encode(pins).write(to: pinFile, options: .atomic)
}

// Only the explicit pin/unpin action sends Apple events. Never ask for tab data.
private func rename(_ w: Window, from old: String, to new: String) throws {
  guard browsers[w.bundle] != nil else { throw Failure("Unsupported browser.") }
  let bounds = [w.rect.minX, w.rect.minY, w.rect.maxX, w.rect.maxY].map { String(Int($0.rounded())) }
  let script = """
    on run argv
      tell application id "\(w.bundle)"
        if not frontmost then return "Focus the browser window and try again."
        set win to window id (id of front window)
        if mode of win is not "normal" then return "Use a regular browser window."
        if (given name of win) is not (item 1 of argv) then return "Window name differs. Use the intended window."
        if (bounds of win) is not {\(bounds.joined(separator: ", "))} then return "Window changed. Try again."
        set given name of win to (item 2 of argv)
        return "ok"
      end tell
    end run
    """
  let task = Process(), pipe = Pipe()
  task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
  task.arguments = ["-e", script, old, new]
  task.standardOutput = pipe
  task.standardError = FileHandle.nullDevice
  try task.run()
  task.waitUntilExit()
  guard task.terminationStatus == 0 else {
    throw Failure("Cannot name this window. Check browser Automation permission and try again.")
  }
  let message = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    .trimmingCharacters(in: .newlines)
  guard message == "ok" else { throw Failure(message) }
}

func editPin(remove: Bool, forget: String? = nil) throws {
  let lock = try privateHandle(dir, directory: true)
  defer { try? lock.close() }
  guard flock(lock.fileDescriptor, LOCK_EX | LOCK_NB) == 0 else {
    throw Failure("Another pin edit is in progress.")
  }
  var pins = try loadPins()
  if let token = forget {
    guard let i = pins.firstIndex(where: { $0.marker == "Space Restore " + token }) else {
      throw Failure("No pin with that ID.")
    }
    let pin = pins.remove(at: i)
    try savePins(pins)
    print("Forgot \(pin.label). Any browser window name is unchanged.")
    return
  }
  let s = try scan()
  guard let app = NSWorkspace.shared.frontmostApplication, let bundle = app.bundleIdentifier,
    browsers[bundle] != nil, let launch = app.launchDate
  else { throw Failure("Focus a Chrome or Brave window first.") }
  let ax = AXUIElementCreateApplication(app.processIdentifier)
  var id: UInt32 = 0
  guard AXIsProcessTrusted(), let value = attribute(ax, "AXFocusedWindow"), CFGetTypeID(value) == AXUIElementGetTypeID()
  else { throw Failure("Cannot read the focused window. Check Accessibility.") }
  let e = value as! AXUIElement
  guard windowNumber(e, &id) == 0, attribute(e, "AXSubrole") as? String == "AXStandardWindow",
    let w = s.windows.first(where: { $0.id == id && $0.pid == app.processIdentifier && $0.desktop == s.active }),
    let title = attribute(e, "AXTitle") as? String
  else { throw Failure("Use a regular window on one desktop.") }
  if let i = pins.firstIndex(where: { $0.bundle == bundle && $0.matches(title) }) {
    let pin = pins[i]
    if !remove { print("Already pinned: \(pin.label)"); return }
    // A matching page title alone must never authorize deleting a pin.
    try rename(w, from: pin.marker, to: "")
    pins.remove(at: i)
    do { try savePins(pins) }
    catch { throw Failure("Window name cleared but the pin remains. Use forget-pin with its ID.") }
    print("Unpinned: \(pin.label)")
    return
  }
  guard !remove else { throw Failure("This window has no matching pin.") }
  let pin = Pin(bundle: bundle, marker: "Space Restore " + UUID().uuidString.suffix(12),
    desktop: w.desktop, pid: w.pid, number: id, launch: launch)
  try rename(w, from: "", to: pin.marker)
  do {
    for _ in 0..<15 {
      if pin.matches(attribute(e, "AXTitle") as? String ?? "") {
        try savePins(pins + [pin])
        print("Pinned: \(pin.label)")
        return
      }
      usleep(50000)
    }
    throw Failure("Could not verify the window name. No pin saved.")
  } catch {
    try? rename(w, from: pin.marker, to: "")
    throw error
  }
}

struct PinMap {
  let pins: [Pin]
  let bound: [String: Window]
  let boundIDs: Set<UInt32>

  init(pins: [Pin], bound: [String: Window] = [:]) {
    self.pins = pins
    self.bound = bound
    boundIDs = Set(bound.values.map(\.id))
  }

  // A browser with pins must never lend an unrelated window to a missing pin.
  func window(_ slot: Slot, saved: [Slot], current: [Window]) -> Window? {
    let app = pins.filter { $0.bundle == slot.bundle }
    if app.isEmpty { return match(slot, saved, current) }
    let target = app.filter { $0.desktop == slot.desktop }
    if let pin = target.first {
      guard target.count == 1, let w = bound[pin.marker] else { return nil }
      return saved.filter { $0.bundle == slot.bundle && $0.desktop == slot.desktop }.count == 1 ? w : nil
    }
    return match(slot, saved, current.filter { !boundIDs.contains($0.id) }, allowMove: false)
  }
}

// A readable name supersedes any stored identity, even if the name was cleared.
private struct Tracking {
  var launch: Date
  var number: UInt32?
  var attempts = 0
  var nextMove = Date.distantPast

  mutating func resolve(_ pin: Pin, _ windows: [Window], titles: [UInt32: String],
                        active: Int, started: Date) -> Window? {
    if launch != started { self = Tracking(launch: started) }
    let matches = windows.filter { w in
      if let title = titles[w.id] { return pin.matches(title) }
      return w.desktop != active && number == w.id
    }
    let result = matches.count == 1 ? matches.first : nil
    if result?.id != number {
      self = Tracking(launch: started, number: result?.id)
    }
    return result
  }

  mutating func shouldMove(home: Bool, now: Date) -> Bool {
    if home { attempts = 0; nextMove = .distantPast; return false }
    guard now >= nextMove else { return false }
    attempts += 1
    nextMove = now.addingTimeInterval(attempts >= 3 ? 60 : 5)
    return true
  }
}

private var tracking = [String: Tracking]()

func resolvePins(_ pins: [Pin], _ s: Snapshot) -> PinMap {
  var bound = [String: Window]()
  let markers = Set(pins.map(\.marker))
  tracking = tracking.filter { markers.contains($0.key) }
  for bundle in Set(pins.map(\.bundle)) {
    let windows = s.windows.filter { $0.bundle == bundle }
    guard let pid = windows.first?.pid, windows.allSatisfy({ $0.pid == pid }),
      let launch = NSRunningApplication(processIdentifier: pid)?.launchDate else { continue }
    let ax = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(ax, 0.3)
    var titles = [UInt32: String]()
    guard let elements = attribute(ax, "AXWindows") as? [AXUIElement] else { continue }
    for e in elements {
      var n: UInt32 = 0
      if windowNumber(e, &n) == 0 { titles[n] = attribute(e, "AXTitle") as? String }
    }
    for pin in pins where pin.bundle == bundle {
      let initial = Tracking(launch: pin.launch, number: pin.pid == pid ? pin.number : nil)
      bound[pin.marker] = tracking[pin.marker, default: initial].resolve(
        pin, windows, titles: titles, active: s.active, started: launch)
    }
  }
  return PinMap(pins: pins, bound: bound)
}

@discardableResult
func enforcePins(_ map: PinMap, _ s: Snapshot) -> Bool {
  var requested = false
  for pin in map.pins {
    guard let w = map.bound[pin.marker], s.ids.indices.contains(pin.desktop - 1) else { continue }
    guard tracking[pin.marker]?.shouldMove(home: w.desktop == pin.desktop, now: Date()) == true else { continue }
    if requestMove(w.id, UInt64(s.ids[pin.desktop - 1])) == 1 { requested = true }
  }
  return requested
}

func pollPins() {
  do {
    let pins = try loadPins()
    guard !pins.isEmpty else { tracking.removeAll(); return }
    guard AXIsProcessTrusted() else { return }
    let bundles = Set(pins.map(\.bundle))
    guard bundles.contains(where: { !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty }),
      let s = try? scan(only: bundles) else { return }
    enforcePins(resolvePins(pins, s), s)
  } catch { report("Cannot read pins. Check pins.json and its permissions.") }
}

func testPins() {
  let b = CGRect(x: 0, y: 0, width: 900, height: 600)
  let bundle = "com.google.Chrome"
  let pin = Pin(bundle: bundle, marker: "Space Restore 123456ABCDEF", desktop: 2,
    pid: 10, number: 11, launch: Date())
  let slot = Slot(bundle: bundle, desktop: 2, rect: b, screen: b)
  let other = Slot(bundle: bundle, desktop: 3, rect: b, screen: b)
  let pinned = Window(id: 11, pid: 10, bundle: bundle, desktop: 3, rect: b)
  let unrelated = Window(id: 12, pid: 10, bundle: bundle, desktop: 2, rect: b)
  precondition(pin.matches(pin.marker + " - Google Chrome"))
  precondition(pin.matches(pin.marker + " - Google Chrome - Work"))
  precondition(!pin.matches(pin.marker + " - Brave"))
  var state = Tracking(launch: pin.launch, number: pinned.id)
  func resolve(_ titles: [UInt32: String], _ launch: Date) -> UInt32? {
    state.resolve(pin, [pinned, unrelated], titles: titles, active: 1, started: launch)?.id
  }
  precondition(resolve([:], pin.launch) == pinned.id)
  precondition(resolve([pinned.id: "renamed"], pin.launch) == nil)
  precondition(resolve([:], pin.launch) == nil)
  precondition(resolve([pinned.id: pin.marker, unrelated.id: pin.marker], pin.launch) == nil)
  precondition(resolve([pinned.id: pin.marker], pin.launch) == pinned.id)
  precondition(resolve([:], pin.launch.addingTimeInterval(1)) == nil)
  for seconds in [0, 5, 10] {
    precondition(state.shouldMove(home: false, now: pin.launch.addingTimeInterval(Double(seconds))))
  }
  precondition(!state.shouldMove(home: false, now: pin.launch.addingTimeInterval(15)))
  precondition(state.shouldMove(home: false, now: pin.launch.addingTimeInterval(70)))
  precondition(!pin.matches("Page " + pin.marker))
  var map = PinMap(pins: [pin])
  precondition(map.window(slot, saved: [slot], current: [unrelated]) == nil)
  map = PinMap(pins: [pin], bound: [pin.marker: pinned])
  let neighbor = Window(id: 13, pid: 10, bundle: bundle, desktop: 3, rect: b)
  precondition(map.window(other, saved: [other], current: [neighbor, pinned])?.id == neighbor.id)
  precondition(map.window(slot, saved: [slot], current: [unrelated, pinned])?.id == pinned.id)
  precondition(map.window(other, saved: [other], current: [pinned]) == nil)
  precondition(map.window(slot, saved: [slot, slot], current: [pinned]) == nil)
  precondition(PinMap(pins: []).window(slot, saved: [slot], current: [unrelated])?.id == unrelated.id)
  print("Browser pin matching tests passed.")
}
