import SwiftUI
import UIKit

/// Renders any SwiftUI view to an image of an exact pixel size, for sharing.
@MainActor
enum ShareCard {
    /// The view is laid out at `size` points and rendered at scale 1, so the image is `size` pixels.
    /// The view must not depend on environment objects: `ImageRenderer` renders it outside the app's view tree.
    static func render<Content: View>(_ content: Content, size: CGSize) -> UIImage? {
        let renderer = ImageRenderer(content: content.frame(width: size.width, height: size.height))
        renderer.proposedSize = ProposedViewSize(width: size.width, height: size.height)
        renderer.scale = 1
        return renderer.uiImage
    }
}

/// An image waiting to be shared; `Identifiable` so it can drive `.sheet(item:)`.
struct SharedImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// The system share sheet.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
