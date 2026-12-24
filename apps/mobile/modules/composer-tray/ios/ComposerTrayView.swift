import ExpoModulesCore
import OSLog
import PhotosUI
import UniformTypeIdentifiers

@MainActor
final class TickedPhoto {
  /// The name the page gave the file, once it is attached.
  var name: String?
  var isUnticked = false
}

final class ComposerTrayView: ExpoView {
  let onMore = EventDispatcher()
  let onFailure = EventDispatcher()

  var serverURL: URL?
  var bottomInset = 0.0 { didSet { setNeedsLayout() } }
  var isOpen = false { didSet { if isOpen != oldValue { openChanged() } } }

  private static let log = Logger(subsystem: "app.getbb.mobile", category: "composer-tray")
  private static let rowHeight = 56.0
  private static let gap = 12.0

  private var strip: PHPickerViewController?
  private let row = UIStackView()
  private let tap = UIImpactFeedbackGenerator(style: .light)
  /// The photos ticked in this opening, by photo identifier.
  private var ticked: [String: TickedPhoto] = [:]

  required init(appContext: AppContext? = nil) {
    super.init(appContext: appContext)
    clipsToBounds = true
    accessibilityIdentifier = "composer-tray"
    row.distribution = .fillEqually
    row.spacing = 8
    let hasCamera = UIImagePickerController.isSourceTypeAvailable(.camera)
    row.addArrangedSubview(button("Camera", "camera", enabled: hasCamera) { $0.openCamera() })
    row.addArrangedSubview(button("Photos", "photo.on.rectangle") { $0.openLibrary() })
    row.addArrangedSubview(button("Files", "folder") { $0.openFiles() })
    row.addArrangedSubview(button("More", "ellipsis") { $0.onMore() })
    addSubview(row)
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    let width = bounds.width
    let rowY = bounds.height - bottomInset - Self.rowHeight
    row.frame = CGRect(x: 16, y: rowY, width: width - 32, height: Self.rowHeight)
    strip?.view.frame = CGRect(
      x: 0, y: Self.gap, width: width, height: max(0, rowY - 2 * Self.gap))
  }

  private func button(
    _ title: String, _ symbol: String, enabled: Bool = true,
    action: @escaping (ComposerTrayView) -> Void
  ) -> UIButton {
    var config = UIButton.Configuration.gray()
    config.title = title
    config.image = UIImage(
      systemName: symbol,
      withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium))
    config.imagePlacement = .top
    config.imagePadding = 4
    config.cornerStyle = .large
    config.baseForegroundColor = .label
    config.contentInsets = .init(top: 4, leading: 2, bottom: 4, trailing: 2)
    config.titleTextAttributesTransformer = .init {
      var text = $0
      text.font = UIFontMetrics(forTextStyle: .caption1)
        .scaledFont(for: .systemFont(ofSize: 12, weight: .medium), maximumPointSize: 16)
      return text
    }
    let button = UIButton(
      configuration: config,
      primaryAction: UIAction { [weak self] _ in
        guard let self else { return }
        tap.impactOccurred()
        action(self)
      })
    button.isEnabled = enabled
    button.accessibilityIdentifier = "composer-tray-\(title.lowercased())"
    return button
  }

  /// The picker takes about a second to load, so it is made before the first open and kept.
  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window == nil {
      strip?.willMove(toParent: nil)
      strip?.view.removeFromSuperview()
      strip?.removeFromParent()
      strip = nil
      ticked = [:]
    }
    guard window != nil, strip == nil else { return }
    strip = makeStrip()
    setNeedsLayout()
  }

  /// Each opening starts with nothing ticked; the files stay in the composer.
  private func openChanged() {
    guard !isOpen, !ticked.isEmpty else { return }
    let ids = Array(ticked.keys)
    ticked = [:]
    if #available(iOS 17, *) { strip?.deselectAssets(withIdentifiers: ids) }
  }

  /// The picker runs out of process, so it needs no photo permission.
  private func makeStrip() -> PHPickerViewController? {
    guard #available(iOS 17, *), let host = owner else { return nil }
    var config = PHPickerConfiguration(photoLibrary: .shared())
    config.filter = .images
    config.selection = .continuous
    config.selectionLimit = 0
    config.preferredAssetRepresentationMode = .current
    config.mode = .default
    config.disabledCapabilities = [.search, .stagingArea, .collectionNavigation, .selectionActions]
    config.edgesWithoutContentMargins = .all
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    host.addChild(picker)
    addSubview(picker.view)
    picker.didMove(toParent: host)
    return picker
  }

  /// A child controller's parent must be the one that owns this view.
  private var owner: UIViewController? {
    sequence(first: self as UIResponder, next: \.next).lazy
      .compactMap { $0 as? UIViewController }.first
  }

  private var presenter: UIViewController? { appContext?.utilities?.currentViewController() }

  private func openLibrary() {
    var config = PHPickerConfiguration()
    config.filter = .any(of: [.images, .videos])
    config.selectionLimit = 0
    config.preferredAssetRepresentationMode = .current
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    presenter?.present(picker, animated: true)
  }

  private func openCamera() {
    let camera = UIImagePickerController()
    camera.sourceType = .camera
    camera.delegate = self
    presenter?.present(camera, animated: true)
  }

  private func openFiles() {
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
    picker.allowsMultipleSelection = true
    picker.delegate = self
    presenter?.present(picker, animated: true)
  }

  private func attach(_ load: @escaping @Sendable () async throws -> ImageFile, photo: TickedPhoto? = nil) {
    tap.impactOccurred()
    let start = ContinuousClock.now
    Task {
      do {
        let file = try await load()
        let loaded = ContinuousClock.now
        guard let page = ComposerPage(in: window, serverURL: serverURL) else {
          throw ComposerPageError.noPage
        }
        let name = try await page.attach(file)
        let done = ContinuousClock.now
        Self.log.notice(
          "attached bytes=\(file.data.count) load_ms=\((loaded - start).ms) total_ms=\((done - start).ms)")
        photo?.name = name
        // It may have been un-ticked while it loaded.
        if photo?.isUnticked == true { await page.remove(name) }
      } catch {
        onFailure(["message": error.localizedDescription])
      }
    }
  }
}

extension Duration {
  fileprivate var ms: Int { Int(self / .milliseconds(1)) }
}

extension ComposerTrayView: PHPickerViewControllerDelegate {
  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    guard picker === strip else {
      picker.dismiss(animated: true)
      for result in results { attach(result.itemProvider.loader()) }
      return
    }
    let now = Set(results.compactMap(\.assetIdentifier))
    for id in Set(ticked.keys).subtracting(now) {
      guard let photo = ticked.removeValue(forKey: id) else { continue }
      photo.isUnticked = true
      guard let name = photo.name else { continue }
      Task { await ComposerPage(in: window, serverURL: serverURL)?.remove(name) }
    }
    for result in results {
      guard let id = result.assetIdentifier, ticked[id] == nil else { continue }
      let photo = TickedPhoto()
      ticked[id] = photo
      attach(result.itemProvider.loader(), photo: photo)
    }
  }
}

extension ComposerTrayView: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    picker.dismiss(animated: true)
    guard let image = info[.originalImage] as? UIImage else { return }
    let name = "Photo \(Date.now.formatted(.verbatim("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)).\(minute: .twoDigits).\(second: .twoDigits)", timeZone: .current, calendar: .current)))"
    attach {
      guard let data = image.jpegData(compressionQuality: 0.95) else {
        throw CocoaError(.fileReadCorruptFile)
      }
      return try ImageFile.jpeg(data, base: name)
    }
  }
}

extension ComposerTrayView: UIDocumentPickerDelegate {
  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    for url in urls {
      attach {
        let data = try Data(contentsOf: url)
        let type = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
        return ImageFile(name: url.lastPathComponent, type: type ?? "application/octet-stream", data: data)
      }
    }
  }
}

extension NSItemProvider {
  fileprivate func loader() -> @Sendable () async throws -> ImageFile {
    let name = suggestedName
    let type = hasItemConformingToTypeIdentifier(UTType.image.identifier) ? UTType.image : .item
    nonisolated(unsafe) let provider = self
    return {
      try await withCheckedThrowingContinuation { continuation in
        provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, error in
          continuation.resume(
            with: Result {
              guard let url else { throw error ?? CocoaError(.fileNoSuchFile) }
              return try ImageFile.read(url, name: name)
            })
        }
      }
    }
  }
}
