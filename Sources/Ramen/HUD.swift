import AppKit

final class HUD {
    private let panel: NSPanel
    private let size: CGFloat = 160

    init() {
        let rect = NSRect(x: 0, y: 0, width: size, height: size)
        panel = NSPanel(
            contentRect: rect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let effectView = NSVisualEffectView(frame: rect)
        effectView.material = .hudWindow
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = 24
        effectView.layer?.masksToBounds = true

        let imageView = NSImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        if let base = NSImage(
            systemSymbolName: "arrow.up.and.down.and.arrow.left.and.right",
            accessibilityDescription: "Ramen mode"
        ) {
            let config = NSImage.SymbolConfiguration(pointSize: 56, weight: .regular)
            imageView.image = base.withSymbolConfiguration(config)
        }
        imageView.contentTintColor = .labelColor

        effectView.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: effectView.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: effectView.centerYAnchor),
        ])

        panel.contentView = effectView
    }

    func show(on screen: NSScreen) {
        let visible = screen.visibleFrame
        let origin = NSPoint(
            x: (visible.midX - size / 2).rounded(),
            y: (visible.midY - size / 2).rounded()
        )
        panel.setFrameOrigin(origin)
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }
}
