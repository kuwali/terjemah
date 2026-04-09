# Terjemah

A macOS menu bar app that translates selected text using a local LLM — no internet required, no API keys, fully private.

> **Terjemah** (Indonesian/Malay) — *translation*

---

## Demo

Select any text → press your hotkey → get an instant translation in a floating popup.

---

## Features

- **Lives in the menu bar** — lightweight, always available
- **Global hotkey** — default double `Cmd+C`; fully customizable
- **Local LLM** — powered by [PLaMo-2-Translate](https://huggingface.co/pfnet/plamo-2-translate), runs entirely on your Mac
- **Apple Silicon optimized** — uses MLX for fast, efficient inference
- **16 languages** — Japanese, English, Chinese, Korean, French, German, and more
- **Configurable precision** — 4bit, 8bit, or bf16 (default: bf16)
- **Live status** — shows download progress, model loading, and server readiness

---

## How It Works

Terjemah wraps [`plamo-translate-cli`](https://github.com/pfnet/plamo-translate-cli) by the [Preferred Networks (PFNet)](https://www.preferred.jp) team. On launch, it starts `plamo-translate server` as a background process, which loads the model once and keeps it resident in memory. When you trigger the hotkey, the app copies your selected text, sends it to the local server, and shows the translation in a floating popup.

```
Selected text
     ↓  (hotkey)
plamo-translate server (localhost, MLX)
     ↓
Translation popup
```

---

## Requirements

- macOS 13 or later
- Apple Silicon Mac (M1/M2/M3/M4)
- [`uv`](https://github.com/astral-sh/uv) package manager
- `plamo-translate` installed via uv

---

## Setup

### 1. Install uv

```sh
brew install uv
```

### 2. Install plamo-translate

```sh
uv tool install -p 3.12 plamo-translate --with torch
```

### 3. Build & Run

Open `Terjemah.xcodeproj` in Xcode, select **My Mac** as the destination, and hit **⌘R**.

On first launch:
- Grant **Accessibility** permission when prompted (required for the global hotkey)
- The app will download the PLaMo-2-Translate model (~5–20 GB depending on precision) and start the server automatically

---

## Usage

| Action | Result |
|---|---|
| Select text → press hotkey twice | Translation popup appears |
| Click menu bar icon | Status + settings |
| Menu bar → Settings… | Change hotkey, language, precision |

**Default hotkey:** double `Cmd+C` (first press copies, second triggers translation)

---

## Settings

| Setting | Options | Default |
|---|---|---|
| Hotkey | Any key combo | `⌘C ×2` |
| Double-tap | On / Off | On |
| Translate to | 16 languages | English |
| Model precision | 4bit / 8bit / bf16 | bf16 |

> Changing precision requires restarting the app.

---

## Resource Usage

| Precision | RAM | Quality |
|---|---|---|
| 4bit | ~5–6 GB | Good |
| 8bit | ~10 GB | Better |
| bf16 | ~20 GB | Best |

RAM is used only while the app is running. CPU/GPU usage is near zero when idle between translations.

---

## Supported Languages

**Stable:** English, Japanese, Japanese (easy)

**Experimental:** Chinese, Taiwanese, Korean, Arabic, Italian, Indonesian, Dutch, Spanish, Thai, German, French, Vietnamese, Russian

---

## Credits

- **[PLaMo-2-Translate](https://huggingface.co/pfnet/plamo-2-translate)** — the translation model powering this app, developed by [Preferred Networks (PFNet)](https://www.preferred.jp)
- **[plamo-translate-cli](https://github.com/pfnet/plamo-translate-cli)** — the CLI tool by the PFNet team that inspired this project and handles all model serving

Terjemah is essentially a native macOS UI layer on top of their excellent work. All translation capability belongs to the PFNet team.

---

## License

MIT
