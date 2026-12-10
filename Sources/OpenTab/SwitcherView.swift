import AppKit
import SwiftUI

struct SwitcherView: View {
    @ObservedObject var store: SwitcherStore

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(store.windows.count <= 2 ? 0.18 : 0.28)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { store.cancel() }

                if store.isPresented, !store.windows.isEmpty {
                    panel(maxHeight: geo.size.height * 0.72)
                        .fixedSize()
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
    }

    private func panel(maxHeight: CGFloat) -> some View {
        let count = store.windows.count
        let padding: CGFloat = count <= 2 ? 12 : 18
        let radius: CGFloat = count <= 2 ? 20 : 28

        return VStack(spacing: count <= 2 ? 10 : 14) {
            cardGrid(maxHeight: max(120, maxHeight - 70))
            hint
        }
        .padding(padding)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.black.opacity(0.42))
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.45), radius: count <= 2 ? 24 : 42, y: 16)
    }

    private func cardGrid(maxHeight: CGFloat) -> some View {
        let columns = store.columns
        let cardWidth = SwitcherStore.cardWidth(for: store.windows.count, columns: columns)
        let gridItems = Array(repeating: GridItem(.fixed(cardWidth), spacing: 10), count: max(columns, 1))
        let rows = Int(ceil(Double(max(store.windows.count, 1)) / Double(max(columns, 1))))
        let cardHeight = (cardWidth - 16) * 0.64 + 62
        let gridHeight = CGFloat(rows) * cardHeight + CGFloat(max(rows - 1, 0)) * 10
        let gridWidth = CGFloat(columns) * cardWidth + CGFloat(max(columns - 1, 0)) * 10
        let scrolling = gridHeight > maxHeight

        let grid = LazyVGrid(columns: gridItems, spacing: 10) {
            ForEach(Array(store.windows.enumerated()), id: \.element.id) { index, window in
                WindowCard(
                    window: window,
                    selected: index == store.selectedIndex,
                    thumbnail: store.thumbnails[window.id],
                    icon: store.icons[window.pid],
                    width: cardWidth,
                    shortcut: index < 9 ? index + 1 : nil
                )
                .id(window.id)
                .onHover { hovering in
                    if hovering { store.select(index) }
                }
                .overlay {
                    CardClickCatcher(
                        onLeft: { store.confirm(index: index) },
                        onClose: { store.closeWindow(at: index) }
                    )
                }
            }
        }
        .frame(width: gridWidth)

        return ScrollViewReader { proxy in
            Group {
                if scrolling {
                    ScrollView(.vertical, showsIndicators: false) {
                        grid
                    }
                    .frame(width: gridWidth, height: maxHeight)
                } else {
                    grid
                }
            }
            .onChange(of: store.selectedIndex) { _, index in
                if let id = store.windows[safe: index]?.id {
                    withAnimation(.easeOut(duration: 0.12)) {
                        proxy.scrollTo(id, anchor: .center)
                    }
                }
            }
        }
    }

    private var hint: some View {
        Text(L10n.t(
            "⌥1–9 select   scroll wheel cycle   middle-click or × close   Esc cancel",
            "⌥1–9 seç   tekerlek dolaş   orta tık veya × kapat   Esc iptal"
        ))
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(Theme.muted)
    }
}

private struct WindowCard: View {
    let window: SwitchWindow
    let selected: Bool
    let thumbnail: NSImage?
    let icon: NSImage?
    let width: CGFloat
    let shortcut: Int?

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .frame(width: width - 16, height: (width - 16) * 0.64)
                    .overlay {
                        preview
                            .frame(width: width - 16, height: (width - 16) * 0.64)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                if let icon {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 26, height: 26)
                        .shadow(radius: 4)
                        .padding(8)
                }

                VStack {
                    HStack(spacing: 4) {
                        if selected {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color.black.opacity(0.65)))
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                        }
                        if window.isMinimized {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        Spacer(minLength: 0)
                        if let shortcut {
                            Text("\(shortcut)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule().fill(selected ? Theme.accent : Color.black.opacity(0.5))
                                )
                        }
                    }
                    Spacer()
                }
                .padding(8)
                .frame(width: width - 16, height: (width - 16) * 0.64)
            }

            VStack(spacing: 2) {
                Text(window.appName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                Text(window.displayTitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(8)
        .frame(width: width)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(selected ? Color.white.opacity(0.08) : Theme.card)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(selected ? Theme.accent : Color.white.opacity(0.06), lineWidth: selected ? 2.4 : 1)
        }
        .scaleEffect(selected ? 1.03 : 1)
        .animation(.easeOut(duration: 0.12), value: selected)
    }

    @ViewBuilder
    private var preview: some View {
        if let thumbnail {
            Image(nsImage: thumbnail)
                .resizable()
                .interpolation(.high)
                .scaledToFill()
        } else if let icon {
            Image(nsImage: icon)
                .resizable()
                .interpolation(.high)
                .frame(width: 48, height: 48)
        } else {
            Image(systemName: "macwindow")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Theme.muted)
        }
    }
}

private struct CardClickCatcher: NSViewRepresentable {
    var onLeft: () -> Void
    var onClose: () -> Void

    func makeNSView(context: Context) -> CardClickView {
        let view = CardClickView()
        view.onLeft = onLeft
        view.onClose = onClose
        return view
    }

    func updateNSView(_ nsView: CardClickView, context: Context) {
        nsView.onLeft = onLeft
        nsView.onClose = onClose
    }
}

final class CardClickView: NSView {
    var onLeft: () -> Void = {}
    var onClose: () -> Void = {}

    /// The close badge sits 16pt in from the card's top-left (card padding + badge row padding), 18pt wide.
    private static let closeHitRect = CGRect(x: 8, y: 8, width: 34, height: 34)

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if Self.closeHitRect.contains(point) {
            onClose()
        } else {
            onLeft()
        }
    }

    override func otherMouseDown(with event: NSEvent) {
        if event.buttonNumber == 2 {
            onClose()
        }
    }
}
