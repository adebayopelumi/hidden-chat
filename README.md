# Hidden Chat

**An AI assistant only you can see.**

Hidden Chat is a native Mac app that listens to your calls, reads your screen and answers with Claude or ChatGPT, in a window that never appears in screen sharing, screenshots or recordings.

![Hidden Chat answering a question heard on a call](docs/screenshot.png)

Swift · AppKit · ScreenCaptureKit · Apple Speech · Vision · Claude API · OpenAI API

## Overview

On a call, looking something up means switching apps, typing out the question and reading the answer while people wait. If you're sharing your screen, everyone watches you do it.

Hidden Chat does the listening and reading for you. It transcribes both sides of the call, spots questions and requests as they're said, and streams an answer into a private window that screen sharing can't capture.

| 4,100 | 0 | 100% | 2 |
|:---:|:---:|:---:|:---:|
| lines of native Swift code | third-party libraries, only Apple frameworks | of speech and screen text recognised on the Mac | AI providers, switchable: Claude and ChatGPT |

## Invisible when you share your screen

![On your screen, Hidden Chat sits beside a document. In the screen share, that spot is empty.](docs/screen-share.png)

macOS leaves every Hidden Chat window out of screen capture, so your screen share, screenshots and recordings show what's behind it. It takes one AppKit setting, `window.sharingType = .none`, applied to every window the app opens: the chat, the question highlights, the area picker and its dialogs.

## Listen and auto-answer

<img src="docs/listen.png" width="620" alt="The chat window with numbered markers on the transcript, the detected question, the files Claude read, and the answer">

1. **Live transcript.** Your microphone ("Me") and the call's audio ("Them") are transcribed separately, on the Mac. The words appear in the typing box as they're spoken, so you can also edit them and press Enter.
2. **Question spotted.** A question, or a request like "write me a logistic regression model from scratch", is sent to the AI by itself.
3. **Uses your notes.** With Claude, it can search and read your files for context. It asks before writing a file or running a command.
4. **Answer streams in.** Formatted answers, with lists and code, appear word by word so you can start reading at once.

## Screen tools

![Watch screen outlines a question with a Solve button, Select area watches a dragged box, and Settings offers Claude or ChatGPT](docs/screen-tools.png)

- **Watch screen** reads the text on screen with Apple's on-device text recognition, outlines the questions it finds, and adds a **Solve** button beside each one.
- **Select area:** drag over part of the screen, such as a chat, a quiz or a document, and new questions that appear there are answered as they arrive. It always reads what's behind Hidden Chat, never Hidden Chat itself.
- **Your choice of AI:** pick Claude or ChatGPT and paste your own API key. Keys stay on the Mac, and requests go straight to the provider with no server in between.

## How it works

![Microphone and call audio go through speech recognition, the screen through text recognition. Both feed a detector that sends questions to Claude or ChatGPT, which streams the answer into the hidden window.](docs/how-it-works.png)

Audio is never uploaded. Only the question, the recent transcript and, when you use the screen tools, screen text or a screenshot go to the AI provider you chose.

## Engineering highlights

- **Faster, cleaner transcripts.** The app runs its own voice detection, with a noise floor that adapts to the room. It closes each sentence 0.8 s after the speaker stops, rather than waiting seconds for the recognizer, and is tuned so breaths don't split sentences. On a set of computer-voiced test recordings, the word error rate fell from 1.9–3.8% to 0%.
- **Knows a question from small talk.** It picks up questions and spoken requests ("write me…", "explain…"), and ignores everyday call phrases like "give me a second" or "tell me when you're ready". All 32 phrases in its test set are handled correctly.
- **Streaming answers.** Replies stream from Claude and OpenAI as they're generated (server-sent events over URLSession), so the first words show up while the rest is still being written. Press ⌘. to stop a long answer.
- **Safe access to files.** Claude gets 5 tools: search, list and read files (PDFs included), write a file, and run a command. Writing a file or running a command always waits for your approval.
- **Light on the Mac.** The screen is read only when it changes, at most once a second, and text recognition runs on the Mac. The call-audio capture asks for a tiny 2×2 video frame, so it costs almost nothing.
- **Private by design.** No server in between, and audio never leaves the Mac. See [Privacy](#privacy).

## Built with

| Part | Used for |
|---|---|
| **Swift and AppKit** | Custom dark interface, no web views |
| **ScreenCaptureKit** | Call audio and screen frames |
| **Apple Speech** (SpeechAnalyzer) | On-device live transcription |
| **Vision** | On-device text recognition |
| **AVFoundation** | Microphone capture and audio conversion |
| **PDFKit** | Lets Claude read PDF files |
| **Claude and OpenAI APIs** | Streaming, tool use, image input |

## Requirements

- macOS 26 or newer, on a Mac with Apple silicon
- An API key from [Anthropic](https://console.anthropic.com) or [OpenAI](https://platform.openai.com/api-keys). API use is billed by them, separately from a Claude or ChatGPT subscription.

## Install

### Download

1. Download `HiddenChat.zip` from the [latest release](../../releases/latest).
2. Unzip it and move **Hidden Chat** to your Applications folder.
3. Open it. macOS will say it can't verify the app, because it isn't signed with an Apple developer certificate yet. Click **Done**, then go to **System Settings › Privacy & Security**, scroll down, and click **Open Anyway**.

### Build it yourself

You need Apple's command line developer tools (`xcode-select --install`).

```bash
git clone https://github.com/adebayopelumi/hidden-chat.git
cd hidden-chat
./build.sh
open /Applications/HiddenChat.app
```

The build script installs the app in your Applications folder, and replaces it each time you rebuild. An app you build yourself opens without the warning.

## First run

1. Open **Settings** (⌘,), choose Claude or ChatGPT, paste your API key and click **Save**.
2. Allow the permissions when asked:
   - **Microphone**, for Listen.
   - **Screen & System Audio Recording**, for call audio, Watch screen and Select area. Turn on Hidden Chat in **System Settings › Privacy & Security › Screen & System Audio Recording**, then quit and reopen the app.

## Shortcuts

| Shortcut | Action |
|---|---|
| ⌘N | New chat |
| ⌘. | Stop the reply |
| ⌘L | Listen / stop listening |
| ⇧⌘S | Watch screen / stop watching |
| ⇧⌘A | Select an area / stop |
| ⌃⌘S | Open / close the menu |
| ⌘, | Settings |

## Tips

- **Wear headphones on calls**, so the microphone doesn't hear the other side a second time.
- **Speech language:** if Listen mishears you, try another English variant in **Settings › Speech recognition language**. Automatic picks the closest one for your region.
- **After rebuilding the app**, macOS forgets the Screen & System Audio Recording permission. Remove Hidden Chat from that list with **−**, add it again with **+**, then reopen it.

## Privacy

- Speech is turned into text on your Mac. Audio is never uploaded.
- When it answers, Hidden Chat sends your question, the recent transcript, and text or images from your screen (when you use Watch screen or Select area) to the provider you chose, Anthropic or OpenAI. Apart from macOS downloading its speech model once, it talks to no other servers.
- API keys are saved only on your Mac, in `~/Library/Application Support/HiddenWindow/config.json`, readable only by your user account.

## License

MIT. See [LICENSE](LICENSE).
