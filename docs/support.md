# Kistulentz support

Need help, found a bug, or have an idea? Email [kistulentz@withsasquatch.com](mailto:kistulentz@withsasquatch.com).

It helps to include:
- your Kistulentz version and macOS version, and whether your Mac has Apple silicon or Intel
- what you did, what you expected, and what happened
- the exact error message, if there was one

Please don't send API keys, unpublished manuscripts, or other private material. **Kistulentz → Kistulentz System Check…** can export a report on your setup that leaves out your writing, file names, and keys.

## What you need

A Mac with Apple silicon or Intel, running macOS Sequoia 15 or later.

## Download and install

1. Open the [latest release on GitHub](https://github.com/beauregardhenry/kistulentz/releases/latest) and download the file ending in `.dmg`.
2. Open it and drag Kistulentz into the Applications folder.
3. Open Kistulentz from Applications.

Kistulentz isn't notarized by Apple yet, so macOS may block it the first time. If that happens:

1. Dismiss the warning.
2. Open **System Settings → Privacy & Security** and scroll to Security.
3. Click **Open Anyway** beside Kistulentz, then enter your Mac password and confirm.

After that, Kistulentz opens normally. You don't need to turn off Gatekeeper or use Terminal.

Kistulentz doesn't update itself. To update, quit Kistulentz, download the latest release, and replace the copy in Applications. macOS may ask you to approve the new version the same way.

## Turn AI features on

AI is optional. Readability guidance, spelling and grammar, **Polish**, and project reports all work without it.

- **OpenAI or Anthropic:** open **Kistulentz → Settings…**, paste your own API key, and click **Save key**. Your provider may charge you for what you use.
- **Ollama, on your own Mac:** install and open Ollama, then open **Kistulentz → Settings…** to see the models it finds. Choose one and click **Use Ollama for AI Features** (called **Use Ollama for Polish and Rewrite** in version 0.25.0 and earlier). Polish itself never uses AI.

To switch providers, use the menu in the editor toolbar that shows the current provider's name. Then select a passage and choose **Rewrite**, or choose **Deepen w/ AI** where it appears. You'll see what will be sent, and nothing goes until you confirm.

## Turn AI features off

There's no single off switch, because AI only runs when you ask for it and confirm. To make sure a provider can't be used, open **Kistulentz → Settings…** and click **Remove key** under OpenAI and Anthropic. If you use Ollama, also choose OpenAI or Anthropic in the toolbar menu. With no key saved, Kistulentz asks for one instead of sending anything.

## Where API keys are stored

Your keys are in the macOS Keychain on your Mac. They aren't saved in your documents or projects, and each key is sent only to its own provider.

## Where your documents are saved

- **Documents** are ordinary Markdown or text files, saved wherever you choose.
- **Projects** are normal folders of Markdown files, in the location you choose. Chapter order, planning notes, and snapshots are in a hidden `.kistulentz` folder inside the project, and recovery backups are in `.kistulentz-backups`. Keep both when you move or back up a project.
- **The Reference Library and Research Library** are in folders you choose.

Kistulentz doesn't back up or sync your work, so include these folders in your usual backup.

If Kistulentz closes unexpectedly, open it again and choose **Help → Draft Recovery…** to compare any unsaved work with the saved file.

## Privacy

The [privacy policy](https://software.withsasquatch.com/kistulentz/privacy/) explains what stays on your Mac and what the optional AI features send.
