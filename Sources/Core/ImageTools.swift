// SPDX-License-Identifier: GPL-3.0-only
//
//  ImageTools.swift
//  MUNDO+
//
//  Image helpers: orientation normalisation, downscaling for memory safety and
//  producing the final square icon PNG.
//

import UIKit

enum ImageTools {

    /// Normalises orientation and shrinks large photos so they fit comfortably in memory.
    static func normalized(_ image: UIImage, maxSide: CGFloat = 2048) -> UIImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let longest = max(size.width, size.height)
        let scale = longest > maxSide ? maxSide / longest : 1
        let target = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// Renders a square icon by drawing `image` with aspect-fill and the given zoom/offset
    /// (both expressed in normalised units, matching the on-screen cropper).
    static func squareIcon(from image: UIImage,
                           zoom: CGFloat,
                           offset: CGSize,
                           outputSide: CGFloat = 1024) -> Data? {
        let side = max(outputSide, 64)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)

        let result = renderer.image { _ in
            let canvas = CGRect(x: 0, y: 0, width: side, height: side)

            // Aspect-fill base rectangle
            let iw = image.size.width
            let ih = image.size.height
            let baseScale = max(side / iw, side / ih)
            let drawW = iw * baseScale * max(zoom, 1)
            let drawH = ih * baseScale * max(zoom, 1)

            // Offsets are normalised to the canvas so cropping is resolution independent.
            let dx = (side - drawW) / 2 + offset.width * side
            let dy = (side - drawH) / 2 + offset.height * side

            // Keep at least one edge covering the canvas
            var x = dx
            var y = dy
            x = min(x, 0)
            x = max(x, side - drawW)
            y = min(y, 0)
            y = max(y, side - drawH)

            image.draw(in: CGRect(x: x, y: y, width: drawW, height: drawH))
            _ = canvas
        }
        return result.pngData()
    }

    /// Decodes image data, downsizes it and returns a ready-to-use UIImage.
    static func load(_ data: Data, maxSide: CGFloat = 2048) -> UIImage? {
        guard let image = UIImage(data: data) else { return nil }
        return normalized(image, maxSide: maxSide)
    }

    /// Small thumbnail for previews in lists.
    static func thumbnail(_ data: Data, side: CGFloat) -> UIImage? {
        guard let image = UIImage(data: data) else { return nil }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { _ in
            let iw = image.size.width, ih = image.size.height
            guard iw > 0, ih > 0 else { return }
            let scale = max(side / iw, side / ih)
            let w = iw * scale, h = ih * scale
            image.draw(in: CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h))
        }
    }
}
