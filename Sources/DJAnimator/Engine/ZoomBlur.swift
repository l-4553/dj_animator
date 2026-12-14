import CoreImage

/// A radial zoom blur, cropped back to the image it gets. `center` is where the streaks start, as a
/// fraction of the image (0…1 from the bottom left); `amount` is CIZoomBlur's amount for a 1920-wide
/// picture (≈ 1–3 is plenty).
final class ZoomBlur: CIFilter {
    @objc dynamic var inputImage: CIImage?
    var amount: CGFloat = 0
    var center = CGPoint(x: 0.5, y: 0.5)
    private let zoom = CIFilter(name: "CIZoomBlur")!

    override var outputImage: CIImage? {
        guard let image = inputImage else { return nil }
        guard amount > 0.05 else { return image }
        let e = image.extent
        zoom.setValue(image.clampedToExtent(), forKey: kCIInputImageKey)
        zoom.setValue(CIVector(x: e.minX + e.width * center.x, y: e.minY + e.height * center.y), forKey: kCIInputCenterKey)
        zoom.setValue(amount * e.width / 1920, forKey: "inputAmount")
        return zoom.outputImage?.cropped(to: e)
    }
}
