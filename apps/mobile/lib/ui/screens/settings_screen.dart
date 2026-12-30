import "package:material_ui/material_ui.dart";

import "../../core/connectivity_service.dart";
import "../../core/session_store.dart";
import "../../core/translation_service.dart";
import "../../data/repositories.dart";
import "../../design/oppa_themes.dart";
import "../widgets/common.dart";
import "../widgets/oppa_ui.dart";
import "auth_gate.dart" show ThemePicker;

/// Settings screen: app language (for voice + translation), notification
/// preferences (real PUT /notifications/preferences), data-saving and theme.
/// Plain-language, non-technical, per the design DNA.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.session,
    required this.notifications,
    required this.connectivity,
    required this.themeId,
    required this.onThemeChanged,
  });

  final SessionStore session;
  final NotificationsRepository notifications;
  final ConnectivityService connectivity;
  final OppaThemeId themeId;
  final void Function(OppaThemeId) onThemeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, bool> _prefs = {};
  bool _prefsLoading = true;
  String? _prefsError;
  bool _dataSaving = false;

  // Categories mirror the server's NOTIFICATION_CATEGORIES.
  static const _categories = <(String, String, IconData)>[
    ("message", "New messages", Icons.chat_bubble_rounded),
    ("wallet", "Money sent and received", Icons.account_balance_wallet_rounded),
    ("payment", "Payments and orders", Icons.payments_rounded),
    ("security", "Security alerts", Icons.security_rounded),
    ("device", "New devices", Icons.phonelink_rounded),
    ("business", "Business updates", Icons.storefront_rounded),
    ("support", "Support replies", Icons.support_agent_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    setState(() {
      _prefsLoading = true;
      _prefsError = null;
    });
    final r = await widget.notifications.preferences();
    if (!mounted) return;
    if (r.isSuccess && r.body is Map) {
      final raw = ((r.body as Map)["preferences"] as Map?) ?? const {};
      setState(() {
        _prefs = raw.map((k, v) => MapEntry("$k", v == true));
        _prefsLoading = false;
      });
    } else {
      setState(() {
        _prefsError = r.errorCode ?? "Could not load preferences";
        _prefsLoading = false;
      });
    }
  }

  Future<void> _setPref(String category, bool enabled) async {
    setState(() => _prefs[category] = enabled);
    final r = await widget.notifications.setPreference(category, enabled);
    if (!mounted) return;
    if (!r.isSuccess) {
      setState(() => _prefs[category] = !enabled);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(r.errorCode ?? "Could not save that setting")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const OppaSectionTitle("Language"),
          Text(
              "Used for voice input and translations. English works everywhere.",
              style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
          const SizedBox(height: 10),
          OppaPanel(
            padding: const EdgeInsets.all(12),
            color: ext.elevated,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in OppaLanguage.all)
                  FilterChip(
                    label: Text("${l.flag} ${l.nativeName}"),
                    selected: false,
                    onSelected: (_) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              "${l.nativeName} phrases are ready in the translator")));
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const OppaSectionTitle("Notifications"),
          if (_prefsLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_prefsError != null)
            StateViews.error(_prefsError!, onRetry: _loadPrefs),
          if (!_prefsLoading && _prefsError == null)
            OppaPanel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              color: ext.elevated,
              child: Column(
                children: [
                  for (var i = 0; i < _categories.length; i++) ...[
                    if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: ext.border),
                    SwitchListTile(
                      secondary: OppaIconBadge(
                          icon: _categories[i].$3, size: 38, iconSize: 19),
                      title: Text(_categories[i].$2),
                      value: _prefs[_categories[i].$1] ?? true,
                      onChanged: (v) => _setPref(_categories[i].$1, v),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
          const OppaSectionTitle("Data & battery"),
          OppaPanel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: ext.elevated,
            child: SwitchListTile(
              secondary: const OppaIconBadge(
                  icon: Icons.data_saver_on_rounded,
                  color: Color(0xFF38BDF8),
                  size: 38,
                  iconSize: 19),
              title: const Text("Data saving"),
              subtitle: const Text(
                  "Pause big downloads on mobile data. Chats still send."),
              value: _dataSaving,
              onChanged: (v) => setState(() => _dataSaving = v),
            ),
          ),
          const SizedBox(height: 24),
          const OppaSectionTitle("Appearance"),
          ThemePicker(
            selected: widget.themeId,
            onThemeChanged: widget.onThemeChanged,
          ),
          const SizedBox(height: 24),
          const OppaSectionTitle("About"),
          OppaPanel(
            padding: const EdgeInsets.all(16),
            color: ext.elevated,
            child: Row(
              children: [
                const OppaOrb(size: 34, glow: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("OPPA", style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        "Chat. Pay. Connect. The African Way.\nNot affiliated with WhatsApp.",
                        style: theme.textTheme.bodySmall?.copyWith(color: ext.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
