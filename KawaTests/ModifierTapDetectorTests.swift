import AppKit
import Testing
@testable import Kawa

@Suite struct ModifierTapDetectorTests {
  // Raw modifier flags as macOS reports them: device-independent flag plus
  // the device-dependent bit of the physical key.
  private let leftCommand = NSEvent.ModifierFlags.command.rawValue | 0x08
  private let rightCommand = NSEvent.ModifierFlags.command.rawValue | 0x10
  private let bothCommands = NSEvent.ModifierFlags.command.rawValue | 0x18
  private let rightOption = NSEvent.ModifierFlags.option.rawValue | 0x40
  private let leftShift = NSEvent.ModifierFlags.shift.rawValue | 0x02
  private let control = NSEvent.ModifierFlags.control.rawValue | 0x01
  private let none: UInt = 0x100  // NX_NONCOALSESCEDMASK, always set

  private func flags(_ keyCode: UInt16, _ flags: UInt, at time: TimeInterval) -> ModifierTapDetector.Event {
    .flagsChanged(keyCode: keyCode, flags: flags, timestamp: time)
  }

  @Test func quickTapIsRecognized() {
    var detector = ModifierTapDetector()
    #expect(detector.handle(flags(54, rightCommand | none, at: 10)) == nil)
    #expect(detector.handle(flags(54, none, at: 10.15)) == .rightCommand)
  }

  @Test func leftAndRightAreDistinguished() {
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, leftCommand, at: 0))
    #expect(detector.handle(flags(55, 0, at: 0.1)) == .leftCommand)
    _ = detector.handle(flags(61, rightOption, at: 1))
    #expect(detector.handle(flags(61, 0, at: 1.1)) == .rightOption)
    _ = detector.handle(flags(56, leftShift, at: 2))
    #expect(detector.handle(flags(56, 0, at: 2.1)) == .leftShift)
  }

  @Test func holdIsNotATap() {
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(54, rightCommand, at: 10))
    #expect(detector.handle(flags(54, 0, at: 10.8)) == nil)
  }

  @Test func shortcutIsNotATap() {
    // ⌘C: Command down, C, Command up.
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, leftCommand, at: 0))
    _ = detector.handle(.other)
    #expect(detector.handle(flags(55, 0, at: 0.1)) == nil)
  }

  @Test func clickIsNotATap() {
    // ⌘-click is reported as `.other` too.
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, leftCommand, at: 0))
    _ = detector.handle(.other)
    #expect(detector.handle(flags(55, 0, at: 0.2)) == nil)
  }

  @Test func modifierCombinationIsNotATap() {
    // ⌘ down, ⇧ down, ⇧ up, ⌘ up.
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, leftCommand, at: 0))
    #expect(detector.handle(flags(56, leftCommand | leftShift, at: 0.05)) == nil)
    #expect(detector.handle(flags(56, leftCommand, at: 0.1)) == nil)
    #expect(detector.handle(flags(55, 0, at: 0.15)) == nil)
  }

  @Test func bothCommandKeysAreNotATap() {
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, leftCommand, at: 0))
    _ = detector.handle(flags(54, bothCommands, at: 0.05))
    #expect(detector.handle(flags(54, leftCommand, at: 0.1)) == nil)
    #expect(detector.handle(flags(55, 0, at: 0.15)) == nil)
  }

  @Test func heldControlPreventsTap() {
    var detector = ModifierTapDetector()
    _ = detector.handle(flags(55, control | leftCommand, at: 0))
    #expect(detector.handle(flags(55, control, at: 0.1)) == nil)
  }

  @Test func otherModifierKeysAreIgnored() {
    var detector = ModifierTapDetector()
    // Control (59), Caps Lock (57) and Fn (63) are not tappable.
    #expect(detector.handle(flags(59, control, at: 0)) == nil)
    #expect(detector.handle(flags(59, 0, at: 0.1)) == nil)
    #expect(detector.handle(flags(63, 0, at: 0.2)) == nil)
  }

  @Test func repeatedTapsAreRecognized() {
    var detector = ModifierTapDetector()
    for i in 0..<3 {
      let t = TimeInterval(i)
      _ = detector.handle(flags(60, NSEvent.ModifierFlags.shift.rawValue | 0x04, at: t))
      #expect(detector.handle(flags(60, 0, at: t + 0.1)) == .rightShift)
    }
  }

  @Test func keyCodesRoundTrip() {
    for key in ModifierKey.allCases {
      #expect(ModifierKey(keyCode: key.keyCode) == key)
    }
    #expect(ModifierKey(keyCode: 0) == nil)
  }
}
