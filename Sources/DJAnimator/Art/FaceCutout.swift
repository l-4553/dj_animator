import CoreImage
import CoreVideo
import ImageIO
import Vision

/// Turns a normal photo (face with background) into a cut-out head: Vision separates the person from
/// the background, and the result is cropped around the largest face with room for hair and chin.
/// Images that already have a transparent background keep it and are only cropped.
enum FaceCutout {
    private static let ciContext = CIContext()

    /// Loads a photo the right way up (phone photos are often stored sideways with a rotation tag),
    /// scaled down to at most `maxSide` pixels.
    static func load(_ url: URL, maxSide: Int = 2400) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    static func cutOut(_ image: CGImage) -> CGImage {
        // Images with a transparent background keep it, but still get cropped to the face.
        let transparent = isAlreadyCutOut(image)
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up)
        let faces = VNDetectFaceLandmarksRequest()
        let mask = VNGenerateForegroundInstanceMaskRequest()
        try? handler.perform(transparent ? [faces] : [faces, mask])
        let face = faces.results?.max { $0.boundingBox.width * $0.boundingBox.height < $1.boundingBox.width * $1.boundingBox.height }

        var result = image
        var masked = transparent
        if !transparent, let observation = mask.results?.first {
            // Keep only the person the face belongs to (group photos), else everyone in the foreground.
            var instances = observation.allInstances
            if let face, let id = instance(at: CGPoint(x: face.boundingBox.midX, y: face.boundingBox.midY), in: observation), id > 0 {
                instances = IndexSet(integer: id)
            }
            if let buffer = try? observation.generateMaskedImage(ofInstances: instances, from: handler, croppedToInstancesExtent: false) {
                let ci = CIImage(cvPixelBuffer: buffer)
                if let cg = ciContext.createCGImage(ci, from: ci.extent) { result = cg; masked = true }
            }
        }
        guard let face else { return result }
        // Face box (normalized, origin bottom left) → a tight crop: room for hair above, the chin just
        // fits below, no neck or shoulders.
        let w = CGFloat(result.width), h = CGFloat(result.height)
        let b = face.boundingBox
        let fw = b.width * w, fh = b.height * h
        let faceTop = (1 - b.maxY) * h // pixels from the top
        // The chin and jaw from the face outline when Vision finds it (the box often reaches past the chin
        // down to the collar), else from the box.
        var chin = (1 - b.minY) * h, jaw = fw * 1.15
        var jawLine: [CGPoint] = [] // normalized, origin bottom left
        if let contour = face.landmarks?.faceContour, contour.pointCount > 4 {
            jawLine = contour.normalizedPoints.map { CGPoint(x: b.minX + $0.x * b.width, y: b.minY + $0.y * b.height) }
            chin = (1 - jawLine.map(\.y).min()!) * h
            jaw = (jawLine.map(\.x).max()! - jawLine.map(\.x).min()!) * w * 1.08
        }
        // The top of the head from the cut-out (tall foreheads, big hair), else a fixed margin.
        var top = faceTop - fh * 0.55
        if masked, let head = topOfHead(result, xs: (b.midX - b.width * 0.3) * w...(b.midX + b.width * 0.3) * w) {
            top = max(faceTop - fh * 1.4, min(faceTop - fh * 0.2, head - fh * 0.04))
        }
        let left = b.minX * w - fw * 0.18, right = b.maxX * w + fw * 0.18
        let bottom = chin + fh * 0.03
        let crop = CGRect(x: left, y: top, width: right - left, height: bottom - top)
            .intersection(CGRect(x: 0, y: 0, width: w, height: h)).integral
        guard crop.width > 8, crop.height > 8, let cropped = result.cropping(to: crop) else { return result }
        // Chin shape: below the middle of the face the outline follows an ellipse around the jaw, so what's
        // left of the neck and shoulders in the lower corners is cut away.
        let faceMidY = crop.maxY - ((1 - b.midY) * h) // from the crop's bottom, in pixels
        if !jawLine.isEmpty {
            // In crop pixels, origin bottom left.
            let pts = jawLine.map { CGPoint(x: $0.x * w - crop.minX, y: $0.y * h - (h - crop.maxY)) }
            return jawCut(cropped, jaw: pts)
        }
        return roundedChin(cropped, faceMidY: max(1, faceMidY), jawWidth: jaw)
    }

    /// Keeps everything down to about mouth height and, below that, only what's inside the jaw line
    /// (pushed out a little so cheeks and chin keep their edge): no collar or shoulders beside the chin,
    /// while the ears stay whole.
    private static func jawCut(_ image: CGImage, jaw: [CGPoint]) -> CGImage {
        let w = image.width, h = image.height
        guard let first = jaw.first, let last = jaw.last,
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let maskCtx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return image }
        let W = CGFloat(w), H = CGFloat(h)
        let chinY = jaw.map(\.y).min()!
        let ends = min(first.y, last.y)
        let cut = chinY + (ends - chinY) * 0.5 // about mouth height
        let cx = jaw.map(\.x).reduce(0, +) / CGFloat(jaw.count)
        let cy = (ends + chinY) / 2
        let grown = jaw.map { CGPoint(x: cx + ($0.x - cx) * 1.04, y: cy + ($0.y - cy) * 1.04) }
        maskCtx.setFillColor(gray: 1, alpha: 1)
        maskCtx.fill(CGRect(x: 0, y: cut, width: W, height: H - cut))
        let jawPath = CGMutablePath()
        jawPath.addLines(between: grown)
        jawPath.closeSubpath()
        maskCtx.addPath(jawPath)
        maskCtx.fillPath()
        guard let mask = maskCtx.makeImage() else { return image }
        ctx.clip(to: CGRect(x: 0, y: 0, width: W, height: H), mask: mask)
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: W, height: H))
        return ctx.makeImage() ?? image
    }

    /// The first row from the top (pixels) where the cut-out is solid within `xs`: the top of the head.
    private static func topOfHead(_ image: CGImage, xs: ClosedRange<CGFloat>) -> CGFloat? {
        let w = image.width, h = image.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return nil }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let px = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        let x0 = max(0, Int(xs.lowerBound)), x1 = min(w - 1, Int(xs.upperBound))
        guard x1 > x0 else { return nil }
        for row in 0..<h { // the context's memory starts at the top row
            var solid = 0
            for x in stride(from: x0, through: x1, by: 2) where px[(row * w + x) * 4 + 3] > 128 { solid += 1 }
            if solid * 2 > (x1 - x0) / 10 { return CGFloat(row) } // 10 % of the span
        }
        return nil
    }

    /// Keeps everything above `faceMidY` (pixels from the bottom) and, below it, only a half ellipse
    /// `jawWidth` wide reaching down to the bottom edge.
    private static func roundedChin(_ image: CGImage, faceMidY: CGFloat, jawWidth: CGFloat) -> CGImage {
        let w = image.width, h = image.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        let W = CGFloat(w), H = CGFloat(h)
        let mid = min(faceMidY, H)
        let jaw = min(jawWidth, W)
        let path = CGMutablePath()
        path.addRect(CGRect(x: 0, y: mid, width: W, height: H - mid))
        path.addEllipse(in: CGRect(x: (W - jaw) / 2, y: 0, width: jaw, height: mid * 2))
        ctx.addPath(path)
        ctx.clip()
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: W, height: H))
        return ctx.makeImage() ?? image
    }

    /// The mask instance (1…n, 0 = background) at a normalized point (origin bottom left).
    private static func instance(at p: CGPoint, in observation: VNInstanceMaskObservation) -> Int? {
        let buf = observation.instanceMask
        CVPixelBufferLockBaseAddress(buf, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buf, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buf) else { return nil }
        let w = CVPixelBufferGetWidth(buf), h = CVPixelBufferGetHeight(buf)
        let x = min(w - 1, max(0, Int(p.x * CGFloat(w)))), y = min(h - 1, max(0, Int((1 - p.y) * CGFloat(h))))
        let row = base.advanced(by: y * CVPixelBufferGetBytesPerRow(buf)).assumingMemoryBound(to: UInt8.self)
        return Int(row[x])
    }

    /// True if the image has an alpha channel and its corners are transparent.
    private static func isAlreadyCutOut(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: return false
        default: break
        }
        let w = image.width, h = image.height
        guard w > 2, h > 2, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return false }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let px = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        let corners = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
        return corners.filter { px[($0.1 * w + $0.0) * 4 + 3] < 30 }.count >= 2
    }
}
