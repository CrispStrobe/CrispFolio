# Questions about using CrispFolio

### Why can I find a title but no passages?

The library filter searches the catalogue. **Search** works on installed editions. Wait for indexing to complete, check the selected scope and try a word visible in the edition. See [the Greek example](TRY_IT.md#3-greek-lemma-search).

### Why does a lemma search skip a text?

The edition may lack lemmas. Check a printed form first and inspect the available layers. Report the skipped edition separately from eligible editions with zero matches.

### Why do the totals differ?

One passage may contain several matches. An exact spelling and a folded form also select different evidence. Record the query and scope before comparing [counts](METHODOLOGY.md).

### Why did the vowels disappear when I copied the text?

A font can supply visible signs without changing the source string. Compare the same word with the font disabled. See [the distinction between shaping and stored marks](FONTS.md).

### Why is an advertised model missing?

Check the [browser model list](MODELS.md), available storage, build and [licence tier](CORPUS_LICENCE_TIERS.md). A desktop executable cannot be installed by downloading its weights in the browser.

### Why is my library empty in another browser or in MCP?

Check the profile, site, device, user and `FOLIO_HOME`. For MCP compare `list_texts` with `folio texts`. Back up private material before clearing site storage or changing profiles. See [platforms](PLATFORMS.md).

### Can I use a scan without sending it to a recognition provider?

Use [local browser OCR](WEB_OCR.md) with an image file or a configured [native recognizer](LOCAL_OCR.md). Initial asset downloads still require connectivity. A remote model or IIIF host involves other requests. See [privacy](PRIVACY.md).

### What should accompany a report?

Give a minimal example, the precise edition or model, a query or sequence of steps and a checkable alternative. See [testing](TESTING.md) and [citing results](CITING.md).
