import Foundation

public struct OutputRoute: Equatable, Sendable {
  public let deviceID: UInt32
  public let physicalRate: Double?
  public let isDirect: Bool

  public init(deviceID: UInt32, physicalRate: Double?, preferDirect: Bool, canSetVolume: Bool) {
    self.deviceID = deviceID
    self.physicalRate = physicalRate.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
    isDirect = preferDirect && canSetVolume
  }

  // The installed HAL advertises only these two rates.
  public var relayRate: Double { physicalRate == 44_100 ? 44_100 : 48_000 }

  public var rateLabel: String {
    guard let physicalRate else { return "采样率未知" }
    return (physicalRate / 1000).formatted(.number.precision(.fractionLength(0...3))) + " kHz"
  }
}
