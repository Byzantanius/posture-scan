// Gentle floating posture reminder — "dawn frost" look: a frosted pink card
// with soft, rounded clouds in a top sky band and the cue in the calm area
// below. Draws its OWN window (not a Notification Center banner): a borderless
// non-activating panel at screen-saver level that joins all Spaces, so it shows
// over fullscreen apps and ignores Focus / Do Not Disturb.
//
// The window is built and ordered front inside applicationDidFinishLaunching —
// ordering before app.run() silently fails to commit the window to screen for
// an app launched in the background via `open`.
//
//   overlay "<message>" [seconds]     (or reads cue.txt when launched via open)
import Cocoa
import QuartzCore
import CoreImage

func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r/255, green: g/255, blue: b/255, alpha: a)
}
func rounded(_ size: CGFloat, _ w: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: w)
    if let d = base.fontDescriptor.withDesign(.rounded) { return NSFont(descriptor: d, size: size) ?? base }
    return base
}

final class ClickView: NSView {
    var onClick: (() -> Void)?
    override func mouseDown(with e: NSEvent) { onClick?() }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var panel: NSPanel?

    func cue() -> (String, Double) {
        var message = "Sit tall — soften your gaze."
        var duration = 11.0
        let args = CommandLine.arguments
        if args.count > 1 && !args[1].isEmpty {
            message = args[1]
            if args.count > 2, let d = Double(args[2]) { duration = d }
        } else {
            let url = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/PostureScan/cue.txt")
            if let txt = try? String(contentsOf: url, encoding: .utf8) {
                let lines = txt.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
                if let first = lines.first, !first.isEmpty { message = first }
                if lines.count > 1, let d = Double(lines[1].trimmingCharacters(in: .whitespaces)) { duration = d }
            }
        }
        return (message, duration)
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        let (message, duration) = cue()

        let W: CGFloat = 372, H: CGFloat = 118, margin: CGFloat = 22
        guard let screen = NSScreen.main else { NSApp.terminate(nil); return }
        let sf = screen.visibleFrame
        let frame = NSRect(x: sf.maxX - W - margin, y: sf.maxY - H - margin, width: W, height: H)

        let panel = NSPanel(contentRect: frame,
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        self.panel = panel

        let bounds = NSRect(x: 0, y: 0, width: W, height: H)
        let container = ClickView(frame: bounds)
        container.wantsLayer = true
        container.layer?.cornerRadius = 24
        container.layer?.masksToBounds = true
        container.layer?.borderWidth = 1
        container.layer?.borderColor = NSColor(white: 1, alpha: 0.35).cgColor

        let frost = NSVisualEffectView(frame: bounds)
        frost.material = .popover
        frost.blendingMode = .behindWindow
        frost.state = .active
        frost.appearance = NSAppearance(named: .aqua)
        container.addSubview(frost)

        let sky = NSView(frame: bounds); sky.wantsLayer = true
        let grad = CAGradientLayer()
        grad.frame = bounds
        grad.colors = [srgb(242,235,251,0.92).cgColor, srgb(251,231,241,0.93).cgColor, srgb(248,220,236,0.95).cgColor]
        grad.locations = [0, 0.55, 1]
        grad.startPoint = CGPoint(x: 0.5, y: 1)
        grad.endPoint   = CGPoint(x: 0.5, y: 0)
        sky.layer?.addSublayer(grad)
        container.addSubview(sky)

        let cloudsHost = NSView(frame: bounds); cloudsHost.wantsLayer = true
        let clouds = CALayer(); clouds.frame = bounds
        let halos: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (300, 98, 82, 30, 0.22), (250, 92, 56, 24, 0.18)
        ]
        for (x, y, rx, ry, a) in halos {
            let e = CAShapeLayer()
            e.path = CGPath(ellipseIn: CGRect(x: x-rx, y: y-ry, width: rx*2, height: ry*2), transform: nil)
            e.fillColor = NSColor(white: 1, alpha: a).cgColor
            clouds.addSublayer(e)
        }
        let puffs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (250, 94, 15, 0.72), (280, 100, 22, 0.72), (312, 98, 20, 0.72),
            (340, 92, 15, 0.72), (296, 84, 17, 0.72), (266, 84, 12, 0.72),
            (208, 108, 12, 0.5), (224, 112, 14, 0.5)
        ]
        for (x, y, r, a) in puffs {
            let c = CAShapeLayer()
            c.path = CGPath(ellipseIn: CGRect(x: x-r, y: y-r, width: r*2, height: r*2), transform: nil)
            c.fillColor = NSColor(white: 1, alpha: a).cgColor
            clouds.addSublayer(c)
        }
        if let blur = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputRadiusKey: 2.5]) {
            clouds.filters = [blur]
        }
        cloudsHost.layer?.addSublayer(clouds)
        container.addSubview(cloudsHost)

        let hi = NSView(frame: bounds); hi.wantsLayer = true
        let hiGrad = CAGradientLayer()
        hiGrad.frame = NSRect(x: 0, y: H-44, width: W, height: 44)
        hiGrad.colors = [NSColor(white: 1, alpha: 0).cgColor, NSColor(white: 1, alpha: 0.30).cgColor]
        hiGrad.startPoint = CGPoint(x: 0.5, y: 0)
        hiGrad.endPoint = CGPoint(x: 0.5, y: 1)
        hi.layer?.addSublayer(hiGrad)
        container.addSubview(hi)

        let orb = NSView(frame: bounds); orb.wantsLayer = true
        func disc(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ fill: NSColor, stroke: NSColor? = nil) {
            let l = CAShapeLayer()
            l.path = CGPath(ellipseIn: CGRect(x: cx-r, y: cy-r, width: r*2, height: r*2), transform: nil)
            l.fillColor = fill.cgColor
            if let s = stroke { l.strokeColor = s.cgColor; l.lineWidth = 1 }
            orb.layer?.addSublayer(l)
        }
        disc(28, 96, 8, NSColor(white: 1, alpha: 0.9), stroke: srgb(227,178,200))
        disc(28, 96, 3.5, srgb(242,201,219))
        container.addSubview(orb)

        let kick = NSTextField(labelWithString: "")
        kick.attributedStringValue = NSAttributedString(string: "posture scan", attributes: [
            .font: rounded(11.5, .medium),
            .foregroundColor: srgb(168,124,147),
            .kern: 2.5
        ])
        kick.frame = NSRect(x: 46, y: H-30, width: 280, height: 16)
        container.addSubview(kick)

        let msg = NSTextField(wrappingLabelWithString: message)
        msg.frame = NSRect(x: 20, y: 12, width: W-40, height: 58)
        msg.font = rounded(15, .medium)
        msg.textColor = srgb(94, 66, 87)
        msg.maximumNumberOfLines = 3
        msg.alignment = .left
        msg.backgroundColor = .clear
        msg.isBezeled = false
        msg.drawsBackground = false
        container.addSubview(msg)

        container.onClick = { [weak self] in self?.dismiss() }
        panel.contentView = container
        panel.level = .screenSaver   // set LAST so nothing knocks it below fullscreen

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.4
            panel.animator().alphaValue = 1
        }

        let logURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/PostureScan/overlay.log")
        func log(_ s: String) {
            if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(Data(s.utf8)); try? h.close() }
            else { try? s.write(to: logURL, atomically: true, encoding: .utf8) }
        }
        let screens = NSScreen.screens.map { "\(Int($0.frame.width))x\(Int($0.frame.height))@\(Int($0.frame.origin.x)),\(Int($0.frame.origin.y))" }.joined(separator: " | ")
        log("shown \(Date()) displays=[\(screens)] panelFrame=\(panel.frame) level=\(panel.level.rawValue) visible=\(panel.isVisible) dur=\(duration)\n")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            log("  settled onscreen=\(panel.occlusionState.contains(.visible)) alpha=\(panel.alphaValue) key=\(panel.isKeyWindow)\n")
        }

        Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { _ in self.dismiss() }
        Timer.scheduledTimer(withTimeInterval: duration + 5, repeats: false) { _ in NSApp.terminate(nil) }
    }

    func dismiss() {
        guard let panel = panel else { NSApp.terminate(nil); return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.45
            panel.animator().alphaValue = 0
        }, completionHandler: { NSApp.terminate(nil) })
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
