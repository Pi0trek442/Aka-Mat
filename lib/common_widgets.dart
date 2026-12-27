import 'package:flutter/material.dart';
import 'difficulty.dart';
import 'theme.dart';

/// Bandeau d'information (statut de la partie, consignes, retours...).
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.accentGold;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: c, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Bouton d'action compact (icône + libellé), à placer dans un Expanded.
class ToolButton extends StatelessWidget {
  const ToolButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = !enabled
        ? Colors.white24
        : (active ? Colors.black : AppTheme.accentGold);
    return Material(
      color: active ? AppTheme.accentGold : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 12, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context,
  String title, {
  String? message,
  String okLabel = 'Oui',
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(okLabel)),
      ],
    ),
  );
  return res ?? false;
}

/// Boîte de dialogue de fin de partie.
void showEndDialog(BuildContext context, String result, VoidCallback onReplay) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(result),
      content: const Text("Partie enregistrée dans l'historique."),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Fermer'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            onReplay();
          },
          child: const Text('Rejouer'),
        ),
      ],
    ),
  );
}

class LessonSummary {
  const LessonSummary(this.title, this.description, this.icon);
  final String title;
  final String description;
  final IconData icon;
}

/// Liste de leçons d'entraînement.
class LessonListScreen extends StatelessWidget {
  const LessonListScreen({
    super.key,
    required this.title,
    required this.lessons,
    required this.onOpen,
  });

  final String title;
  final List<LessonSummary> lessons;
  final void Function(int index) onOpen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        itemCount: lessons.length,
        itemBuilder: (context, i) {
          final l = lessons[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.accentGold.withValues(alpha: 0.15),
                child: Icon(l.icon, color: AppTheme.accentGold),
              ),
              title: Text('${i + 1}. ${l.title}'),
              subtitle: Text(l.description),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onOpen(i),
            ),
          );
        },
      ),
    );
  }
}

/// Options choisies avant une nouvelle partie.
class NewGameOptions {
  const NewGameOptions(this.difficulty, this.playerWhite);
  final Difficulty difficulty;
  final bool playerWhite;
}

/// Feuille de choix : difficulté (+ camp si [chooseSide]).
Future<NewGameOptions?> askNewGame(
  BuildContext context, {
  required bool chooseSide,
  String title = 'Nouvelle partie',
}) {
  Difficulty difficulty = Difficulty.medium;
  bool white = true;
  return showModalBottomSheet<NewGameOptions>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              const Text('Difficulté'),
              const SizedBox(height: 8),
              SegmentedButton<Difficulty>(
                segments: [
                  for (final d in Difficulty.values)
                    ButtonSegment<Difficulty>(value: d, label: Text(d.label)),
                ],
                selected: {difficulty},
                onSelectionChanged: (s) => setSheet(() => difficulty = s.first),
              ),
              if (chooseSide) ...[
                const SizedBox(height: 20),
                const Text('Votre camp'),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                        value: true, label: Text('Blancs'), icon: Icon(Icons.light_mode)),
                    ButtonSegment<bool>(
                        value: false, label: Text('Noirs'), icon: Icon(Icons.dark_mode)),
                  ],
                  selected: {white},
                  onSelectionChanged: (s) => setSheet(() => white = s.first),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, NewGameOptions(difficulty, white)),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Commencer'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accentGold,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.all(14),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
