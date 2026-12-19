import SwiftUI
import RealityKit
import UIKit
import Combine

/// Shows a RealityKit scene (the course, the ball maker) and calls `onUpdate` every frame.
///
/// iOS 18 and later use SwiftUI's RealityView. RealityView doesn't exist on iOS 17, so older devices
/// (iPads that stop at iPadOS 17) get the same scene in an ARView with its camera off ("non-AR"):
/// the scene's own PerspectiveCamera is used in both.
struct SceneView: View {
    let root: Entity
    /// Shown behind the scene on iOS 17 where nothing is drawn (RealityView is see-through there).
    var background: UIColor = .clear
    let onUpdate: @MainActor (TimeInterval) -> Void

    var body: some View {
        if #available(iOS 18.0, *) {
            ModernSceneView(root: root, onUpdate: onUpdate)
        } else {
            // The ARView ignores touches so the SwiftUI drag gestures on this view still get them.
            ZStack {
                LegacySceneView(root: root, background: background, onUpdate: onUpdate)
                    .allowsHitTesting(false)
                Color.clear.contentShape(Rectangle())
            }
        }
    }
}

@available(iOS 18.0, *)
private struct ModernSceneView: View {
    let root: Entity
    let onUpdate: @MainActor (TimeInterval) -> Void
    @State private var updates: EventSubscription?

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.add(root)
            updates = content.subscribe(to: SceneEvents.Update.self) { event in
                MainActor.assumeIsolated { onUpdate(event.deltaTime) }
            }
        }
    }
}

private struct LegacySceneView: UIViewRepresentable {
    let root: Entity
    let background: UIColor
    let onUpdate: @MainActor (TimeInterval) -> Void

    final class Coordinator {
        var updates: Cancellable?
        let anchor = AnchorEntity(world: .zero)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.renderOptions = [.disableMotionBlur, .disableDepthOfField, .disableCameraGrain,
                              .disablePersonOcclusion, .disableFaceMesh, .disableGroundingShadows,
                              .disableAREnvironmentLighting]
        view.environment.background = .color(background)
        view.backgroundColor = background
        view.isOpaque = background.cgColor.alpha >= 1
        view.isUserInteractionEnabled = false
        context.coordinator.anchor.addChild(root)
        view.scene.addAnchor(context.coordinator.anchor)
        let onUpdate = onUpdate
        context.coordinator.updates = view.scene.subscribe(to: SceneEvents.Update.self) { event in
            MainActor.assumeIsolated { onUpdate(event.deltaTime) }
        }
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {}

    static func dismantleUIView(_ view: ARView, coordinator: Coordinator) {
        coordinator.updates?.cancel()
        coordinator.updates = nil
        // Let go of the shared root so it can be shown again in a new view later.
        coordinator.anchor.children.removeAll()
        view.scene.anchors.removeAll()
    }
}
