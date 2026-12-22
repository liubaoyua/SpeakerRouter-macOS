import Testing
@testable import SpeakerRouterCore

@Suite("Output route")
struct OutputRouteTests {
  @Test("Native output requires both user preference and writable device volume")
  func directPolicy() {
    for preferred in [true, false] {
      for writable in [true, false] {
        let route = OutputRoute(deviceID: 1, physicalRate: 48_000,
          preferDirect: preferred, canSetVolume: writable)
        #expect(route.isDirect == (preferred && writable))
      }
    }
  }

  @Test("Relay matches supported rates without substituting its rate in the device label")
  func sampleRates() {
    func route(_ rate: Double?) -> OutputRoute {
      OutputRoute(deviceID: 2, physicalRate: rate, preferDirect: true, canSetVolume: false)
    }
    #expect(route(44_100).relayRate == 44_100)
    #expect(route(48_000).relayRate == 48_000)
    #expect(route(96_000).relayRate == 48_000)
    #expect(route(96_000).rateLabel == "96 kHz")
    for rate: Double? in [nil, 0, -.infinity, .nan] {
      #expect(route(rate).rateLabel == "采样率未知")
      #expect(route(rate).relayRate == 48_000)
    }
  }
}
