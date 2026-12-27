import 'package:flutter/material.dart';
import 'theme.dart';

class SudokuHelpScreen extends StatelessWidget {
  const SudokuHelpScreen({super.key});

  static const List<(String, IconData, String)> _sections = [
    (
      'Le but du jeu',
      Icons.flag,
      'Remplis la grille de 9×9 cases avec les chiffres de 1 à 9, de sorte que chaque '
          'ligne, chaque colonne et chaque bloc de 3×3 contienne tous les chiffres, '
          'sans doublon. Chaque grille de cette application a une solution unique : '
          'elle peut toujours se trouver par la logique, sans deviner.'
    ),
    (
      'Comment jouer ici',
      Icons.touch_app,
      '1. Touche une case : elle se met en surbrillance, ainsi que sa ligne, sa colonne '
          'et son bloc.\n'
          '2. Touche un chiffre en bas pour le placer. Le petit nombre sous chaque chiffre '
          'indique combien il en reste à placer.\n'
          '3. Les cases où figure le même chiffre que la case choisie sont surlignées en bleu.\n'
          '4. Les chiffres en blanc sont ceux de départ ; ceux que tu poses sont en bleu '
          '(en rouge s\'ils sont faux, si la vérification est activée).'
    ),
    (
      'Les notes (crayon)',
      Icons.edit,
      'Active « Notes » pour inscrire en petit les chiffres encore possibles dans une case. '
          'Quand tu poses un chiffre, les notes identiques de sa ligne, de sa colonne et de '
          'son bloc sont retirées automatiquement.'
    ),
    (
      'Technique 1 : le chiffre unique',
      Icons.looks_one,
      'Regarde une case : si 8 chiffres sont déjà présents dans sa ligne, sa colonne ou son '
          'bloc, le 9e est la réponse. Commence par les lignes, colonnes et blocs les plus remplis.'
    ),
    (
      'Technique 2 : la seule place possible',
      Icons.looks_two,
      'Choisis un chiffre, par exemple 5, et un bloc. Barre mentalement toutes les cases '
          'où le 5 est impossible (car il existe déjà un 5 sur la ligne ou la colonne). '
          'S\'il ne reste qu\'une case libre, le 5 va là.'
    ),
    (
      'Technique 3 : les paires de notes',
      Icons.looks_3,
      'Si deux cases d\'une même ligne n\'ont chacune que les mêmes deux notes (par exemple '
          '3 et 7), ces deux chiffres sont forcément dans ces deux cases : tu peux les barrer '
          'des autres cases de la ligne.'
    ),
    (
      'Les niveaux',
      Icons.stairs,
      'Facile : beaucoup de chiffres de départ, les deux premières techniques suffisent.\n'
          'Moyen : moins d\'indices, il faut utiliser les notes.\n'
          'Difficile : très peu d\'indices, il faut combiner les techniques.'
    ),
    (
      'Indice et erreurs',
      Icons.lightbulb,
      'Le bouton Indice remplit une case avec la bonne réponse (il est compté dans ton '
          'résultat). L\'icône en haut permet d\'afficher ou de masquer les erreurs en rouge : '
          'masque-les pour t\'entraîner en conditions réelles.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sudoku — Règles et astuces')),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        itemCount: _sections.length,
        itemBuilder: (context, i) {
          final s = _sections[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(s.$2, color: AppTheme.accentGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(s.$1,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(s.$3, style: const TextStyle(height: 1.4)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
