import SpeakerRouterAudioSupport
import Testing

@Suite("Output meter")
struct OutputMeterTests {
  @Test("Peaks are held between reads, cleared on close and never carried into a new session")
  func meterVisibility() throws {
    let meter = try #require(SROutputMeterCreate())
    defer { SROutputMeterDestroy(meter) }

    let stereo: [Float] = [0.125, -0.875, 0.5, 0.25]
    SROutputMeterMeasureStereo(meter, stereo, 2)
    #expect(SROutputMeterTakePeak(meter) == 0)
    SROutputMeterSetEnabled(meter, true)
    SROutputMeterMeasureStereo(meter, stereo, 2)
    SROutputMeterMeasureStereo(meter, [-0.25, 0], 1)
    #expect(SROutputMeterTakePeak(meter) == 0.875)
    #expect(SROutputMeterTakePeak(meter) == 0)
    SROutputMeterMeasureStereo(meter, [-0.75, 0], 1)
    #expect(SROutputMeterTakePeak(meter) == 0.75)

    SROutputMeterMeasureStereo(meter, stereo, 2)
    SROutputMeterSetEnabled(meter, false)
    SROutputMeterMeasureStereo(meter, stereo, 2)
    SROutputMeterSetEnabled(meter, true)
    #expect(SROutputMeterTakePeak(meter) == 0)
  }

  @Test("The meter reads the limited stereo signal without changing it")
  func limitedOutput() throws {
    let meter = try #require(SROutputMeterCreate())
    defer { SROutputMeterDestroy(meter) }
    SROutputMeterSetEnabled(meter, true)
    var limiter = SRPeakLimiter()
    SRPeakLimiterReset(&limiter, 48000)
    var samples: [Float] = [0.25, -2, 0.5, 0]
    SRPeakLimiterProcessStereo(&limiter, &samples, 2)
    SROutputMeterMeasureStereo(meter, samples, 2)
    #expect(samples == [0.125, -1, 0.25, 0])
    #expect(SROutputMeterTakePeak(meter) == 1)
    SROutputMeterMeasureStereo(meter, [0, 0], 1)
    #expect(SROutputMeterTakePeak(meter) == 0)
  }
}
