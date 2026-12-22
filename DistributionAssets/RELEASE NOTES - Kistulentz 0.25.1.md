# Kistulentz 0.25.1 — A Privacy Fix for Web Pages

Version 0.25.1 stops web pages you read into Kistulentz from contacting the internet.

## Fixed

- **Reading HTML no longer contacts the web.** When you added a saved web page or web archive to
  the Research Library, macOS could load the images and styles that page linked to. The same could
  happen with a damaged EPUB chapter, or an imported HTML document with unusual markup. Your
  writing was never sent, but those sites could see the request and your Mac's IP address.
  Kistulentz now keeps only a page's text and formatting before macOS reads it.
- **Fewer garbled characters.** Accents, curly quotes, and other special characters could turn into
  stray symbols in imported HTML documents, and in saved web pages that don't say how their text is
  encoded. They now come through correctly in many more pages.

## Changed

- **The Ollama button in Settings** now says **Use Ollama for AI Features**. It used to mention
  Polish, which always uses Kistulentz's own local rules and never AI.
- Lettered lists in imported HTML documents now become numbered lists instead of bulleted ones.

## Privacy and compatibility

All analysis remains local unless the author separately previews and approves an AI-backed
command. This universal application supports Apple silicon and Intel Macs running macOS
Sequoia 15 or later. This release is ad-hoc signed and not notarized by Apple, so the first launch
needs the "Open Anyway" steps in the First Open guide. Kistulentz does not update itself.
