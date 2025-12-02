# Daily Recap Dashboard

A Flutter application that generates AI-powered daily recaps (daily stand ups) from your Pieces OS workstream summaries. The app connects to Pieces OS, retrieves your daily coding summaries, and uses Google Gemini AI to create comprehensive daily recaps with insights about your work, projects, collaborations, and reminders.

![App Demo](./media/daily_recap_demo.png)

## Features

- **Real-time Integration**: Connects to Pieces OS via WebSocket to receive workstream summaries in real-time
- **AI-Powered Recaps**: Uses Google Gemini AI to analyze summaries and generate structured daily recaps
- **Organized Information**: Displays daily recaps with:
  - Daily summary overview
  - People you worked with
  - Projects with status tracking (completed, in progress, not started)
  - Reminders and action items
  - Important notes and learnings
- **Local Caching**: Uses Hive for efficient local storage and caching of generated recaps
- **Modern UI**: Clean, card-based interface with Material Design 3
- **Regeneration**: Ability to regenerate recaps for any day
- **Cross-Platform**: Built with Flutter for iOS, Android, Web, Linux, macOS, and Windows

## Prerequisites

Before running this application, ensure you have:

1. **Flutter SDK** (3.8.1 or higher)
   - Install from [flutter.dev](https://flutter.dev/docs/get-started/install)

2. **Pieces OS** running on your machine
   - Download and install from [pieces.app](https://pieces.app)
   - The app connects to Pieces OS at `http://localhost:39300`

3. **Google Gemini API Key**
   - Get your API key from [Google AI Studio](https://makersuite.google.com/app/apikey)
   - The app uses the `gemini-2.5-flash-lite` model

4. **Pieces OS Client SDK for Dart**
    - <https://github.com/pieces-app/pieces-os-client-sdk-for-dart>

## Installation

1. **Clone the repository**

   ```bash
   git clone <repository-url>
   cd tracker_app
   ```

2. **Install Flutter dependencies**

   ```bash
   flutter pub get
   ```

3. **Generate Hive adapters** (if needed)

   ```bash
   flutter pub run build_runner build
   ```

4. **Set up environment variables**

   The app requires a Gemini API key. You can set it in one of the following ways:

   **Option 1: Using environment variable when running**

   ```bash
   flutter run --dart-define=GEMINI_API_KEY=your_api_key_here
   ```

   **Option 2: Create a `.env` file** (for development)

   ```bash
   echo "GEMINI_API_KEY=your_api_key_here" > .env
   ```

   Note: The current implementation uses `String.fromEnvironment('GEMINI_API_KEY')`, so you'll need to pass it via `--dart-define` when running.

## Running the Application

1. **Start Pieces OS**
   - Ensure Pieces OS is running on your machine
   - The app will connect to it automatically

2. **Run the Flutter app**

   ```bash
   flutter run --dart-define=GEMINI_API_KEY=your_api_key_here
   ```

## Project Structure

```
lib/
├── main.dart                    # Main application entry point and UI
├── models/
│   ├── daily_recap_models.dart  # Data models for daily recaps
│   └── daily_recap_models.g.dart # Generated Hive adapters
└── services/
    ├── daily_recap_service.dart # Service for generating AI recaps
    └── pieces_os_service.dart   # Service for Pieces OS integration

test/
├── daily_recap_service_test.dart
└── pieces_os_service_test.dart
```

## How It Works

1. **Connection**: The app connects to Pieces OS via WebSocket to receive workstream summaries
2. **Data Collection**: Summaries are grouped by day and cached locally
3. **AI Processing**: When viewing a day, the app sends summaries to Google Gemini AI
4. **Structured Output**: Gemini analyzes the summaries and returns structured JSON with:
   - Summary overview
   - People worked with
   - Projects and their status
   - Reminders
   - Notes
5. **Caching**: Generated recaps are cached using Hive to avoid regenerating the same content
6. **Display**: Recaps are displayed in a card-based UI with easy navigation

## Testing

Run the test suite:

```bash
flutter test
```
