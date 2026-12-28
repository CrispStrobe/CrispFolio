import AVFoundation
import Foundation
#if os(macOS)
import FlutterMacOS
#else
import Flutter
#endif

/// Shared by the iOS and macOS runners. Flutter invokes the handler on the UI thread.
final class LearningVoice {
  private lazy var synthesizer = AVSpeechSynthesizer()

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

  func speak(language: String, id: String, word: String) -> Bool {
    // Voice installation and language preferences may change while a chooser is open.
    guard Self.validWord(word), id.hasPrefix("com.apple."),
          voices(language: language).contains(where: { $0.identifier == id }),
          let voice = AVSpeechSynthesisVoice(identifier: id),
          Self.matches(id: voice.identifier, locale: voice.language, language: language)
      else { return false }
    let utterance = AVSpeechUtterance(string: word)
    utterance.voice = voice
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.8
    if synthesizer.isSpeaking || synthesizer.isPaused {
      synthesizer.stopSpeaking(at: .immediate)
    }
    synthesizer.speak(utterance)
    // Acceptance by the synthesizer does not confirm audible playback.
    return true
  }
}
