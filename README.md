# Aka & Mat

Application Flutter multi-jeux (échecs, dames et sudoku), sans publicité, avec niveaux de difficulté, entraînement et sauvegarde locale.

## Jeux et fonctionnalités présents dans `lib/`

* **Échecs** : `chess_game_screen.dart`, `chess_board_view.dart`, `chess_training_screen.dart` et `advanced_chess_engine.dart`.
* **Dames** : `checkers_game_screen.dart`, `checkers_board_view.dart`, `checkers_training_screen.dart` et `checkers_engine.dart`.
* **Sudoku** : `sudoku_game_screen.dart`, `sudoku_engine.dart` et `sudoku_help_screen.dart`.
* **Navigation, difficulté et thème** : `main.dart`, `game_menu_screen.dart`, `difficulty.dart`, `common_widgets.dart` et `theme.dart`.
* **Historique et persistance locale** : `history_screen.dart` et `save_store.dart`.
* **Sans publicité** : aucune régie publicitaire ni tracker tiers intégré.

## Assets présents

* `assets/chess.jpg`
* `assets/icon/aka.jpg`
* `assets/icon/aka.png`

## Structure du dépôt

```text
aka_et_mat/
├── assets/
│   ├── chess.jpg
│   └── icon/
│       ├── aka.jpg
│       └── aka.png
├── lib/
│   ├── main.dart
│   ├── theme.dart
│   ├── difficulty.dart
│   ├── common_widgets.dart
│   ├── game_menu_screen.dart
│   ├── save_store.dart
│   ├── history_screen.dart
│   ├── advanced_chess_engine.dart
│   ├── chess_board_view.dart
│   ├── chess_game_screen.dart
│   ├── chess_training_screen.dart
│   ├── checkers_engine.dart
│   ├── checkers_board_view.dart
│   ├── checkers_game_screen.dart
│   ├── checkers_training_screen.dart
│   ├── sudoku_engine.dart
│   ├── sudoku_game_screen.dart
│   └── sudoku_help_screen.dart
├── android/
├── ios/
├── linux/
├── macos/
├── web/
├── windows/
├── test/
└── pubspec.yaml
