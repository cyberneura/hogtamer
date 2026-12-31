import AppKit
import SwiftUI

/// The Hogtamer chip, the same artwork as the app icon.
///
/// Held as geometry rather than as a bundled image so the menu bar item stays
/// vector at every scale factor and the app needs no resource bundle. The body
/// and the pins are the numbers in `packaging/AppIcon.svg`; that file and this
/// one are the same drawing in two forms, so a change to one belongs in the
/// other.
///
/// The face is cut out of the body, since the menu bar has one colour. It is
/// drawn larger than in the icon: at 18pt the icon's eyes would be about two
/// points across and its mouth less than one point thick. The cheeks are left
/// out for the same reason.
struct HogtamerGlyph: Shape {
    /// Which picture of the rock to draw, 0 to `RockRate.frames - 1`, for the
    /// rocking style; nil draws the chip upright, as the icon has it.
    var rockFrame: Int? = nil

    /// The tilt of each picture, in degrees. Left, upright, right, upright:
    /// the two upright pictures are the same, which makes it read as one
    /// motion.
    private static let tilts: [Double] = [-12, 0, 12, 0]
    /// A tilted chip reaches past its upright bounding box, and the menu bar
    /// image is no larger than that box. Every picture of the rocking chip is
    /// shrunk alike, so that it does not change size as it moves.
    private static let rockingScale = 0.93

    /// The glyph in the icon's own coordinates, before it is fitted to a rect.
    private static func glyph(rockFrame: Int? = nil) -> Path {
        var pins = Path()
        for offset in [188.0, 284.0] {
            let corner = CGSize(width: 20, height: 20)
            pins.addRoundedRect(in: CGRect(x: offset, y: 100, width: 40, height: 312), cornerSize: corner)
            pins.addRoundedRect(in: CGRect(x: 100, y: offset, width: 312, height: 40), cornerSize: corner)
        }
        let body = Path(roundedRect: CGRect(x: 138, y: 138, width: 236, height: 236), cornerRadius: 56)

        var face = Path()
        for x in [202.0, 310.0] {
            face.addEllipse(in: CGRect(x: x - 23, y: 211, width: 46, height: 46))
        }
        var mouth = Path()
        mouth.move(to: CGPoint(x: 212, y: 288))
        mouth.addQuadCurve(to: CGPoint(x: 300, y: 288), control: CGPoint(x: 256, y: 340))
        face.addPath(mouth.strokedPath(StrokeStyle(lineWidth: 26, lineCap: .round)))

        let chip = pins.union(body).subtracting(face)
        guard let rockFrame else { return chip }
        let tilt = tilts[((rockFrame % tilts.count) + tilts.count) % tilts.count]
        return chip.applying(CGAffineTransform(translationX: 256, y: 256)
            .rotated(by: tilt * .pi / 180)
            .scaledBy(x: rockingScale, y: rockingScale)
            .translatedBy(x: -256, y: -256))
    }

    /// The glyph's bounding box, taken from the upright chip so that it
    /// does not shift as it rocks, measured from the glyph rather than written
    /// out beside it. Written out, it would go stale the first time one of the
    /// coordinates above moved, and the chip would sit off-centre in its frame
    /// with nothing failing to say so.
    fileprivate static let design = glyph().boundingRect

    func path(in rect: CGRect) -> Path {
        let design = Self.design
        let scale = min(rect.width / design.width, rect.height / design.height)
        let width = design.width * scale, height = design.height * scale
        let fit = CGAffineTransform(translationX: rect.midX - width / 2, y: rect.midY - height / 2)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -design.minX, y: -design.minY)
        return Self.glyph(rockFrame: rockFrame).applying(fit)
    }
}

extension HogtamerGlyph {
    /// The glyph as a menu bar image.
    ///
    /// An image rather than the `Shape` itself, because `MenuBarExtra` does not
    /// draw a bare `Shape` as its label: handed one, it produced a status item
    /// 18pt wide, which is the padding with nothing between it. The same glyph
    /// as an image gives the item its full width.
    ///
    /// A template at that, rather than a fixed fill colour: the menu bar
    /// inverts a template on its own, both for dark mode and for the moment the
    /// menu is open. The warning image cannot be a template, because a template
    /// is painted in the system's colour and being red is the whole point.
    ///
    /// Drawn into a flipped context because `Shape.path(in:)` measures down
    /// from the top and an `NSImage` measures up from the bottom; without it
    /// the chip is upside down.
    ///
    /// With `meter`, a CPU meter stands beside the glyph: a thin upright gauge
    /// to the chip's right, filled from the bottom by `level` of `steps`.
    ///
    /// The gauge is drawn even when empty, so the status item keeps one width
    /// from launch onwards; a meter that appeared with the first CPU reading
    /// would nudge every item to its left a few seconds after login.
    ///
    /// It takes the same tint as the chip. The red still means "something is
    /// running away" and is still the only colour in the item; the meter says
    /// how busy the machine is, which is a different question and is answered
    /// by shape rather than colour.
    ///
    /// With `rockFrame`, the chip is tilted as in that picture of `RockRate`; the
    /// rocking style gives it no meter, the speed being the meter.
    static func menuBarImage(
        tint: NSColor?,
        meter: (level: Int, steps: Int)? = nil,
        height: CGFloat = 18,
        rockFrame: Int? = nil
    ) -> NSImage {
        let chipWidth = (height * design.width / design.height).rounded()
        let gap: CGFloat = meter == nil ? 0 : 2
        let meterWidth: CGFloat = meter == nil ? 0 : 5
        let size = NSSize(width: chipWidth + gap + meterWidth, height: height)
        let image = NSImage(size: size, flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let colour = tint ?? .black
            context.addPath(HogtamerGlyph(rockFrame: rockFrame)
                .path(in: CGRect(x: 0, y: 0, width: chipWidth, height: height)).cgPath)
            colour.setFill()
            context.fillPath()

            if let meter {
                // Inset vertically to roughly the chip's own height, so the
                // gauge does not stand taller than the glyph beside it.
                let frame = CGRect(x: chipWidth + gap, y: 2, width: meterWidth, height: height - 4)
                colour.setStroke()
                context.setLineWidth(1)
                // Stroked half a point inside so the 1pt line lands on whole
                // pixels at 1x instead of blurring across two.
                context.addPath(CGPath(roundedRect: frame.insetBy(dx: 0.5, dy: 0.5),
                                       cornerWidth: 1.5, cornerHeight: 1.5, transform: nil))
                context.strokePath()

                let inner = frame.insetBy(dx: 1.5, dy: 1.5)
                let steps = max(1, meter.steps)
                let level = min(max(0, meter.level), steps)
                let filled = inner.height * CGFloat(level) / CGFloat(steps)
                // Flipped context: the bottom of the gauge is the largest y.
                context.fill(CGRect(x: inner.minX, y: inner.maxY - filled, width: inner.width, height: filled))
            }
            return true
        }
        image.isTemplate = tint == nil
        return image
    }
}
