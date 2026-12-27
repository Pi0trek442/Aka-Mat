import 'package:flutter/material.dart';
import 'save_store.dart';
import 'theme.dart';

/// Menu d'un jeu : continuer la partie en cours / nouvelle partie / entraînement.
class GameMenuScreen extends StatefulWidget {
  const GameMenuScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.saveKey,
    required this.onNew,
    required this.onContinue,
    required this.trainBuilder,
    this.trainTitle = 'Entraînement',
    this.trainSubtitle = 'Leçons guidées pour apprendre les déplacements et les règles',
  });

  final String title;
  final IconData icon;
  final String saveKey;
  final Future<Widget?> Function(BuildContext context) onNew;
  final Widget Function(Map<String, dynamic> save) onContinue;
  final Widget Function() trainBuilder;
  final String trainTitle;
  final String trainSubtitle;

  @override
  State<GameMenuScreen> createState() => _GameMenuScreenState();
}

class _GameMenuScreenState extends State<GameMenuScreen> {
  Map<String, dynamic>? _save;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await SaveStore.load(widget.saveKey);
    if (!mounted) return;
    setState(() => _save = s);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load(); // la partie a pu être sauvegardée ou terminée
  }

  Future<void> _new() async {
    final screen = await widget.onNew(context);
    if (screen == null || !mounted) return;
    await _open(screen);
  }

  @override
  Widget build(BuildContext context) {
    final save = _save;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(widget.icon, size: 72, color: AppTheme.accentGold),
                const SizedBox(height: 28),
                if (save != null) ...[
                  _MenuCard(
                    icon: Icons.play_circle_fill,
                    title: 'Continuer la partie',
                    subtitle: '${save['info'] ?? ''}\nEnregistrée le ${save['savedAt'] ?? ''}',
                    highlight: true,
                    onTap: () => _open(widget.onContinue(save)),
                  ),
                  const SizedBox(height: 14),
                ],
                _MenuCard(
                  icon: Icons.add_circle_outline,
                  title: 'Nouvelle partie',
                  subtitle: save != null
                      ? "Choisir la difficulté (la partie en cours sera remplacée dès le premier coup)"
                      : 'Choisir la difficulté et commencer',
                  onTap: _new,
                ),
                const SizedBox(height: 14),
                _MenuCard(
                  icon: Icons.school,
                  title: widget.trainTitle,
                  subtitle: widget.trainSubtitle,
                  onTap: () => _open(widget.trainBuilder()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: highlight
            ? const BorderSide(color: AppTheme.accentGold, width: 2)
            : BorderSide.none,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 36, color: AppTheme.accentGold),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
