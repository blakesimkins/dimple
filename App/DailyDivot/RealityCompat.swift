import RealityKit
import UIKit

// RealityKit pieces that only exist from iOS 18, with stand-ins for iOS 17 (older iPads that stop at
// iPadOS 17). On iOS 18 and later every helper calls the real thing, so iPhones look exactly as before.

extension MeshResource {
    /// An upright cylinder centred on the origin (like `generateCylinder`, which is iOS 18+).
    static func cylinderMesh(height: Float, radius: Float) -> MeshResource {
        if #available(iOS 18.0, *) { return .generateCylinder(height: height, radius: radius) }
        return lathe(height: height, bottom: radius, top: radius)
    }

    /// An upright cone, point up, centred on the origin (like `generateCone`, which is iOS 18+).
    static func coneMesh(height: Float, radius: Float) -> MeshResource {
        if #available(iOS 18.0, *) { return .generateCone(height: height, radius: radius) }
        return lathe(height: height, bottom: radius, top: 0)
    }

    /// A round solid from y = -h/2 (radius `bottom`) to y = +h/2 (radius `top`), with flat caps.
    private static func lathe(height h: Float, bottom rb: Float, top rt: Float, slices n: Int = 32) -> MeshResource {
        var pos: [SIMD3<Float>] = [], nor: [SIMD3<Float>] = [], uv: [SIMD2<Float>] = [], idx: [UInt32] = []
        let y0 = -h / 2, y1 = h / 2
        let slope = (rb - rt) / max(h, 1e-6)   // side normals lean up on a cone
        // Sides: two rings with a seam column repeated for the texture wrap.
        for i in 0...n {
            let a = Float(i) / Float(n) * 2 * .pi
            let c = cos(a), s = sin(a)
            let nv = simd_normalize(SIMD3<Float>(c, slope, s))
            pos.append([rb * c, y0, rb * s]); nor.append(nv); uv.append([Float(i) / Float(n), 0])
            pos.append([rt * c, y1, rt * s]); nor.append(nv); uv.append([Float(i) / Float(n), 1])
        }
        for i in 0..<UInt32(n) {
            let b = i * 2
            idx += [b, b + 1, b + 2, b + 2, b + 1, b + 3]
        }
        // Caps (a cone has no top cap).
        func cap(y: Float, r: Float, up: Bool) {
            guard r > 0 else { return }
            let centre = UInt32(pos.count)
            pos.append([0, y, 0]); nor.append([0, up ? 1 : -1, 0]); uv.append([0.5, 0.5])
            for i in 0...n {
                let a = Float(i) / Float(n) * 2 * .pi
                pos.append([r * cos(a), y, r * sin(a)]); nor.append([0, up ? 1 : -1, 0])
                uv.append([0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a)])
            }
            for i in 0..<UInt32(n) {
                let a = centre + 1 + i, b = a + 1
                idx += up ? [centre, b, a] : [centre, a, b]
            }
        }
        cap(y: y0, r: rb, up: false)
        cap(y: y1, r: rt, up: true)
        var d = MeshDescriptor(name: "lathe")
        d.positions = MeshBuffers.Positions(pos)
        d.normals = MeshBuffers.Normals(nor)
        d.textureCoordinates = MeshBuffers.TextureCoordinates(uv)
        d.primitives = .triangles(idx)
        // Can only fail on a malformed descriptor, which this never builds; a box keeps the scene going.
        return (try? MeshResource.generate(from: [d])) ?? .generateBox(size: max(h, 0.01))
    }
}

extension TextureResource {
    /// A texture from a picture (`TextureResource(image:options:)` is iOS 18+; older uses `generate`).
    static func make(_ image: CGImage, options: TextureResource.CreateOptions) throws -> TextureResource {
        if #available(iOS 18.0, *) { return try TextureResource(image: image, options: options) }
        return try TextureResource.generate(from: image, options: options)
    }
}

extension UnlitMaterial {
    /// A flat colour that skips the tone mapper, so whites stay white (the switch is iOS 18+).
    static func flat() -> UnlitMaterial {
        if #available(iOS 18.0, *) { return UnlitMaterial(applyPostProcessToneMap: false) }
        return UnlitMaterial()
    }
}

extension Entity {
    /// Keeps the entity turned to face the camera (iOS 18+; on iOS 17 it keeps its own turn).
    func faceCamera() {
        if #available(iOS 18.0, *) { components.set(BillboardComponent()) }
    }

    /// Stops the entity casting a shadow (iOS 18+; on iOS 17 it still casts one).
    func castsNoShadow() {
        if #available(iOS 18.0, *) { components.set(DynamicLightShadowComponent(castsShadow: false)) }
    }
}

extension Entity {
    /// Fades the entity (OpacityComponent is iOS 18+; on iOS 17 it just shows or hides).
    func setOpacity(_ k: Float) {
        if #available(iOS 18.0, *) { components.set(OpacityComponent(opacity: k)) }
        else { isEnabled = k > 0.02 }
    }
}

enum FlatMaterial {
    /// A flat colour (or picture) that ignores lighting, with a chosen face culling and optional
    /// see-through. Unlit materials only got `faceCulling` in iOS 18, so iOS 17 uses a physically based
    /// material that is black except for glowing in the colour, which looks nearly the same.
    static func make(_ c: UIColor, texture: TextureResource? = nil,
                     culling: MaterialParameterTypes.FaceCulling, opacity: Float? = nil) -> RealityKit.Material {
        if #available(iOS 18.0, *) {
            var m = UnlitMaterial.flat()
            m.color = texture.map { .init(tint: .white, texture: .init($0)) } ?? .init(tint: c)
            if let opacity { m.blending = .transparent(opacity: .init(floatLiteral: opacity)) }
            m.faceCulling = culling
            return m
        }
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: .black)
        m.emissiveColor = texture.map { .init(color: .white, texture: .init($0)) } ?? .init(color: c)
        m.emissiveIntensity = 1
        m.roughness = .init(floatLiteral: 1)
        m.metallic = .init(floatLiteral: 0)
        m.specular = .init(floatLiteral: 0)
        if let opacity { m.blending = .transparent(opacity: .init(floatLiteral: opacity)) }
        m.faceCulling = culling
        return m
    }
}
