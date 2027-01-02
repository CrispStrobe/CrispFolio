# Pronunciation & Read Aloud

CrispFolio supports offline **Device pronunciation** for individual study words and **Read aloud** for continuous passage playback. Synthetic system voices provide practical approximations — they do not represent reconstructed historical pronunciation traditions.

---

## 1. Word Pronunciation (Study & Learn)

Open any word’s details and tap **Device pronunciation**, then pick an available offline device voice.

- **iOS & macOS:** Lists installed on-device Apple system voices (`com.apple.*`) matching the word’s language (excluding novelty and Personal Voices).
- **Android:** Uses installed offline system TTS voices matching the language.
- **Linux (open builds):** Uses an existing system installation of [eSpeak NG](https://github.com/espeak-ng/espeak-ng) (`/usr/bin/espeak-ng`, optional GPL-3.0-or-later program not bundled by CrispFolio; disabled in store builds).

If a previously selected voice is removed from the OS, playback fails cleanly rather than silently switching voices.

---

## 2. Passage Playback (**Read aloud**)

1. Open any text and choose **Read aloud** from the reader toolbar (or the overflow menu on narrow screens).
2. Select the **Edition** and **Voice**.
3. Optionally enable the **Range** checkbox to continue automatically to the chapter boundary (up to 50 passages). In parallel view, each edition starts at its aligned passage.
4. Tap **Stop** or **Close** at any time to cancel pending playback.

The first choices are your installed device voices. Apple platforms use
system speech. The browser lists local voices, Android lists offline voices,
and Linux can use eSpeak NG. For historical texts, `el` indicates a modern
Greek device voice and `he` a modern Hebrew voice.

The browser also runs Kokoro, Pokka, Pokka Mini and Arabic Tiny-Voca.
Choose the model, then select a speaker when the model offers more than one.
The download button shows the combined size of missing files.

Direct desktop packages for macOS and Linux include a separate CrispASR
speech helper. Available voices depend on the helper's compiled backends,
the text language and the audio player. Linux requires `libgomp1`,
`libgfortran5` and `pw-play`, `paplay` or `aplay`. macOS uses `afplay`.
Windows can use an external helper with `ffplay.exe`.
Non-store desktop builds accept absolute paths in `CRISPASR_EXECUTABLE`
and `CRISPFOLIO_AUDIO_PLAYER`. Both must be executable.

### Optional Ancient Greek model

In direct macOS and Linux packages, open **Read aloud → Asset manager**
and choose **Ancient Greek → MMS**. Select **Download** to review the
sources and install the voice. **Import** accepts an existing verified
`grc.cfvoice`. Return to the reader and choose **CrispASR · MMS · grc**.

The download retrieves four files (995,031 bytes) directly from a pinned
revision. CrispFolio verifies each digest, converts the data on this device
and checks the resulting 2,217,601-byte voice before replacing a local copy.
The source files stay in memory. Removing the voice deletes the conversion.

[Ampixa Labs](https://huggingface.co/ampixa/sanoTTS/blob/a72e8fba9d1e9bc84433d95403f8ab37463de577/mms-grc-nano/README.md)
distilled this model from [Meta MMS](https://huggingface.co/facebook/mms-tts-grc).
Use is noncommercial under CC BY-NC 4.0. See the [decoder credits](https://huggingface.co/ampixa/sanoTTS/blob/a72e8fba9d1e9bc84433d95403f8ab37463de577/universal-mms-s128/README.md).
No voice weights ship with the application.

Direct builds compile the [optional CrispASR CPU backend](https://github.com/CrispStrobe/CrispASR/tree/4ec16f442afdaf52e4662c449b687e33199fee07/examples/grc-voice)
as `crispasr-grc`. An explicit `CRISPASR_EXECUTABLE` override must expose
`mms-grc` itself. The web and store editions do not run the desktop helper.

### Check a direct macOS build

To build the universal app from a selected ref, use **Release → Run workflow**
and enable `macos_only`. The workflow uses a single hosted Mac. It skips
the store, iOS, CLI and web builds and leaves existing releases unchanged.
Download the `crispfolio-macos-universal` artifact and expand the inner zip.
The package uses an ad hoc signature. It has no Developer ID notarization.

For a playback check, open an Ancient Greek passage, install the voice,
restart the app and search for `mms-grc` with **Read aloud** and **Installed**
selected. Disconnect from the network and play the passage. Stop playback
during a longer reading and verify that the next passage does not start.

---

## 3. Managing Voice & Model Assets (**Asset manager**)

Open **Settings → Asset manager** (or tap the storage icon inside **Read aloud**) to manage downloaded voice and model files:

- Search by model name, backend, or language, and combine **Language**, **Task**, **GGUF**, **Installed**, and **Read aloud** filter chips.
- Tap any row to inspect file URLs, sizes, local paths, and SHA-256 checksums.
- Downloading a voice automatically fetches its shared runtime/dictionary files; removing one voice leaves shared files intact for other installed voices.
