import UIKit
import DivotCore

/// Dimple Kit ground for made-up holes: one smooth picture laid over the hill grid, in place of a
/// colour per grid square. Shapes follow the same rules `Hole.surface` uses (fairway = within the
/// half-width of the hole's path, green and bunkers = circles), so what you see is where the ball plays.
///
/// The look is the one picked for the kit (19 Dec 2026): mowing stripes that run along the hole,
/// sketchy grass tufts in the rough, a flat green, stippled sand, and "Soft lip" edges: no black
/// outline, a darker rim and a small soft shadow on every playable shape.
extension WorldBuilder {
    /// Worlds drawn with the kit ground so far. The rest keep the square-per-colour ground until their turn.
    nonisolated static func usesKitGround(_ H: Hole) -> Bool {
        H.shapes.isEmpty && H.theme.id == "links"
    }

    nonisolated static func kitPicture(_ H: Hole, grid: Grid, ws: [Water]) -> CGImage? {
        let th = H.theme
        let D = grid.D, Rt = grid.Rt, U = grid.U, v0 = grid.v0, v1 = grid.v1
        let ppy = min(3.5, 4096 / (v1 - v0), 3072 / (2 * U))
        let W = Int((2 * U * ppy).rounded()), Hp = Int(((v1 - v0) * ppy).rounded())
        let space = CGColorSpaceCreateDeviceRGB()
        guard W > 0, Hp > 0,
              let ctx = CGContext(data: nil, width: W, height: Hp, bitsPerComponent: 8, bytesPerRow: W * 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        func col(_ hex: String) -> CGColor { UIColor(hex: hex).cgColor }
        func rim(_ hex: String) -> CGColor { UIColor(hex: hex).mixed(with: UIColor(hex: Kit.ink), 0.16).cgColor }
        let shadow = UIColor(hex: Kit.ink).withAlphaComponent(0.28).cgColor
        // The soft shadow falls toward the tee, where the camera is, so each shape reads as a raised clay edge.
        let shadowOffset = CGSize(width: 0, height: -0.5 * ppy), shadowBlur = 1.4 * ppy

        ctx.setFillColor(col(SurfaceColor.of(th.oob, in: th)))
        ctx.fill(CGRect(x: 0, y: 0, width: W, height: Hp))
        let sx = Double(W) / (2 * U), sy = Double(Hp) / (v1 - v0)
        ctx.concatenate(CGAffineTransform(a: Rt.x * sx, b: D.x * sy, c: Rt.z * sx, d: D.z * sy, tx: U * sx, ty: -v0 * sy))
        ctx.setLineCap(.round); ctx.setLineJoin(.round)

        let fw = H.fairwayHalfWidth
        let line = CGMutablePath()
        line.addLines(between: H.path.map { CGPoint(x: $0.x, y: $0.z) })
        /// The hole's path drawn `half` yards either side: the same shape as "closer than `half` to the path".
        func band(_ half: Double, _ fill: CGColor) {
            guard half > 0 else { return }
            ctx.addPath(line); ctx.setLineWidth(2 * half); ctx.setStrokeColor(fill); ctx.strokePath()
        }
        func bandClip(_ half: Double) {
            ctx.addPath(line.copy(strokingWithWidth: 2 * half, lineCap: .round, lineJoin: .round, miterLimit: 10)); ctx.clip()
        }
        func disc(_ x: Double, _ z: Double, _ r: Double, _ fill: CGColor) {
            guard r > 0 else { return }
            ctx.setFillColor(fill); ctx.fillEllipse(in: CGRect(x: x - r, y: z - r, width: 2 * r, height: 2 * r))
        }
        var rnd = SeededRandom(seed: UInt32(truncatingIfNeeded: Int(H.cup.x * 131 + H.cup.z * 17)))
        /// Little V-shaped grass tufts, scattered on a jittered grid inside whatever is clipped.
        func tufts(_ hex: String, spacing: Double, size: Double, alpha: Double, from: Double, to: Double) {
            ctx.setStrokeColor(UIColor(hex: hex).mixed(with: UIColor(hex: Kit.ink), 0.35).withAlphaComponent(alpha).cgColor)
            ctx.setLineWidth(0.22)
            var v = v0
            while v < v1 {
                var u = -U
                while u < U {
                    let ju = u + (rnd.next() - 0.5) * spacing * 0.8, jv = v + (rnd.next() - 0.5) * spacing * 0.8
                    let d = H.closestPath(D.x * jv + Rt.x * ju, D.z * jv + Rt.z * ju).distance
                    if d >= from && d <= to {
                        let x = D.x * jv + Rt.x * ju, z = D.z * jv + Rt.z * ju, s = size * (0.75 + rnd.next() * 0.5)
                        // Drawn in the hole's frame so the tufts stand "up" toward the far end, as the camera sees them.
                        let p = { (a: Double, b: Double) in CGPoint(x: x + Rt.x * a + D.x * b, y: z + Rt.z * a + D.z * b) }
                        ctx.move(to: p(-s * 0.5, s)); ctx.addLine(to: p(0, 0)); ctx.addLine(to: p(s * 0.5, s))
                        ctx.strokePath()
                    }
                    u += spacing
                }
                v += spacing
            }
        }

        // Rough, with sketchy tufts. Scenery past it stays plain.
        band(fw + 10, col(SurfaceColor.of(th.rough, in: th)))
        ctx.saveGState(); bandClip(fw + 10)
        tufts(Kit.Course.rough, spacing: 2.4, size: 0.9, alpha: 0.55, from: fw + 5, to: fw + 10)
        ctx.restoreGState()
        // First cut, finer tufts.
        band(fw + 5, col(Kit.Course.firstCut))
        ctx.saveGState(); bandClip(fw + 5)
        tufts(Kit.Course.firstCut, spacing: 2.0, size: 0.6, alpha: 0.4, from: fw, to: fw + 5)
        ctx.restoreGState()

        // Fairway: soft shadow and rim, then stripes that run along the hole and bend with it.
        ctx.saveGState(); ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: shadow)
        band(fw, rim(Kit.Course.fairway))
        ctx.restoreGState()
        let inner = fw - 0.45
        for k in 0..<3 {
            band(inner * (1 - Double(k) / 3), col(k % 2 == 0 ? Kit.Course.fairway : Kit.Course.fairwayStripe))
        }

        // Green with its fringe: flat, no pattern.
        let gr = H.greenRadius
        ctx.saveGState(); ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: shadow)
        disc(H.cup.x, H.cup.z, gr + 3, rim(Kit.Course.fringe))
        ctx.restoreGState()
        disc(H.cup.x, H.cup.z, gr + 2.6, col(Kit.Course.fringe))
        disc(H.cup.x, H.cup.z, gr, rim(Kit.Course.green))
        disc(H.cup.x, H.cup.z, gr - 0.4, col(Kit.Course.green))

        // Bunkers: a sunken lip (darker rim and shadow on the inside), stippled sand.
        let sand = SurfaceColor.of(th.bunker ?? th.rough, in: th)
        for b in H.bunkers {
            let r = b.r - 0.3
            disc(b.x, b.z, r, rim(sand))
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: b.x - r, y: b.z - r, width: 2 * r, height: 2 * r)); ctx.clip()
            ctx.setShadow(offset: CGSize(width: 0, height: 0.4 * ppy), blur: shadowBlur, color: shadow)
            disc(b.x, b.z - 0.15, r - 0.5, col(sand))
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: b.x - r, y: b.z - r, width: 2 * r, height: 2 * r)); ctx.clip()
            let dot = UIColor(hex: sand).mixed(with: UIColor(hex: "#c99a2e"), 0.35).cgColor
            var y = b.z - r
            var row = 0
            while y < b.z + r {
                var x = b.x - r + (row % 2 == 0 ? 0 : 0.6)
                while x < b.x + r { disc(x, y, 0.12, dot); x += 1.2 }
                y += 1.0; row += 1
            }
            ctx.restoreGState()
        }

        // Ponds: the drawn water sits under the clear pond surface; a darker bank all round is the Soft lip rim.
        for w in ws {
            func poly(_ pts: [(x: Double, z: Double)]) {
                ctx.addLines(between: pts.map { CGPoint(x: $0.x, y: $0.z) }); ctx.closePath()
            }
            ctx.saveGState(); ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: shadow)
            poly(w.edge(0.9)); ctx.setFillColor(rim(Kit.Course.rough)); ctx.fillPath()
            ctx.restoreGState()
            poly(w.edge(0.2)); ctx.setFillColor(col(Kit.Course.waterDeep)); ctx.fillPath()
        }

        return ctx.makeImage()
    }
}
