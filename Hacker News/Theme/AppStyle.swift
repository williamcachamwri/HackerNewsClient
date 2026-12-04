import SwiftUI
import AppKit

// MARK: - Style

enum AppStyle: String, CaseIterable, Identifiable {
    case classic
    case obsidian

    var id: String { rawValue }
    var label: String { rawValue }
    var other: AppStyle { self == .classic ? .obsidian : .classic }
}

private struct AppStyleKey: EnvironmentKey {
    static let defaultValue: AppStyle = .classic
}

extension EnvironmentValues {
    var appStyle: AppStyle {
        get { self[AppStyleKey.self] }
        set { self[AppStyleKey.self] = newValue }
    }
}

// MARK: - Obsidian tokens

enum Obsidian {
    static let bg        = Color(white: 0.04)
    static let panel     = Color(white: 0.055)
    static let raised    = Color.white.opacity(0.045)
    static let text      = Color(white: 0.96)
    static let text2     = Color.white.opacity(0.58)
    static let text3     = Color.white.opacity(0.36)
    static let hair      = Color.white.opacity(0.085)
    static let accent    = Color(white: 0.96)
    static let link      = Color(white: 0.96)
    static let nsBG      = NSColor(white: 0.04, alpha: 1)

    static func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight == .light ? .regular : weight, design: .default)
    }

    /// One easing family for the whole shell so everything feels related.
    static let open  = Animation.spring(duration: 0.62, bounce: 0.10)
    static let close = Animation.spring(duration: 0.50, bounce: 0.0)
    static let quick = Animation.easeOut(duration: 0.18)
}

// MARK: - Controller (style + theme-switch transition)

@Observable
final class StyleController {
    var style: AppStyle {
        didSet { UserDefaults.standard.set(style.rawValue, forKey: "appStyle") }
    }

    // Transition state
    var snapshot: NSImage?
    var progress: Double = 0
    var origin: CGPoint = .zero
    var canvas: CGSize = .zero
    var ring: Color = Obsidian.text
    private var generation = 0

    var isTransitioning: Bool { snapshot != nil }

    init() {
        style = UserDefaults.standard.string(forKey: "appStyle").flatMap(AppStyle.init(rawValue:)) ?? .classic
    }

    /// Swap styles with a dithered radial dissolve that starts at the pointer.
    @MainActor
    func toggle() { set(style.other) }

    @MainActor
    func set(_ target: AppStyle) {
        guard target != style else { return }
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard !reduce, let window = NSApp.keyWindow, let view = window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            withAnimation(.easeInOut(duration: 0.25)) { style = target }
            return
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        let image = NSImage(size: view.bounds.size)
        image.addRepresentation(rep)

        let p = window.mouseLocationOutsideOfEventStream
        let inside = view.bounds.contains(p)
        origin = inside
            ? CGPoint(x: p.x, y: view.bounds.height - p.y)
            : CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        canvas = view.bounds.size
        ring = target == .obsidian ? Obsidian.text : Color(white: 0.08)

        generation += 1
        let gen = generation

        // 1. old look frozen on top, 2. new look swapped in underneath, 3. wipe.
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) {
            progress = 0
            snapshot = image
            style = target
        }
        DispatchQueue.main.async { [self] in
            withAnimation(.timingCurve(0.55, 0.0, 0.15, 1.0, duration: 1.5)) {
                progress = 1
            } completion: { [self] in
                guard gen == generation else { return }
                snapshot = nil
            }
        }
    }
}

// MARK: - Wipe (animatable so the shader is re-evaluated every frame)

struct DitherWipe: ViewModifier, Animatable {
    var progress: Double
    var origin: CGPoint
    var size: CGSize
    var ring: Color

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.colorEffect(
            ShaderLibrary.ditherWipe(
                .float2(origin),
                .float(progress),
                .float(hypot(size.width, size.height)),
                .float(3),
                .color(ring)
            )
        )
    }
}

struct StyleTransitionOverlay: View {
    var controller: StyleController

    var body: some View {
        if let snap = controller.snapshot {
            Image(nsImage: snap)
                .resizable()
                .modifier(DitherWipe(progress: controller.progress,
                                     origin: controller.origin,
                                     size: controller.canvas,
                                     ring: controller.ring))
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Dither backdrop

private let ditherEpoch = Date()

struct DitherBackdrop<Calm: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder var calm: () -> Calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { ctx in
            let t = ctx.date.timeIntervalSince(ditherEpoch)
            GeometryReader { geo in
                ZStack {
                    field(size: geo.size, t: t)
                    // Gaussian-blurred copy of the same field, revealed only
                    // under text regions so copy never sinks into the dots.
                    field(size: geo.size, t: t)
                        .blur(radius: 26, opaque: true)
                        .overlay(Obsidian.bg.opacity(0.62))
                        .mask(calm().drawingGroup())
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func field(size: CGSize, t: Double) -> some View {
        Rectangle()
            .fill(Obsidian.bg)
            .colorEffect(
                ShaderLibrary.ditherField(
                    .float2(size),
                    .float(t),
                    .float(3),
                    .color(Color(white: 0.66).opacity(0.55)),
                    .float(1.0)
                )
            )
    }
}

// MARK: - Small editorial controls

/// Lowercase text button with an underline that draws in on hover/active.
struct TextAction: View {
    let title: String
    var active = false
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Obsidian.ui(12))
                .foregroundStyle(active || hover ? Obsidian.text : Obsidian.text2)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(Obsidian.text)
                        .frame(height: 1)
                        .scaleEffect(x: active ? 1 : 0, anchor: .leading)
                        .offset(y: 2)
                }
                .animation(Obsidian.quick, value: active)
                .animation(Obsidian.quick, value: hover)
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

struct Hairline: View {
    var body: some View {
        Rectangle().fill(Obsidian.hair).frame(height: 0.5)
    }
}

// MARK: - Window chrome

struct WindowChrome: NSViewRepresentable {
    let style: AppStyle

    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        DispatchQueue.main.async { apply(v.window) }
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { apply(nsView.window) }
    }

    private func apply(_ window: NSWindow?) {
        guard let window else { return }
        let o = style == .obsidian
        window.titlebarAppearsTransparent = o
        window.titleVisibility = o ? .hidden : .visible
        window.backgroundColor = o ? Obsidian.nsBG : .windowBackgroundColor
    }
}

// MARK: - Focused value (menu command)

struct FocusedStyleControllerKey: FocusedValueKey {
    typealias Value = StyleController
}

extension FocusedValues {
    var styleController: StyleController? {
        get { self[FocusedStyleControllerKey.self] }
        set { self[FocusedStyleControllerKey.self] = newValue }
    }
}
