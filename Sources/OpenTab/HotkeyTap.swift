import AppKit
import CoreGraphics

final class HotkeyTap: @unchecked Sendable {
    private let store: SwitcherStore
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var optionDown = false
    private var lastScrollMove: TimeInterval = 0
    private var scrollAcc: Double = 0
    private var swallowKeyUps: Set<Int64> = []

    private static let numberKeys: [Int64: Int] = [
        18: 1, 19: 2, 20: 3, 21: 4, 23: 5, 22: 6, 26: 7, 28: 8, 25: 9,
        83: 1, 84: 2, 85: 3, 86: 4, 87: 5, 88: 6, 89: 7, 91: 8, 92: 9
    ]

    init(store: SwitcherStore) {
        self.store = store
    }

    func start() {
        guard tap == nil else {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }

        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.scrollWheel.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let object = Unmanaged<HotkeyTap>.fromOpaque(refcon).takeUnretainedValue()
                return object.handle(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return
        }

        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        tap = nil
        source = nil
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }

        let flags = event.flags
        let option = flags.contains(.maskAlternate)
        let shift = flags.contains(.maskShift)

        if type == .flagsChanged {
            let wasDown = optionDown
            optionDown = option
            if wasDown && !option {
                hop { self.store.confirm() }
            }
            return Unmanaged.passUnretained(event)
        }

        let presented = presentedNow()

        if type == .scrollWheel {
            guard presented else { return Unmanaged.passUnretained(event) }
            handleScroll(event)
            return nil
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)

        if keyCode == 48, option || presented { // Tab
            if option { optionDown = true }
            if type == .keyDown {
                hop { self.store.handleTab(reverse: shift) }
            }
            return nil
        }

        guard presented else {
            if type == .keyUp, swallowKeyUps.contains(keyCode) {
                swallowKeyUps.remove(keyCode)
                return nil
            }
            return Unmanaged.passUnretained(event)
        }

        if let number = Self.numberKeys[keyCode] {
            if type == .keyDown {
                swallowKeyUps.insert(keyCode)
                hop { self.store.selectShortcut(number) }
            } else {
                swallowKeyUps.remove(keyCode)
            }
            return nil
        }

        if type == .keyDown {
            switch keyCode {
            case 53: // escape
                hop { self.store.cancel() }
                return nil
            case 123: // left
                hop { self.store.move(by: -1) }
                return nil
            case 124: // right
                hop { self.store.move(by: 1) }
                return nil
            case 126: // up
                hop { self.store.moveVertical(by: -1) }
                return nil
            case 125: // down
                hop { self.store.moveVertical(by: 1) }
                return nil
            case 36, 76: // return
                hop { self.store.confirm() }
                return nil
            default:
                break
            }
        }

        return Unmanaged.passUnretained(event)
    }

    private func handleScroll(_ event: CGEvent) {
        let line = event.getDoubleValueField(.scrollWheelEventDeltaAxis1)
        let pixel = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1)
        let amount = abs(line) > 0.01 ? line : pixel / 28
        scrollAcc += amount
        let now = ProcessInfo.processInfo.systemUptime
        guard abs(scrollAcc) >= 0.9, now - lastScrollMove > 0.07 else { return }
        let direction = scrollAcc > 0 ? -1 : 1
        scrollAcc = 0
        lastScrollMove = now
        hop { self.store.move(by: direction) }
    }

    private func presentedNow() -> Bool {
        guard Thread.isMainThread else { return false }
        return MainActor.assumeIsolated { store.isPresented }
    }

    private func hop(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(body)
        } else {
            Task { @MainActor in
                body()
            }
        }
    }
}
