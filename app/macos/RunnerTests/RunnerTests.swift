import Testing

struct RunnerTests {
  @Test func voiceRequiresAnAppleIdentifierAndExactPrimaryLanguage() {
    #expect(LearningVoice.matches(id: "com.apple.voice.demo", locale: "el-GR", language: "el"))
    #expect(!LearningVoice.matches(id: "com.apple.voice.demo", locale: "el-GR", language: "en"))
    #expect(!LearningVoice.matches(id: "com.apple.voice.demo", locale: "he-IL", language: "h"))
    #expect(!LearningVoice.matches(id: "com.apple.voice.demo", locale: "el-GR", language: ""))
    #expect(!LearningVoice.matches(id: "org.example.voice", locale: "el-GR", language: "el"))
  }

  @Test func onlyShortPlainWordsCanBeSpoken() {
    #expect(LearningVoice.validWord("λόγος"))
    #expect(!LearningVoice.validWord("   "))
    #expect(!LearningVoice.validWord("line\nbreak"))
    #expect(!LearningVoice.validWord(String(repeating: "α", count: 513)))
  }

  @Test func missingVoiceNeverFallsBackToDefault() {
    let service = LearningVoice()
    #expect(!service.speak(language: "el", id: "org.example.missing", word: "λόγος"))
  }
}
