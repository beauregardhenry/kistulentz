# Kistulentz Privacy

Last updated December 21, 2026.

Kistulentz is local-first. It has no user accounts, advertising, analytics, telemetry, or third-party crash reporting. The developer never receives your writing unless you send it yourself.

## Data kept on the Mac

Markdown documents, projects, project recovery snapshots, EPUB reference analysis, research-library indexes, attachments copied into a library, OCR results, revision history, and publication exports are stored in locations chosen by the author or inside the relevant project. Kistulentz does not sync them. If an author chooses a folder that iCloud Drive or another service syncs, that service handles the copies.

Kistulentz also keeps some data of its own on the Mac:

- **Draft recovery copies.** While a document has unsaved changes, a copy of its text is kept in Kistulentz's Application Support folder in case the app stops unexpectedly. The copy is removed after the work is saved, or when the author resolves or discards it.
- **Declined suggestions.** So that a declined suggestion stays hidden, Kistulentz stores the short passage it applied to, with a few words on either side, in local macOS preferences.
- **Writing history.** Your Writing Growth keeps daily and monthly counts of words, findings, and accepted or declined suggestions in local macOS preferences. It does not store the writing itself.
- **Settings and add-ons.** App settings are stored in local macOS preferences. Added fonts and the optional English structural-analysis pack are stored in the Application Support folder. The pack's cached EPUB structure profiles remain in the author-chosen Reference Library.
- **API keys.** OpenAI and Anthropic API keys are stored in the macOS Keychain. Kistulentz does not place them in projects, exported books, or reference libraries.

## Optional AI features

Kistulentz works without AI, and never sends writing to an AI provider on its own. The AI features are **Rewrite**, **Deepen w/ AI**, and AI craft examples from the Reference Library. Each one uses the provider the author has selected: OpenAI or Anthropic with the author's own API key, or Ollama running on the Mac.

Every AI request opens a preview first. It shows the provider, model, and destination, along with the exact instructions and text that will be sent. Depending on the feature, that text can be a selected passage, a chapter, or a whole manuscript, plus the project style guide and excerpts from reference books. The author can edit or redact the text, and can leave out an optional style guide or reference material. Nothing is sent until the author confirms.

- **OpenAI and Anthropic** receive the material confirmed in the preview, directly from the Mac. The API key is sent only to its own provider, to authenticate the request. The provider handles the material under its own terms and privacy policy.
- **Ollama** receives the material at `localhost:11434` on the same Mac. If an author has set up Ollama to use one of its cloud models, Ollama itself may send the request on. Choose a model downloaded to the Mac to keep it local.

**Polish**, readability guidance, De-stink reviews, and automatic manuscript reports run on the Mac without an AI provider.

## Other network requests

Kistulentz also uses the network in these cases:

- **Test Connection** in Settings sends the saved API key and selected model name to that provider. It sends no writing.
- Kistulentz Settings and System Check look for Ollama on the same Mac. Confirming a recommended-model download asks Ollama to download that model.
- A DOI lookup sends the entered DOI to Crossref.
- An ISBN lookup sends the entered ISBN to Open Library.
- Confirming the English pack download gets an architecture-specific runtime and Benepar model from a Kistulentz GitHub release. It uploads no writing.
- Adding a saved web page or web archive to the Research Library reads its text using macOS. While doing so, macOS may load images or styles that the page links to from their original websites. The same can happen with a damaged EPUB chapter that links to online images. No writing is sent.

As with any internet connection, a service that is contacted can see the Mac's IP address.

Benepar parsing, local OCR, project migration and recovery, local revision scans, and publication exports do not contact an AI provider. The installed English pack runs offline and receives text only through a local child process. Importing an HTML document as Markdown does not download its remote images. Kistulentz does not automatically upload complete EPUB files, complete projects, or complete reference libraries.

Publication submission folders include a shareable Markdown report, PDF report, package manifest, and checksum list. These diagnostics intentionally omit manuscript prose and excerpts. External-validator output is summarized rather than copied into the shareable report because another tool could echo publication content.

## Control and deletion

Authors control their Markdown, project, library, backup, and export files through Finder. Deleting those files removes that local data. API keys, added fonts, and the English language pack can be removed in Kistulentz Settings.

Uninstalling the app does not delete author-created documents or libraries. It also leaves the app's own preferences, Keychain items, and Application Support folder (`~/Library/Application Support/Kistulentz`). Remove any API keys in Settings before deleting the app. Before deleting the Application Support folder, check that no unsaved work is waiting in **Help → Draft Recovery…**.

## Contact

Email privacy questions to [kistulentz@withsasquatch.com](mailto:kistulentz@withsasquatch.com). Please don't send private writing, reference books, or API keys.
