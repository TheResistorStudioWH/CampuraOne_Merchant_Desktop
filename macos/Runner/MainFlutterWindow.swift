import Cocoa
import FlutterMacOS

private final class VisionMenuRowButton: NSButton {
  private var hoverArea: NSTrackingArea?
  private var hovered = false

  override func updateTrackingAreas() {
    if let hoverArea { removeTrackingArea(hoverArea) }
    super.updateTrackingAreas()
    hoverArea = NSTrackingArea(
      rect: .zero,
      options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
      owner: self,
      userInfo: nil
    )
    addTrackingArea(hoverArea!)
  }

  override func mouseEntered(with event: NSEvent) {
    hovered = true
    updateHoverAppearance()
  }

  override func mouseExited(with event: NSEvent) {
    hovered = false
    updateHoverAppearance()
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    updateHoverAppearance()
  }

  private func updateHoverAppearance() {
    wantsLayer = true
    layer?.cornerRadius = 6
    layer?.backgroundColor = hovered
      ? NSColor.controlAccentColor.withAlphaComponent(0.14).cgColor
      : nil
  }
}

private func merchantWindowText(_ english: String, _ chinese: String) -> String {
  for language in Locale.preferredLanguages {
    switch Locale(identifier: language).languageCode {
    case "en": return english
    case "zh": return chinese
    default: continue
    }
  }
  return english
}

class MainFlutterWindow: NSWindow {
  private var visionStatusItem: NSStatusItem?
  private var visionMenu: NSMenu?
  private var visionChannel: FlutterMethodChannel?
  private var peopleInStore = 3
  private var onlineOrders = 2
  private var minutesPerOrder = 2.5
  private var demoWaitMinutes: Int? = 2
  private var peopleValueLabel: NSTextField?
  private var ordersValueLabel: NSTextField?
  private var minutesValueLabel: NSTextField?
  private var estimateItem: NSMenuItem?
  private var estimateNoteItem: NSMenuItem?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = NSRect(x: 0, y: 0, width: 1280, height: 800)
    contentViewController = flutterViewController
    isReleasedWhenClosed = false
    setFrame(windowFrame, display: true)
    minSize = NSSize(width: 1024, height: 700)
    center()
    RegisterGeneratedPlugins(registry: flutterViewController)
    super.awakeFromNib()
    title = merchantWindowText("Campura One Merchant", "域校屿商家")

    visionChannel = FlutterMethodChannel(
      name: "campura/vision_menu",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    visionChannel?.setMethodCallHandler { [weak self] call, result in
      guard call.method == "show" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let button = self?.visionStatusItem?.button
      result(button != nil)
      DispatchQueue.main.async { button?.performClick(nil) }
    }

    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = statusItem.button {
      if #available(macOS 11.0, *) {
        button.image = NSImage(systemSymbolName: "eye", accessibilityDescription: merchantWindowText("Vision", "视觉分析"))
      }
      button.image?.isTemplate = true
      if button.image == nil { button.title = "◉" }
      button.toolTip = merchantWindowText("Campura One Merchant · Vision", "域校屿商家 · 视觉分析")
    }
    let menu = makeVisionMenu()
    statusItem.menu = menu
    visionMenu = menu
    visionStatusItem = statusItem
  }

  private func makeVisionMenu() -> NSMenu {
    let menu = NSMenu(title: merchantWindowText("Vision", "视觉分析"))
    menu.autoenablesItems = false

    let heading = NSMenuItem(title: merchantWindowText("Vision", "视觉分析"), action: nil, keyEquivalent: "")
    heading.isEnabled = false
    heading.attributedTitle = NSAttributedString(
      string: merchantWindowText("Vision", "视觉分析"),
      attributes: [.font: NSFont.systemFont(ofSize: 14, weight: .semibold)]
    )
    menu.addItem(heading)
    menu.addItem(NSMenuItem.separator())

    let status = NSMenuItem(title: merchantWindowText("Store view · Demo", "店内画面 · 演示"), action: nil, keyEquivalent: "")
    status.isEnabled = false
    menu.addItem(status)

    let cameraItem = NSMenuItem()
    cameraItem.view = makeCameraPreview()
    menu.addItem(cameraItem)
    menu.addItem(NSMenuItem.separator())

    let peopleRow = makeMetricRow(title: merchantWindowText("People in store", "店内人数"), action: #selector(adjustPeople(_:)))
    peopleValueLabel = peopleRow.valueLabel
    menu.addItem(peopleRow.item)
    let ordersRow = makeMetricRow(title: merchantWindowText("Online orders", "线上单数"), action: #selector(adjustOrders(_:)))
    ordersValueLabel = ordersRow.valueLabel
    menu.addItem(ordersRow.item)
    let minutesRow = makeMetricRow(title: merchantWindowText("Time per order", "每单时间"), action: #selector(adjustMinutes(_:)))
    minutesValueLabel = minutesRow.valueLabel
    menu.addItem(minutesRow.item)
    menu.addItem(NSMenuItem.separator())

    estimateItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    estimateItem?.isEnabled = false
    menu.addItem(estimateItem!)
    let note = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    note.isEnabled = false
    estimateNoteItem = note
    menu.addItem(note)
    menu.addItem(NSMenuItem.separator())

    let reset = NSMenuItem(title: merchantWindowText("Reset data", "恢复初始数值"), action: #selector(resetVisionValues(_:)), keyEquivalent: "")
    reset.target = self
    menu.addItem(reset)
    let showMerchant = NSMenuItem(title: merchantWindowText("Show Merchant", "显示商家端"), action: #selector(showMerchantWindow(_:)), keyEquivalent: "")
    showMerchant.target = self
    menu.addItem(showMerchant)
    menu.addItem(NSMenuItem.separator())
    let quit = NSMenuItem(title: merchantWindowText("Quit Campura One Merchant", "退出域校屿商家"), action: #selector(quitApplication(_:)), keyEquivalent: "")
    quit.target = self
    menu.addItem(quit)

    refreshVisionMenu()
    return menu
  }

  private func makeCameraPreview() -> NSView {
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 460, height: 176))
    view.wantsLayer = true
    view.layer?.cornerRadius = 10
    view.layer?.masksToBounds = true
    view.layer?.backgroundColor = NSColor(calibratedRed: 0.094, green: 0.125, blue: 0.114, alpha: 1).cgColor

    let imageView = NSImageView(frame: view.bounds)
    let assetKey = FlutterDartProject.lookupKey(forAsset: "assets/demo/images/merchant-camera-students-v2.png")
    imageView.image = NSImage(contentsOf: Bundle.main.bundleURL.appendingPathComponent(assetKey))
    imageView.imageScaling = .scaleProportionallyUpOrDown
    imageView.setAccessibilityLabel(merchantWindowText("Demo store scene with three students shopping", "店内场景演示图，三位学生正在选购商品"))
    view.addSubview(imageView)

    let label = NSTextField(labelWithString: merchantWindowText("CAM 01 · Demo image", "CAM 01 · 演示画面"))
    label.frame = NSRect(x: 12, y: 145, width: 130, height: 20)
    label.font = NSFont.systemFont(ofSize: 11)
    label.textColor = .white
    label.backgroundColor = NSColor.black.withAlphaComponent(0.6)
    label.drawsBackground = true
    view.addSubview(label)
    return view
  }

  private func makeMetricRow(title: String, action: Selector) -> (item: NSMenuItem, valueLabel: NSTextField) {
    let row = NSView(frame: NSRect(x: 0, y: 0, width: 460, height: 40))
    let titleLabel = NSTextField(labelWithString: title)
    titleLabel.font = NSFont.systemFont(ofSize: 13)
    let valueLabel = NSTextField(labelWithString: "")
    valueLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
    let spacer = NSView()
    spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
    let actionLabel = NSTextField(labelWithString: merchantWindowText("Adjust…", "手动调整…"))
    actionLabel.font = NSFont.systemFont(ofSize: 13)
    actionLabel.textColor = .secondaryLabelColor
    actionLabel.setContentHuggingPriority(.required, for: .horizontal)

    let content = NSStackView(views: [titleLabel, valueLabel, spacer, actionLabel])
    content.orientation = .horizontal
    content.alignment = .centerY
    content.spacing = 8
    content.translatesAutoresizingMaskIntoConstraints = false
    row.addSubview(content)
    NSLayoutConstraint.activate([
      content.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 16),
      content.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -16),
      content.topAnchor.constraint(equalTo: row.topAnchor),
      content.bottomAnchor.constraint(equalTo: row.bottomAnchor),
    ])

    // One transparent button covers the entire row; the text is only its layout.
    let button = VisionMenuRowButton(title: "", target: self, action: action)
    button.isBordered = false
    button.toolTip = merchantWindowText("Adjust \(title)", "手动调整\(title)")
    button.setAccessibilityLabel(merchantWindowText("Adjust \(title)", "\(title)，手动调整"))
    button.translatesAutoresizingMaskIntoConstraints = false
    row.addSubview(button)
    NSLayoutConstraint.activate([
      button.leadingAnchor.constraint(equalTo: row.leadingAnchor),
      button.trailingAnchor.constraint(equalTo: row.trailingAnchor),
      button.topAnchor.constraint(equalTo: row.topAnchor),
      button.bottomAnchor.constraint(equalTo: row.bottomAnchor),
    ])

    let item = NSMenuItem()
    item.view = row
    return (item, valueLabel)
  }

  private func refreshVisionMenu() {
    let formatter = NumberFormatter()
    formatter.maximumFractionDigits = 2
    formatter.minimumFractionDigits = 0
    let minutes = formatter.string(from: NSNumber(value: minutesPerOrder)) ?? "2.5"
    peopleValueLabel?.stringValue = merchantWindowText("\(peopleInStore) people", "\(peopleInStore) 人")
    ordersValueLabel?.stringValue = merchantWindowText("\(onlineOrders) orders", "\(onlineOrders) 单")
    minutesValueLabel?.stringValue = "\(minutes) min"
    let estimate = demoWaitMinutes ?? max(1, Int((Double(onlineOrders + 1) * minutesPerOrder).rounded()))
    estimateItem?.title = merchantWindowText("Estimated wait: about \(estimate) min", "预计等待：约 \(estimate) 分钟")
    estimateNoteItem?.title = demoWaitMinutes != nil
      ? merchantWindowText("Preset demo wait. Adjust the order inputs to recalculate.", "演示预设等待时间；调整订单参数后重新试算")
      : merchantWindowText("Estimated from pending online orders and one station.", "仅按线上待处理单及单工位估算；人数不计为订单")
  }

  private func askForValue(title: String, current: String, decimal: Bool) -> String? {
    while true {
      let alert = NSAlert()
      alert.messageText = merchantWindowText("Adjust \(title)", "手动调整\(title)")
      alert.informativeText = decimal ? merchantWindowText("Enter 0.1–60 minutes with up to two decimal places.", "请输入 0.1–60 分钟，最多两位小数。") : merchantWindowText("Enter a whole number from 0 to 999.", "请输入 0–999 的整数。")
      alert.addButton(withTitle: merchantWindowText("Apply", "应用"))
      alert.addButton(withTitle: merchantWindowText("Cancel", "取消"))
      let field = NSTextField(string: current)
      field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
      alert.accessoryView = field
      guard alert.runModal() == .alertFirstButtonReturn else { return nil }
      let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
      if decimal {
        if value.range(of: "^[0-9]+(\\.[0-9]{1,2})?$", options: .regularExpression) != nil,
           let parsed = Double(value), parsed >= 0.1, parsed <= 60 {
          return value
        }
      } else if let parsed = Int(value), parsed >= 0, parsed <= 999 {
        return value
      }
      NSSound.beep()
    }
  }

  @objc private func adjustPeople(_ sender: Any?) {
    visionMenu?.cancelTracking()
    DispatchQueue.main.async {
      guard let value = self.askForValue(title: merchantWindowText("People in store", "店内人数"), current: String(self.peopleInStore), decimal: false),
            let parsed = Int(value) else { return }
      self.peopleInStore = parsed
      self.refreshVisionMenu()
    }
  }

  @objc private func adjustOrders(_ sender: Any?) {
    visionMenu?.cancelTracking()
    DispatchQueue.main.async {
      guard let value = self.askForValue(title: merchantWindowText("Online orders", "线上单数"), current: String(self.onlineOrders), decimal: false),
            let parsed = Int(value) else { return }
      self.onlineOrders = parsed
      self.demoWaitMinutes = nil
      self.refreshVisionMenu()
    }
  }

  @objc private func adjustMinutes(_ sender: Any?) {
    visionMenu?.cancelTracking()
    DispatchQueue.main.async {
      guard let value = self.askForValue(title: merchantWindowText("Time per order", "每单时间"), current: String(self.minutesPerOrder), decimal: true),
            let parsed = Double(value) else { return }
      self.minutesPerOrder = parsed
      self.demoWaitMinutes = nil
      self.refreshVisionMenu()
    }
  }

  @objc private func resetVisionValues(_ sender: Any?) {
    peopleInStore = 3
    onlineOrders = 2
    minutesPerOrder = 2.5
    demoWaitMinutes = 2
    refreshVisionMenu()
  }

  @objc private func showMerchantWindow(_ sender: Any?) {
    makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  @objc private func quitApplication(_ sender: Any?) {
    NSApp.terminate(nil)
  }
}
