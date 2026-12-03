//
//  ImageScaling.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import UIKit

enum ImageScaling {
    /// Fits the photo inside 1600 points and re-encodes it as JPEG
    static func downscaled(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, 1600 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return image.preparingThumbnail(of: size)?.jpegData(compressionQuality: 0.8)
    }

    /// Crops the photo's center to a square `side` pixels wide and re-encodes it as JPEG
    static func squareThumbnail(_ data: Data, side: CGFloat) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let length = min(image.size.width, image.size.height)
        let crop = CGRect(
            x: (image.size.width - length) / 2,
            y: (image.size.height - length) / 2,
            width: length,
            height: length
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.jpegData(withCompressionQuality: 0.8) { _ in
            // Drawing the whole image scaled and offset keeps its orientation, unlike cropping a
            // CGImage
            let scale = side / length
            image.draw(in: CGRect(
                x: -crop.minX * scale,
                y: -crop.minY * scale,
                width: image.size.width * scale,
                height: image.size.height * scale
            ))
        }
    }
}
