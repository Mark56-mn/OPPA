import "package:material_ui/material_ui.dart";

import "../core/connectivity_service.dart";
import "../core/outbound_queue.dart";
import "../core/session_store.dart";
import "../data/repositories.dart";
import "../design/oppa_themes.dart";
import "widgets/common.dart";
import "widgets/oppa_ui.dart";
import "screens/business_app.dart";
import "screens/chat_screens.dart";
import "screens/home_screens.dart";
import "screens/me_screens.dart";
import "screens/notification_screens.dart";
import "screens/settings_screen.dart";
import "screens/translator_screen.dart";
import "screens/wallet_screens.dart";

export "screens/auth_gate.dart";

/// Bottom navigation shell implementing the V1 information architecture:
/// Personal workspace tabs — Home / Chats / Wallet / Me. Business is NOT a
/// personal tab: it is a separate workspace opened through the workspace
/// switcher (one OPPA identity, Personal + Business workspaces, no logout
/// needed to switch).
class HomeShell extends StatelessWidget {
  const HomeShell({
    super.key,
    required this.session,
    required this.connectivity,
    required this.queue,
    required this.profiles,
    required this.contacts,
    required this.conversations,
    required this.messages,
    required this.wallet,
    required this.calls,
    required this.notifications,
    required this.business,
    required this.themeId,
    required this.onThemeChanged,
    required this.onSignOut,
  });

  final SessionStore session;
  final ConnectivityService connectivity;
  final OutboundQueue queue;
  final ProfileRepository profiles;
  final ContactsRepository contacts;
  final ConversationsRepository conversations;
  final MessagesRepository messages;
  final WalletRepository wallet;
  final CallsRepository calls;
  final NotificationsRepository notifications;
  final BusinessRepository business;
  final OppaThemeId themeId;
  final void Function(OppaThemeId) onThemeChanged;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectState>(
      stream: connectivity.stream,
      builder: (context, _) {
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            body: StreamBuilder<int>(
              stream: queue.depthStream,
              builder: (context, depthSnap) => Column(
                children: [
                  StatusBanner(
                    state: switch (connectivity.state) {
                      ConnectState.online => "online",
                      ConnectState.reconnecting => "reconnecting",
                      ConnectState.offline => "offline",
                    },
                    pendingCount: depthSnap.data ?? 0,
                  ),
                  Expanded(
                    child: TabBarView(children: [
                      HomeScreen(
                        session: session,
                        wallet: wallet,
                        notifications: notifications,
                        contacts: contacts,
                        conversations: conversations,
                        business: business,
                        profiles: profiles,
                        connectivity: connectivity,
                        onOpenNotifications: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => NotificationsScreen(
                                    notifications: notifications,
                                    connectivity: connectivity))),
                        onOpenSupport: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const SupportScreen())),
                        onOpenTranslator: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => TranslatorScreen(
                                    messages: messages))),
                        onOpenSettings: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => SettingsScreen(
                                    session: session,
                                    notifications: notifications,
                                    connectivity: connectivity,
                                    themeId: themeId,
                                    onThemeChanged: onThemeChanged))),
                        onOpenWorkspaceSwitcher: () => showWorkspaceSwitcher(
                            context,
                            session: session,
                            business: business,
                            connectivity: connectivity),
                      ),
                      ChatsScreen(
                        conversations: conversations,
                        connectivity: connectivity,
                        onOpenConversation: (c) =>
                            Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => ChatThreadScreen(
                                    conversation: c,
                                    messages: messages,
                                    calls: calls,
                                    connectivity: connectivity,
                                    profiles: profiles))),
                      ),
                      WalletScreen(
                          wallet: wallet,
                          session: session,
                          connectivity: connectivity),
                      MeScreen(
                          session: session,
                          profiles: profiles,
                          themeId: themeId,
                          onThemeChanged: onThemeChanged,
                          onSignOut: onSignOut),
                    ]),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: Builder(
              builder: (navContext) {
                final controller = DefaultTabController.of(navContext);
                return AnimatedBuilder(
                  animation: controller,
                  builder: (_, __) => _OppaBottomBar(
                    currentIndex: controller.index,
                    onTap: controller.animateTo,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _OppaBottomBar extends StatelessWidget {
  const _OppaBottomBar({required this.currentIndex, required this.onTap});

  final int currentIndex;
  final void Function(int) onTap;

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, "Home"),
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, "Chats"),
    (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, "Wallet"),
    (Icons.person_outline_rounded, Icons.person_rounded, "Me"),
  ];

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: ext.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: _items[i].$1,
                    activeIcon: _items[i].$2,
                    label: _items[i].$3,
                    active: currentIndex == i,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final color = active ? ext.gradient[0] : ext.muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 48,
              height: 30,
              decoration: BoxDecoration(
                color: active ? ext.gradient[0].withValues(alpha: 0.18) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: ext.glow.withValues(alpha: 0.25),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Icon(active ? activeIcon : icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Workspace switcher (required product architecture): one OPPA identity →
/// Personal workspace + zero or more Business workspaces. Shows
///   `Your Name — Personal`
///   `Business Name — Owner/Manager/Staff`
///   `+ Create a Business`
/// Switching never logs the user out; the Business workspace replaces the
/// navigation context until the user switches back.
Future<void> showWorkspaceSwitcher(
  BuildContext context, {
  required SessionStore session,
  required BusinessRepository business,
  required ConnectivityService connectivity,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _WorkspaceSwitcherSheet(
      business: business,
      session: session,
      connectivity: connectivity,
    ),
  );
}

class _WorkspaceSwitcherSheet extends StatefulWidget {
  const _WorkspaceSwitcherSheet({
    required this.business,
    required this.session,
    required this.connectivity,
  });

  final BusinessRepository business;
  final SessionStore session;
  final ConnectivityService connectivity;

  void openBusiness(BuildContext context, {required String id, required String name}) {
    Navigator.of(context).pop();
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BusinessApp(
          session: session,
          business: business,
          connectivity: connectivity,
          initialBusinessId: id,
          initialBusinessName: name,
        ),
      ),
    );
  }

  @override
  State<_WorkspaceSwitcherSheet> createState() =>
      _WorkspaceSwitcherSheetState();
}

class _WorkspaceSwitcherSheetState extends State<_WorkspaceSwitcherSheet> {
  List<Map> _businesses = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await widget.business.listMine();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _businesses = r.isSuccess
          ? (((r.body as Map?)?["businesses"] as List?) ?? const [])
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList()
          : const [];
      if (!r.isSuccess) _error = r.errorCode;
    });
  }

  Future<void> _createBusiness() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text("Create a business"),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 120,
            decoration: const InputDecoration(
                hintText: "e.g. Mama's Kitchen",
                helperText: "You can change details later"),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            FilledButton(
                onPressed: () {
                  final v = controller.text.trim();
                  if (v.isEmpty) return;
                  Navigator.pop(context, v);
                },
                child: const Text("Create")),
          ],
        );
      },
    );
    if (name == null || !mounted) return;
    final r = await widget.business.create(name: name);
    if (!mounted) return;
    if (r.isSuccess) {
      widget.openBusiness(context,
          id: "${(r.body as Map)["id"] ?? ""}", name: name);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(r.errorCode ?? "Could not create the business")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Switch workspace", style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text("Your Personal and Business spaces stay separate.",
                style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
            const SizedBox(height: 16),
            OppaPanel(
              padding: const EdgeInsets.all(8),
              color: ext.elevated,
              child: ListTile(
                leading: const OppaIconBadge(icon: Icons.person_rounded),
                title: const Text("Personal"),
                subtitle: const Text("Chats, wallet, calls, settings"),
                trailing: OppaPill(
                  label: "Active",
                  color: ext.success,
                  icon: Icons.check_rounded,
                ),
                onTap: () => Navigator.pop(context),
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: StateViews.error(_error!, onRetry: _load),
              ),
            for (final b in _businesses) ...[
              const SizedBox(height: 8),
              OppaPanel(
                padding: const EdgeInsets.all(8),
                color: ext.elevated,
                child: ListTile(
                  leading: const OppaIconBadge(
                      icon: Icons.storefront_rounded, color: Color(0xFFFF8A4C)),
                  title: Text("${b["name"] ?? "Business"}"),
                  subtitle: const Text("Business workspace"),
                  trailing: Icon(Icons.chevron_right_rounded, color: ext.muted),
                  onTap: () => widget.openBusiness(context,
                      id: "${b["id"] ?? ""}",
                      name: "${b["name"] ?? "Business"}"),
                ),
              ),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _createBusiness,
              icon: const Icon(Icons.add_business_rounded),
              label: const Text("Create a Business"),
            ),
          ],
        ),
      ),
    );
  }
}
