# PlayMore Collector

A Flutter mobile app that uses Moondream AI Vision to identify trading cards from multiple games and organize them into collections with a beautiful gallery interface.

## Features

- **Multi-Game Support**: Dedicated support for Magic: The Gathering, Pokémon TCG, Yu-Gi-Oh!, and more
- **AI Vision Recognition**: Uses Moondream AI to extract text and understand trading card images
- **Game-Specific Parsing**: Automatically detects and parses cards using game-specific AI queries
- **Smart Field Recognition**: Extracts game-appropriate fields (mana cost, HP, ATK/DEF, etc.)
- **Collections**: Organize cards into custom collections with preferred game types
- **Gallery View**: Beautiful grid layout to browse your card collections
- **Card Details**: Detailed view with full card information and game-specific fields
- **Camera Integration**: Capture cards directly or import from gallery
- **Local Storage**: All data stored locally using SQLite

## Screenshots

The app includes:
- Home screen with collection overview
- Camera screen with card frame overlay
- Collection gallery with card grid
- Card detail screen with full information
- Edit card screen for manual corrections

## Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Android Studio / Xcode for mobile development
- Camera permissions on device

### Installation

1. Clone the repository
2. Get your free Moondream API key from [https://console.moondream.ai/](https://console.moondream.ai/)
3. Add your API key to the `.env` file: `MOONDREAM_API_KEY=your_actual_api_key_here`
4. Run `flutter pub get` to install dependencies
5. Run `flutter run` to start the app

### Dependencies

- `http`: For making API calls to Moondream AI
- `flutter_dotenv`: For environment variable management
- `camera`: For camera functionality
- `image_picker`: For gallery image selection
- `sqflite`: For local database storage
- `provider`: For state management

## Usage

1. **Create Collections**: Start by creating a collection for your cards
2. **Add Cards**: Use the camera to capture cards or select from gallery
3. **Review Results**: Moondream AI will extract and parse card information using advanced vision capabilities
4. **Edit Details**: Manually edit any incorrectly parsed information
5. **Browse Gallery**: View your cards in organized collections

## Supported Card Games

### Magic: The Gathering
- **Fields**: Name, Mana Cost, Type, Power/Toughness, Rarity, Set, Description
- **Special Features**: Mana symbol recognition, creature stats, spell types

### Pokémon TCG
- **Fields**: Name, HP, Type, Stage, Rarity, Set, Weakness, Resistance, Retreat Cost
- **Special Features**: Evolution stages, type recognition, battle stats

### Yu-Gi-Oh!
- **Fields**: Name, Level/Rank, Attribute, Type, ATK/DEF, Rarity, Set, Archetype
- **Special Features**: Monster levels, attribute recognition, archetype detection

## Architecture

- **Models**: `TradingCard` and `Collection` data models with game-specific support
- **Services**: 
  - `DatabaseService` for storage
  - `MoondreamService` for AI vision recognition
  - `CardGameManager` for managing different game services
  - Game-specific services (`MagicTheGatheringService`, `PokemonTCGService`, `YuGiOhService`)
- **Providers**: `CardProvider` for state management with multi-game support
- **Screens**: Home, Camera, Gallery, Detail, and Edit screens

## Contributing

Feel free to submit issues and enhancement requests!

## License

This project is licensed under the MIT License.
