import CoreAudio
import Dispatch
import Foundation

public struct OutputLevel: Equatable, Sendable {
  public let volume: Float
  public let isMuted: Bool

  public init(volume: Float, isMuted: Bool) {
    self.volume = volume
    self.isMuted = isMuted
  }
}

public enum CoreAudioVolumeWatcherError: Error, CustomStringConvertible, Sendable {
  case registration(OSStatus)

  public var description: String {
    switch self {
    case .registration(let status):
      "Register volume listener failed with Core Audio status \(status)"
    }
  }
}

public final class CoreAudioVolumeWatcher: @unchecked Sendable {
  public typealias Handler = @Sendable (OutputLevel) -> Void

  private let systemController: CoreAudioSystemController
  private let callbackQueue = DispatchQueue(label: "SpeakerRouter.volume-watcher")
  private let stateLock = NSLock()
  private var deviceID: AudioObjectID?
  private var listener: AudioObjectPropertyListenerBlock?
  private var handler: Handler?
  private var volumeSelector = kAudioDevicePropertyVolumeScalar

  public init(systemController: CoreAudioSystemController = CoreAudioSystemController()) {
    self.systemController = systemController
  }

  deinit {
    stop()
  }

  public func start(
    deviceID: AudioObjectID,
    volumeSelector: AudioObjectPropertySelector = kAudioDevicePropertyVolumeScalar,
    handler: @escaping Handler
  ) throws {
    stop()

    let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
      self?.publishLevel()
    }
    let addresses = propertyAddresses(volumeSelector)
    for var address in addresses {
      let status = AudioObjectAddPropertyListenerBlock(
        deviceID,
        &address,
        callbackQueue,
        block
      )
      if status != noErr {
        for var registeredAddress in addresses {
          AudioObjectRemovePropertyListenerBlock(
            deviceID,
            &registeredAddress,
            callbackQueue,
            block
          )
        }
        throw CoreAudioVolumeWatcherError.registration(status)
      }
    }

    stateLock.lock()
    self.deviceID = deviceID
    self.volumeSelector = volumeSelector
    self.listener = block
    self.handler = handler
    stateLock.unlock()
    publishLevel()
  }

  public func stop() {
    stateLock.lock()
    let deviceID = deviceID
    let listener = listener
    let selector = volumeSelector
    self.deviceID = nil
    self.listener = nil
    handler = nil
    stateLock.unlock()

    guard let deviceID, let listener else { return }
    for var address in propertyAddresses(selector) {
      AudioObjectRemovePropertyListenerBlock(
        deviceID,
        &address,
        callbackQueue,
        listener
      )
    }
  }

  private func publishLevel() {
    stateLock.lock()
    let deviceID = deviceID
    let handler = handler
    let selector = volumeSelector
    stateLock.unlock()
    guard let deviceID, let handler else { return }

    guard let volume = systemController.outputVolume(of: deviceID, selector: selector),
      volume.isFinite else { return }
    let muted = systemController.outputMute(of: deviceID)
    handler(OutputLevel(volume: volume, isMuted: muted))
  }

  private func propertyAddresses(_ selector: AudioObjectPropertySelector) -> [AudioObjectPropertyAddress] {
    [
      AudioObjectPropertyAddress(
        mSelector: selector,
        mScope: kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain
      ),
      AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyMute,
        mScope: kAudioDevicePropertyScopeOutput,
        mElement: kAudioObjectPropertyElementMain
      ),
    ]
  }
}
