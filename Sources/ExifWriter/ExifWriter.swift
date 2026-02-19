import ArgumentParser
import Foundation
import ImageIO

let appSignature = "Signed by ExifWriter v1.0"

@main
struct ExifWriter: ParsableCommand {
  @Argument(help: "The path to the input image file.")
  var input: String

  @Argument(help: "The path to save the signed image file.")
  var output: String

  private func signImage(data: Data) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let uti = CGImageSourceGetType(source)
    else { return nil }

    var metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] ?? [:]

    // 1. Get or create the EXIF dictionary
    var exif = metadata[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]

    // 2. Set the UserComment field
    exif[kCGImagePropertyExifUserComment as String] = appSignature

    // 3. Put it back into the main metadata bundle
    metadata[kCGImagePropertyExifDictionary as String] = exif

    let destinationData = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(destinationData, uti, 1, nil) else {
      return nil
    }

    CGImageDestinationAddImageFromSource(destination, source, 0, metadata as CFDictionary)

    return CGImageDestinationFinalize(destination) ? (destinationData as Data) : nil
  }

  private func hasBeenProcessed(data: Data) -> Bool {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }

    // 1. Fetch properties
    guard let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
      let exif = metadata[kCGImagePropertyExifDictionary as String] as? [String: Any]
    else {
      return false
    }

    // 2. Check for your specific signature
    if let comment = exif[kCGImagePropertyExifUserComment as String] as? String {
      return comment == appSignature
    }

    return false
  }

  func run() throws {
    let inputURL = URL(fileURLWithPath: input)
    let outputURL = URL(fileURLWithPath: output)
    let imageData = try Data(contentsOf: inputURL)
    if hasBeenProcessed(data: imageData) {
      print("This image has already been processed. Skipping.")
      return
    }
    if let signedData = signImage(data: imageData) {
      try signedData.write(to: outputURL, options: .atomic)
      print("Image signed and saved to \(outputURL.path)")
    } else {
      print("Failed to sign the image.")
    }
  }
}
