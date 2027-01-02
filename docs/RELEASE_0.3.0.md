# CrispFolio 0.3.0

[Open the reader](https://crispstrobe.github.io/CrispFolio/) · [Compare the Vulgate and Luther at Genesis 1:1](https://crispstrobe.github.io/CrispFolio/#/read/vulgata,luther/GEN.1.1)

## Parallel reading

- Choose editions from the column headings. Switch a translation or swap columns while keeping your place.
- Open a shared comparison on a new device and download the available editions together.
- Choose the translation and alignment method for word-by-word reading. Edition glosses have their own display control.

## Study and sources

- Reorder, collapse or hide study sections and jump to a section using the menu. Each study preset keeps its own layout.
- Open Lane at the Arabic headword. Possible dictionary matches and suggested analyses have separate sections.
- Inspect Latin morphology, dictionary articles and optional sentence glosses. Compare readings and open linked manuscript regions.
- Browse installed texts, dictionaries and notes. Check model sources and requirements in the model catalogue. Optional models and third-party texts are separate downloads.

The Linux desktop and CLI archives include the [CrispNLP helper](https://github.com/CrispStrobe/CrispFolio/blob/v0.3.0/docs/crispnlp.md) from Linux preview 11. The web reader uses the matching WebAssembly runtime for Latin and Arabic. Select an Arabic word to compare its morphology with predicted sentence syntax. Other desktop builds can use an external helper through `CRISPNLP_EXECUTABLE`.

## Installation

The browser reader can reopen installed texts offline after the initial download. Use the archive for your platform for a native installation. CLI archives contain the command-line reader. Check each download against the published SHA-256 checksums.

Both macOS app archives named `macos-arm64` include Intel and Apple Silicon binaries. The separate CLI archives are architecture-specific. For Android, use the APK for installation. The app bundle is for packaging.

Android packages use a development signing key. Back up your library before changing installations, since Android can reject updates signed with another key. The iOS archive requires signing before installation. The macOS builds are not notarized. Store variants restrict the available catalogue and are intended for packaging and testing.
