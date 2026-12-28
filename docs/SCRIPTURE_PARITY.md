# Reading plans and comparative study

Open the reader menu and choose **Reading plan**. Select the number of days.
The plan follows the sections in your edition, so a short edition may need
fewer days. Continue reading opens the first unfinished day. Mark it as read
with the checkbox or use the repeat button to record another reading.

The progress bar shows where you are in a section. Minutes remaining are an
estimate based on word count. Only the checkbox and repeat button record
completion. The plan stays on this device. **Copy progress** places a copy
on the clipboard. Open **Import progress** on the receiving device, paste
the copy and check the number of completed days before choosing **Replace**.
The app checks both the edition and every day’s passage range. Replacing an edition with different bytes invalidates its
progress, even if the title matches.

**Comparative reading topics** groups Bible and Quran passages under
creation, mercy, justice, hospitality and flood. Each citation uses the
numbering of the named edition. Selecting a missing edition shows the size and licence before download. These suggestions identify a subject for
comparison. They make no claim of historical influence.

Edition information shows how the recorded licence relates to each use.
Check the edition, territory and provider terms before relying on it.
The local passage provider requires exact range endpoints. The audio cue
validator checks edition and recording identities, timestamps and token
bounds. Playback and recording permissions are separate work.

## Command line

    ./folio usage sblgnt
    ./folio plan sblgnt --days=30
    ./folio themes creation

## Tests

    dart test packages/folio_core/test/reading_parity_test.dart
    dart test packages/folio_tools/test/reading_parity_commands_test.dart
    cd app && flutter test test/reading_plan_test.dart
