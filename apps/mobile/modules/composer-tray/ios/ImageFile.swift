import ImageIO
import UIKit
import UniformTypeIdentifiers

struct ImageFile: Sendable {
  let name: String
  let type: String
  let data: Data

  // Photos are resized to the largest edge a model reads at full detail.
  // Screenshots stay untouched, because resizing blurs small text.
  static let maxPhotoEdge = 2576
  /// The page refuses anything larger.
  static let maxBytes = 35_000_000

  static func read(_ url: URL, name: String?) throws -> ImageFile {
    let original = try Data(contentsOf: url, options: .mappedIfSafe)
    let isPhoto = UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true
    guard isPhoto || original.count <= maxBytes else { throw ImageFileError.tooLarge }
    let type = UTType(filenameExtension: url.pathExtension) ?? .data
    let base = ((name ?? url.lastPathComponent) as NSString).deletingPathExtension
    if type.conforms(to: .png) || type.conforms(to: .gif) || !type.conforms(to: .image) {
      return ImageFile(
        name: "\(base).\(url.pathExtension.lowercased())",
        type: type.preferredMIMEType ?? "application/octet-stream",
        data: original
      )
    }
    return try jpeg(original, base: base)
  }

  static func jpeg(_ original: Data, base: String) throws -> ImageFile {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceShouldCacheImmediately: true,
      kCGImageSourceThumbnailMaxPixelSize: maxPhotoEdge,
    ]
    guard let source = CGImageSourceCreateWithData(original as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
      let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
    else { throw CocoaError(.fileReadCorruptFile) }
    return ImageFile(name: "\(base).jpg", type: "image/jpeg", data: data)
  }
}

enum ImageFileError: LocalizedError {
  case tooLarge
  var errorDescription: String? { "The file is larger than 35 MB." }
}
