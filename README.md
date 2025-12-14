# Books Audio Recorder

A macOS app that captures audio from Apple Books and saves it as M4A files, automatically naming them based on the currently open book.

## Features

- 🎙️ Records system audio from the Books app
- 📚 Automatically detects the current book title for file naming
- 💾 Saves recordings as high-quality M4A files
- 📁 Customizable save location
- ⏱️ Real-time recording duration display
- 🔒 Proper permission handling for Screen Recording and Accessibility

## Requirements

- macOS 13.0 (Ventura) or later
- Apple Books app

## Permissions

The app requires the following permissions:

1. **Screen Recording** - Required to capture audio from the Books app
2. **Accessibility** - Required to detect the currently playing book title

## Installation

1. Download the latest DMG from the [Releases](../../releases) page
2. Open the DMG and drag BooksAudioRecorder to your Applications folder
3. Launch the app and grant the required permissions when prompted

## Usage

1. Open a book in Apple Books
2. Launch Books Audio Recorder
3. Click "Start" to begin recording
4. Click "Stop" when finished
5. Your recording will be saved to the configured location (default: `~/Music/Books Recordings/`)

## Building from Source

1. Clone the repository
2. Open `BooksAudioRecorder/BooksAudioRecorder.xcodeproj` in Xcode
3. Build and run (⌘R)

## License

MIT License - feel free to use and modify as needed.
