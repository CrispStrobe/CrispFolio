# Reading Plans, Comparative Topics & Usage Screening

CrispFolio includes offline reading plans, comparative Bible/Quran topic guides, and edition rights screening in both the Reader App and the CLI/MCP server.

---

## 1. Multi-Day Reading Plans (`folio plan`)

### In the Reader App
1. Open an installed edition, open the reader menu, and select **Reading plan**.
2. Choose the number of days (`1`–`366`). Plans follow the edition’s actual section structure (so short works may use fewer days).
3. Tap **Continue reading** to jump to your first unfinished day. Mark a day complete with the checkbox, or tap **Repeat** to log another reading.
4. Track your section progress bar and estimated minutes remaining (calculated from word count).

### Moving Progress Between Devices
Reading plans stay private on your device. To transfer progress:
1. Tap **Copy progress** on the source device.
2. Open **Import progress** on the target device, paste the payload, verify the completed-day count, and choose **Replace**.

CrispFolio verifies both the edition identity and exact passage ranges; replacing an edition with different bytes invalidates stale progress rather than mapping it onto mismatched passages.

### On the Command Line (`folio plan` / MCP `reading_plan`)

```sh
folio plan sblgnt --days=30
folio plan wlc --days=180 --json
```

---

## 2. Comparative Reading Topics (`folio themes`, `folio topics`)

Comparative topics group related passages across Bible and Quran editions under shared themes (such as **creation**, **mercy**, **justice**, **hospitality**, and **flood**).

- Citations always use the named edition’s own numbering.
- Selecting a not-yet-installed edition displays its download size and licence before downloading.
- Shared topics are editorial study groupings only — they make no claim of quotation or historical dependence.

```sh
# List all comparative topics, or inspect one topic
folio themes
folio themes creation

# Find comparative topics linked to a specific installed edition or passage
folio topics --text=sblgnt --ref=JHN.1.1
```

---

## 3. Licence & Usage Screening (`folio usage`)

Check how an installed edition’s recorded licence applies to local reading, export, or external providers **without transmitting any text**:

- **In the Reader App:** Open **Edition information** on any book to inspect its licence, attribution, and permitted uses.
- **On the Command Line (`folio usage` / MCP `edition_usage`):**
  ```sh
  folio usage sblgnt
  folio usage sblgnt --provider=local --json
  ```

Always verify jurisdiction-specific and provider-specific terms before redistributing third-party editions. See [Licence Tiers & Rights](CORPUS_LICENCE_TIERS.md) for how CrispFolio classifies downloadable texts.
