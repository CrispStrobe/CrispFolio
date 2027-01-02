import AVFoundation
import Foundation
#if os(macOS)
import FlutterMacOS
#else
import Flutter
#endif

/// Shared by the iOS and macOS runners. Flutter invokes the handler on the UI thread.
final class LearningVoice: NSObject, AVSpeechSynthesizerDelegate {
  private lazy var synthesizer: AVSpeechSynthesizer = {
    let synth = AVSpeechSynthesizer()
    synth.delegate = self
    return synth
  }()
  private var reading: (utterance: AVSpeechUtterance, reply: FlutterResult)?

  static func install(on messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "crispfolio/learning_voice", binaryMessenger: messenger)
    // The engine retains the handler. Keep this service and synthesizer alive for its lifetime.
    let service = LearningVoice()
    channel.setMethodCallHandler { call, result in
      let arguments = call.arguments as? [String: String] ?? [:]
      let language = arguments["language"] ?? ""
      switch call.method {
      case "voices":
        result(service.voices(language: language).map {
          ["id": $0.identifier, "label": "\($0.name) · \($0.language)"]
        })
      case "speak":
        result(service.speak(
          language: language, id: arguments["voice"] ?? "", word: arguments["word"] ?? ""
        ))
      case "read":
        service.stopReading()
        let segment = arguments["word"] ?? ""
        let text = segment.components(separatedBy: .controlCharacters).joined(separator: " ")
        if segment.utf16.count > 400 || !service.speak(
          language: language, id: arguments["voice"] ?? "", word: text, completion: result
        ) {
          result(false)
        }
      case "stopReading":
        service.stopReading()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  static func matches(id: String, locale: String, language: String) -> Bool {
    guard !language.isEmpty, id.hasPrefix("com.apple."),
          let primary = locale.split(separator: "-").first else { return false }
    return primary.lowercased() == language.lowercased()
  }

  static func validWord(_ word: String) -> Bool {
    return word.utf16.count <= 512 &&
      !word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
      word.rangeOfCharacter(from: .controlCharacters) == nil
  }

  private func voices(language: String) -> [AVSpeechSynthesisVoice] {
    guard !language.isEmpty else { return [] }
    return AVSpeechSynthesisVoice.speechVoices().filter { voice in
      guard Self.matches(id: voice.identifier, locale: voice.language, language: language)
        else { return false }
      if #available(iOS 17.0, macOS 14.0, *) {
        if voice.voiceTraits.contains(.isPersonalVoice) || voice.voiceTraits.contains(.isNoveltyVoice) {
          return false
        }
      }
      return true
    }.sorted { ($0.language, $0.name, $0.identifier) < ($1.language, $1.name, $1.identifier) }
  }

  private func stopReading() {
    guard let active = reading else { return }
    reading = nil
    synthesizer.stopSpeaking(at: .immediate)
    active.reply(false)
  }

  private func complete(_ utterance: AVSpeechUtterance, finished: Bool) {
    // A delegate callback can arrive after a stop and a new utterance.
    DispatchQueue.main.async { [weak self] in
      guard let active = self?.reading, active.utterance === utterance else { return }
      self?.reading = nil
      active.reply(finished)
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    complete(utterance, finished: true)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    complete(utterance, finished: false)
  }

  func speak(language: String, id: String, word: String, completion: FlutterResult? = nil) -> Bool {
    // Voice installation and language preferences may change while a chooser is open.
    guard Self.validWord(word), id.hasPrefix("com.apple."),
          voices(language: language).contains(where: { $0.identifier == id }),
          let voice = AVSpeechSynthesisVoice(identifier: id),
          Self.matches(id: voice.identifier, locale: voice.language, language: language)
      else { return false }
    let utterance = AVSpeechUtterance(string: word)
    utterance.voice = voice
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.8
    if reading != nil {
      stopReading()
    } else if synthesizer.isSpeaking || synthesizer.isPaused {
      synthesizer.stopSpeaking(at: .immediate)
    }
    if let reply = completion {
      reading = (utterance, reply)
      // Some unavailable voices produce no delegate events.
      DispatchQueue.main.asyncAfter(deadline: .now() + 85) { [weak self, weak utterance] in
        guard let utterance = utterance, self?.reading?.utterance === utterance else { return }
        self?.stopReading()
      }
    }
    synthesizer.speak(utterance)
    // Acceptance by the synthesizer does not confirm audible playback.
    return true
  }
}
