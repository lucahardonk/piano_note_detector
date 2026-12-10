# Piano Note Detector

A Flutter app that connects to a MIDI piano and shows the notes being played, chords included, in real time on a grand staff, with a metronome that ticks on the piano itself.

![Type: Personal experiment](https://img.shields.io/badge/Type-Personal%20experiment-blue)
![Status: Working prototype](https://img.shields.io/badge/Status-Working%20prototype-orange)
![Category: Software](https://img.shields.io/badge/Category-Software-purple)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart 3.7](https://img.shields.io/badge/Dart-3.7-0175C2?logo=dart&logoColor=white)
![MIDI](https://img.shields.io/badge/MIDI-USB%20%2F%20Bluetooth-black)

![Piano Note Detector poster: MIDI piano keys and the notes drawn on a treble and bass staff](project_poster.png)

## 📚 Contents

- [Project Description](#project-description)
- [How it works](#operation)
- [Technology and engineering decisions](#technology)
- [Project structure](#structure)
- [File guide](#files)
- [Installation and setup](#setup)
- [Authors and contributions](#authors)
- [Future work](#future)

<a id="project-description"></a>
## 🎯 Project Description

I built this app to **see what I am playing** on a MIDI piano without needing a screen-based score. Every key I press appears immediately as a note on a grand staff (treble and bass clef), so I can connect what my hands do with how it is written.

It also includes a **metronome that sends its clicks back to the piano**, so the keyboard itself ticks instead of the phone.

<a id="operation"></a>
## ⚙️ How It Works

1. **Auto-connect.** Every second the app looks for MIDI devices (USB or Bluetooth) and connects to the first one it finds. Until then it shows *"Waiting for MIDI piano connection..."*.
2. **Reading the keys.** Each key press arrives as a MIDI message: a **Note On** (`0x90`) with the note number and velocity, and a **Note Off** (`0x80`, or Note On with velocity 0) when the key is released.
3. **Note names.** The note number becomes a name with its octave, e.g. MIDI 60 → `C4` (octave = n ÷ 12 − 1).
4. **Drawing.** All the keys currently held are drawn as green noteheads on the grand staff, so **chords** appear stacked. The text below shows the last event, e.g. *"Note ON: E4 (MIDI 64)"*.
5. **Metronome.** At 120 BPM the app sends a short Note On / Note Off (note 100) to the piano, which plays the click with its own sound.

<a id="technology"></a>
## 🛠️ Technology and Engineering Decisions

| Technology or component | Role in this build | What I personally did |
| --- | --- | --- |
| Flutter / Dart 3.7 | Cross-platform app (Android, iOS, desktop, web targets) | Wrote the whole app in [`lib/main.dart`](lib/main.dart) |
| `flutter_midi_command` | MIDI device discovery, input and output | Polling for devices, parsing Note On/Off, sending metronome clicks |
| `CustomPainter` | Draws the grand staff and the notes | Mapped each note name to a vertical position on the treble or bass staff |
| Bravura font (SMuFL) | Real music symbols | Used it for the G clef, F clef and noteheads |

### 🔍 Engineering Spotlight: MIDI instead of audio

**Why I used it:** detecting notes from a microphone is hard, especially for chords. A MIDI piano already sends exact information (which key, when it is pressed and released, how hard), so the app can show chords reliably and with no latency.

**Implementation:**
- The app keeps a list of **active notes**: Note On adds a note, Note Off removes it. This is why chords and held notes stay on the staff for as long as the keys are down.
- The same MIDI connection is used **in the opposite direction** for the metronome, so the tick comes from the piano's speakers and stays in sync with what you hear.
- `pitch_detector_dart` and `record` are already in `pubspec.yaml` for a future microphone mode, but they are not used yet.

<a id="structure"></a>
## 🔧 Project Structure

```
MIDI piano ──USB / Bluetooth──▶ flutter_midi_command ──▶ Note On / Off parser ──▶ active notes
     ▲                                                                              │
     └──────── metronome clicks (Note On/Off, note 100) ◀── Timer (120 BPM)          ▼
                                                                         StavePainter (grand staff)
```

<a id="files"></a>
## 📁 File Guide

| File or folder | Why open it? |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | The whole app: MIDI connection, note parsing, metronome and staff drawing |
| [`pubspec.yaml`](pubspec.yaml) | Dependencies and assets (Bravura font, tick sound) |
| [`assets/fonts/Bravura.otf`](assets/fonts/Bravura.otf) | SMuFL music font for clefs and noteheads |
| `android/`, `ios/`, `linux/`, `macos/`, `windows/`, `web/` | Standard Flutter platform projects |
| `project_poster.png` | Project poster |

<a id="setup"></a>
## 🚀 Installation and Setup

**Requirements:** Flutter SDK with Dart ≥ 3.7.2, and a MIDI keyboard connected over USB (OTG on Android) or Bluetooth MIDI.

1. **Prepare:**
   ```bash
   git clone https://github.com/lucahardonk/piano_note_detector.git
   cd piano_note_detector
   flutter pub get
   ```
2. **Configure:** connect the piano to the phone or computer. On mobile, grant the Bluetooth permissions if you use Bluetooth MIDI.
3. **Run:** `flutter run`
4. **Verify:** the text changes to *"Connected to &lt;device&gt;"*, the piano starts ticking at 120 BPM, and pressing a key draws a green note on the staff.

<a id="authors"></a>
## 👤 Authors and Contributions

- **Luca Hardonk** designed and wrote the app.
- Music symbols: the [Bravura](https://github.com/steinbergmedia/bravura) font by Steinberg (SMuFL).

<a id="future"></a>
## 🔭 Future Work

- **What I'd add:**
  - **Microphone pitch detection** with the packages already included, so the app also works with an acoustic piano.
  - **Metronome controls:** the BPM list (50–200) is already in the code but not yet exposed in the UI, so the tempo is fixed at 120.
- **What I'd do differently:** the staff only places natural notes from C2 to C6, so sharps/flats and very low or high notes are not drawn yet. Accidentals and ledger lines are the next step for a real score view.
