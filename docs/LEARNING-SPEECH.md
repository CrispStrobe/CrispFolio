# Learn pronunciation

Choose **Device pronunciation** for a word, then select an identified device voice. The chooser identifies synthetic speech. Playback requires the app to be in the foreground when the user confirms the choice. The adapter checks the current offline voice list again before sending the chosen lemma. A removed voice causes playback to fail without selecting another voice. A language or locale offered by a system voice does not establish a historical pronunciation tradition. No licensed recordings or voice models ship with these adapters.

## Apple platforms

Both runners install the shared `apple/LearningVoice.swift` handler on the existing `crispfolio/learning_voice` channel. The iOS implicit engine uses its application registrar. The macOS window uses the Flutter view controller's engine. The UI chooses from currently available Apple voices with a matching language, showing each name and locale. Greek and Hebrew scholarly language tags use the same modern-language mappings as Android. Personal and novelty voices are filtered where the OS exposes those traits. The app never requests Personal Voice authorization.

Apple documents [on-device speech generation](https://developer.apple.com/documentation/avfoundation/speech-synthesis) and [available device voices](https://developer.apple.com/documentation/avfaudio/avspeechsynthesisvoice/speechvoices()). CrispFolio restricts the list to identifiers prefixed with `com.apple.` to avoid third-party providers. This conservative policy may omit a voice if identifiers change. A second lookup before speaking handles removed voices. Successful submission means the OS accepted the utterance. Silent mode, routing or unavailable audio can still prevent playback.

## Linux

Non-store Linux builds can invoke an existing [eSpeak NG](https://github.com/espeak-ng/espeak-ng#license-information) installation at `/usr/bin/espeak-ng`. eSpeak NG is an optional GPL-3.0-or-later system program. CrispFolio neither links it nor distributes its code or voices. The adapter is disabled by `FOLIO_STORE_BUILD=true`. No dependency or installer was added.

The [command-line interface](https://github.com/espeak-ng/espeak-ng/blob/master/src/espeak-ng.1.ronn) provides `--voices` and UTF-8 input through `--stdin`. The app checks available language tags again on each selection. It accepts a listed Greek or Ancient Greek voice for `grc`, and Hebrew or Biblical Hebrew for `hbo`. eSpeak NG language labels identify synthetic approximations. The program runs without a shell. The word travels over standard input, with length and control-character checks. Lookup and speech have separate time limits. An unavailable executable or a failed process returns the existing unavailable response.

## Verification

- Run `flutter test test/learning_voice_native_test.dart test/learning_speech_platform_test.dart` in the app. Add `--dart-define=FOLIO_STORE_BUILD=true` to exercise the Linux store guard.
- Run the RunnerTests scheme on each Apple platform for language filtering, input bounds and missing-voice behavior.
- For device acceptance, disable networking, open a linked word, select a matching installed voice, and check audible output. Repeat after changing voice installations, after resuming from the background and with an unsupported language. On Linux, also check the behavior when eSpeak NG is absent.

Local checking covered the pure Dart Linux adapter with simulated voice listings, actual missing-executable handling, disabled store mode, and both Xcode source registrations. Native Apple builds, real eSpeak NG playback and on-device audio remain unverified.

## Passage playback

Choose **Read aloud** in the reader toolbar or in the narrow-screen menu.
Select an edition and a voice. The range checkbox extends playback to the
chapter boundary or 50 passages, whichever comes first. Stop and Close cancel
pending speech. In parallel view, each edition starts at its aligned passage.

On the web, local browser voices appear alongside optional CrispASR Kokoro
voices for English, French, German and Spanish. The first use downloads about 146 MB for English
or 211 MB for German, with the runtime, model and English dictionary shared.
The [worker](../app/web/crispasr/reader.js) verifies the files and synthesizes
speech locally. Model files live in the browser's Cache Storage under
`folio-voices-v1`. The app's hard reset preserves these downloads.

On Android, iOS and macOS, the native player waits for the selected device
voice to complete each segment. Linux uses the installed eSpeak NG program.
Run the optional [browser smoke test](../tool/read_aloud_smoke.mjs) with the
site root as its argument to verify non-silent audio and cached voice reuse.

## Asset manager

Open Settings → Asset manager or the storage icon in Read aloud. Search by
model name, backend or language. Combine the language, task, GGUF, installed
and read-aloud filters. Open a row to inspect file URLs, sizes and checksums.
A voice download includes its missing dictionaries and shared model. Removing
a voice leaves the shared files available. The Installed filter lists each
file separately. Turn off Read aloud to see shared files.

The [asset list](../app/assets/crispasr.json) combines the CrispASR registry
and CrisperWeaver catalogue. Files with the same digest share one entry.
Only the Read aloud subset runs in the browser reader. Other downloads are
available for storage and reuse. Native file paths are shown in the details.

Run `python3 tool/build_crispasr_catalog.py` to replay the pinned sources.
Use `--refresh` to resolve updated Hugging Face metadata, review the diff,
and run `python3 -m unittest discover -s tool -p test_build_crispasr_catalog.py`.
