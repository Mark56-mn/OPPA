import "package:material_ui/material_ui.dart";

import "../../core/connectivity_service.dart";
import "../../core/screen_data.dart";
import "../../core/session_store.dart";
import "../../data/repositories.dart";
import "../../design/oppa_themes.dart";
import "../widgets/common.dart";
import "../widgets/oppa_ui.dart";

/// Home: greeting, balance snapshot, quick actions and recent activity.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.wallet,
    required this.notifications,
    required this.contacts,
    required this.conversations,
    required this.business,
    required this.profiles,
    required this.connectivity,
    required this.onOpenNotifications,
    required this.onOpenSupport,
    required this.onOpenTranslator,
    required this.onOpenSettings,
    required this.onOpenWorkspaceSwitcher,
  });

  final SessionStore session;
  final WalletRepository wallet;
  final NotificationsRepository notifications;
  final ContactsRepository contacts;
  final ConversationsRepository conversations;
  final BusinessRepository business;
  final ProfileRepository profiles;
  final ConnectivityService connectivity;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSupport;
  final VoidCallback onOpenTranslator;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenWorkspaceSwitcher;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ViewState _walletState = const ViewLoading();
  ViewState _notificationsState = const ViewLoading();
  String _displayName = "";

  void _openConnect() {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ConnectScreen(
            contacts: widget.contacts,
            conversations: widget.conversations,
            business: widget.business,
            profiles: widget.profiles)));
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _walletState = const ViewLoading());
    final walletSource = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.wallet.overview,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "wallet.overview",
    );
    final notificationSource = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.notifications.list,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "notifications.list",
    );
    final w = await walletSource.load();
    final n = await notificationSource.load();
    final profile = await widget.profiles.mine();
    if (mounted) {
      setState(() {
        _walletState = w;
        _notificationsState = n;
        if (profile.isSuccess && profile.body is Map) {
          _displayName = "${(profile.body as Map)["displayName"] ?? ""}".trim();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final unreadBadge = _notificationsState is ViewReady<Map>
        ? ((_notificationsState as ViewReady<Map>).data["unread"] as int? ?? 0)
        : 0;
    final name = _displayName.isEmpty ? "there" : _displayName.split(" ").first;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Row(
          children: [
            OppaAvatar(name: _displayName.isEmpty ? "?" : _displayName, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Welcome back",
                      style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
                  Text(
                    "Hi, $name",
                    style: theme.textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Workspace switcher: Personal ↔ Business without logout.
          IconButton(
            tooltip: "Switch workspace",
            onPressed: widget.onOpenWorkspaceSwitcher,
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: widget.onOpenNotifications,
              icon: Badge(
                isLabelVisible: unreadBadge > 0,
                label: Text("$unreadBadge"),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _BalanceCard(state: _walletState, onRetry: _load),
            const SizedBox(height: 20),
            const OppaSectionTitle("Quick actions"),
            OppaPanel(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              color: ext.elevated,
              child: Row(
                children: [
                  _QuickAction(
                    icon: Icons.person_add_alt_1_rounded,
                    label: "Connect",
                    color: ext.gradient[0],
                    onTap: _openConnect,
                  ),
                  _QuickAction(
                    icon: Icons.translate_rounded,
                    label: "Translator",
                    color: const Color(0xFF38BDF8),
                    onTap: widget.onOpenTranslator,
                  ),
                  _QuickAction(
                    icon: Icons.settings_outlined,
                    label: "Settings",
                    color: const Color(0xFFF59E0B),
                    onTap: widget.onOpenSettings,
                  ),
                  _QuickAction(
                    icon: Icons.support_agent_rounded,
                    label: "Support",
                    color: ext.success,
                    onTap: widget.onOpenSupport,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Text("Recent activity", style: theme.textTheme.titleMedium)),
                TextButton(
                  onPressed: widget.onOpenNotifications,
                  child: const Text("See all"),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _NotificationPreview(state: _notificationsState),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              OppaIconBadge(icon: icon, color: color, size: 48),
              const SizedBox(height: 8),
              Text(label,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600, fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.state, required this.onRetry});
  final ViewState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    return OppaPanel(
      gradient: ext.gradient,
      borderColor: Colors.white.withValues(alpha: 0.18),
      padding: const EdgeInsets.all(20),
      child: switch (state) {
        ViewLoading() => const SizedBox(
            height: 92,
            child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)),
          ),
        ViewOffline() => const SizedBox(
            height: 92,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cloud_off_rounded, color: Colors.white),
                SizedBox(height: 8),
                Text("Wallet unavailable offline", style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ViewError(:final message) => Column(children: [
            Text(message, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.white, foregroundColor: ext.gradient[1]),
              child: const Text("Retry"),
            ),
          ]),
        ViewReady<Map>(:final data) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text("Wallet balance",
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                  ),
                  const OppaOrb(size: 26, glow: false, accent: Colors.white),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                oppaMoney((data["balanceMinor"] as num?)?.toInt() ?? 0),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 32),
              ),
            ],
          ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  const _NotificationPreview({required this.state});
  final ViewState state;

  static IconData _icon(String category) => switch (category) {
        "message" => Icons.chat_bubble_rounded,
        "wallet" => Icons.account_balance_wallet_rounded,
        "payment" => Icons.payments_rounded,
        "security" => Icons.security_rounded,
        "device" => Icons.phonelink_rounded,
        "business" => Icons.storefront_rounded,
        "support" => Icons.support_agent_rounded,
        _ => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      ViewLoading() => const StateViews.loading(),
      ViewOffline() => const StateViews.empty(
          "Offline — notifications will load when you reconnect",
          icon: Icons.cloud_off_rounded),
      ViewError(:final message) => StateViews.error(message),
      ViewReady<Map>(:final data) =>
        ((((data["notifications"] as List?) ?? const []).isEmpty))
            ? const StateViews.empty("You're all caught up",
                icon: Icons.done_all_rounded)
            : Column(
                children: [
                  for (final n in (data["notifications"] as List).take(4))
                    _PreviewTile(notification: (n as Map).cast<String, dynamic>()),
                ],
              ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({required this.notification});
  final Map notification;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final payload = (notification["payload"] as Map?)?.cast<String, dynamic>() ?? const {};
    final category = "${payload["category"] ?? notification["category"] ?? "system"}";
    final read = notification["readAt"] != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OppaPanel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        radius: 18,
        color: ext.elevated,
        borderColor: ext.border,
        child: Row(
          children: [
            OppaIconBadge(
                icon: _NotificationPreview._icon(category), size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("${payload["title"] ?? notification["title"] ?? "Notification"}",
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: read ? FontWeight.w500 : FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if ("${payload["body"] ?? notification["body"] ?? ""}".isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text("${payload["body"] ?? notification["body"]}",
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: ext.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
            if (!read)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: ext.gradient[0],
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Connect: find people by user id, add contacts, and manage them
/// (start chat, block, report). Server enforces all authorization.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({
    super.key,
    required this.contacts,
    required this.conversations,
    required this.business,
    required this.profiles,
  });

  final ContactsRepository contacts;
  final ConversationsRepository conversations;
  final BusinessRepository business;
  final ProfileRepository profiles;

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _addController = TextEditingController();
  List<Map> _contacts = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await widget.contacts.list();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r.isSuccess) {
        _contacts = (((r.body as Map?)?["contacts"] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      } else {
        _error = r.errorCode ?? "Could not load contacts";
      }
    });
  }

  /// Accepts a user id, phone number, or an OPPA ID handle (@name or bare).
  /// Handles are resolved through the server's public lookup before adding.
  Future<void> _add() async {
    final raw = _addController.text.trim();
    if (raw.isEmpty) return;
    var userId = raw;
    final handle = raw.startsWith("@")
        ? raw.substring(1).trim()
        : RegExp(r'^[a-z][a-z0-9_]{2,31}$').hasMatch(raw)
            ? raw
            : null;
    if (handle != null) {
      final lookup = await widget.profiles.findByOppaId(handle);
      final body = (lookup.isSuccess ? lookup.body as Map? : null);
      final resolved = body?["userId"] as String?;
      if (!mounted) return;
      if (resolved == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(lookup.errorCode == "PROFILE_OPPA_ID_NOT_FOUND"
                ? "No one uses that OPPA ID yet"
                : "Could not resolve that OPPA ID")));
        return;
      }
      userId = resolved;
    }
    final r = await widget.contacts.add(userId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r.isSuccess
            ? "Contact added"
            : (r.errorCode ?? "Could not add contact"))));
    if (r.isSuccess) {
      _addController.clear();
      _load();
    }
  }

  Future<void> _block(String userId) async {
    final r = await widget.contacts.block(userId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r.isSuccess
            ? "User blocked"
            : (r.errorCode ?? "Could not block"))));
  }

  Future<void> _report(String userId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text("Report user"),
          content: TextField(
            controller: controller,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: "What happened?"),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            FilledButton(
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;
                  Navigator.pop(context, controller.text.trim());
                },
                child: const Text("Report")),
          ],
        );
      },
    );
    if (reason == null) return;
    final r = await widget.contacts.report(userId, reason);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r.isSuccess
            ? "Report sent — our safety team will review"
            : (r.errorCode ?? "Could not send report"))));
  }

  Future<void> _startChat(String userId) async {
    final r = await widget.conversations.createDirect(userId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r.isSuccess
            ? "Chat ready — find it under Chats"
            : (r.errorCode ?? "Could not start chat"))));
  }

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Contacts"),
        actions: [
          IconButton(
            tooltip: "Shop",
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ShopScreen(business: widget.business))),
            icon: const Icon(Icons.storefront_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _addController,
                    decoration: const InputDecoration(
                        labelText: "Add by OPPA ID, phone or user id",
                        helperText: "e.g. @emeka_01",
                        prefixIcon: Icon(Icons.search_rounded)),
                    maxLength: 128,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 54,
                  width: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: _add,
                    child: const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const StateViews.loading()
                : _error != null
                    ? StateViews.error(_error!, onRetry: _load)
                    : _contacts.isEmpty
                        ? const StateViews.empty(
                            "No contacts yet — add someone by their OPPA ID",
                            icon: Icons.people_outline_rounded)
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              children: [
                                for (final c in _contacts)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: OppaPanel(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      radius: 18,
                                      color: ext.elevated,
                                      child: Row(
                                        children: [
                                          OppaAvatar(
                                            name:
                                                "${c["nickname"] ?? c["displayName"] ?? c["phone"] ?? c["userId"] ?? "?"}",
                                            size: 46,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                    "${c["nickname"] ?? c["displayName"] ?? c["userId"] ?? "Unknown"}",
                                                    style: theme
                                                        .textTheme.bodyLarge
                                                        ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w700),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis),
                                                const SizedBox(height: 2),
                                                Text("OPPA contact",
                                                    style: theme.textTheme.bodySmall
                                                        ?.copyWith(color: ext.muted)),
                                              ],
                                            ),
                                          ),
                                          PopupMenuButton<String>(
                                            icon: Icon(Icons.more_horiz_rounded,
                                                color: ext.muted),
                                            onSelected: (action) {
                                              final id = "${c["userId"] ?? ""}";
                                              if (action == "chat") _startChat(id);
                                              if (action == "block") _block(id);
                                              if (action == "report") _report(id);
                                            },
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(
                                                  value: "chat",
                                                  child: Text("Start chat")),
                                              PopupMenuItem(
                                                  value: "block", child: Text("Block")),
                                              PopupMenuItem(
                                                  value: "report", child: Text("Report")),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

/// Consumer shopping: browse a business's catalog, order and pay from the
/// OPPA wallet. The server derives the amount from product prices and blocks
/// self-ordering — the client cannot set prices or bypass the blocker.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.business});

  final BusinessRepository business;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _businessIdController = TextEditingController();
  List<Map> _products = const [];
  List<Map> _myOrders = const [];
  String? _businessId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMyOrders();
  }

  Future<void> _loadMyOrders() async {
    final r = await widget.business.myOrders();
    if (!mounted || !r.isSuccess || r.body is! Map) return;
    setState(() {
      _myOrders = (((r.body as Map)["orders"] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    });
  }

  @override
  void dispose() {
    _businessIdController.dispose();
    super.dispose();
  }

  Future<void> _browse() async {
    final id = _businessIdController.text.trim();
    if (id.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await widget.business.listProducts(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r.isSuccess) {
        _businessId = id;
        _products = (((r.body as Map?)?["products"] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      } else {
        _error = r.errorCode ?? "Could not load that business";
      }
    });
  }

  Future<void> _orderAndPay(Map product) async {
    final businessId = _businessId;
    if (businessId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm order"),
        content: Text(
            "Order ${product["name"]} for ${oppaMoney(oppaMinor(product["priceMinor"]))}?\n\nPayment comes from your OPPA wallet."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Order and pay")),
        ],
      ),
    );
    if (confirmed != true) return;
    final reference = "shop-${DateTime.now().microsecondsSinceEpoch}";
    // 1. Place the order (server computes the amount from product prices).
    final placed = await widget.business.placeOrder(businessId, items: [
      {"productId": product["id"], "quantity": 1}
    ], customerOrderReference: reference);
    if (!mounted) return;
    if (!placed.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(placed.errorCode ?? "Could not place the order")));
      return;
    }
    final orderId = "${(placed.body as Map?)?["id"] ?? ""}";
    // 2. Pay from the wallet (server debits/credits atomically).
    final paid = await widget.business.payOrder(orderId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(paid.isSuccess
            ? "Order paid ✓"
            : (paid.errorCode == "WALLET_INSUFFICIENT_FUNDS"
                ? "Not enough wallet balance"
                : (paid.errorCode ?? "Payment failed")))));
    _loadMyOrders();
  }

  Future<void> _cancel(Map order) async {
    final r = await widget.business.cancelOrder("${order["id"] ?? ""}");
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(r.isSuccess
            ? "Order cancelled"
            : (r.errorCode ?? "Could not cancel"))));
    if (r.isSuccess) _loadMyOrders();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Scaffold(
      appBar: AppBar(title: const Text("Shop")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _businessIdController,
                    decoration: const InputDecoration(
                        labelText: "Business id",
                        prefixIcon: Icon(Icons.storefront_outlined)),
                    maxLength: 64,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(88, 54)),
                  onPressed: _loading ? null : _browse,
                  child: const Text("Browse"),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          if (_myOrders.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Your orders", style: theme.textTheme.titleSmall),
              ),
            ),
          if (_myOrders.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final o in _myOrders)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        avatar: Icon(
                          "${o["status"] ?? ""}" == "pending"
                              ? Icons.schedule_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 16,
                        ),
                        label: Text(
                            "${oppaMoney((o["amountMinor"] as num? ?? 0))} · ${o["status"] ?? "?"}"),
                        onDeleted: "${o["status"] ?? ""}" == "pending"
                            ? () => _cancel(o)
                            : null,
                        deleteIcon: const Icon(Icons.close, size: 16),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const StateViews.loading()
                : _businessId == null
                    ? const StateViews.empty(
                        "Enter a business id to browse its catalog",
                        icon: Icons.storefront_outlined)
                    : _products.isEmpty
                        ? const StateViews.empty("No products available",
                            icon: Icons.inventory_2_outlined)
                        : RefreshIndicator(
                            onRefresh: _browse,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              children: [
                                for (final p in _products)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: OppaPanel(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 12),
                                      radius: 18,
                                      color: ext.elevated,
                                      child: Row(
                                        children: [
                                          const OppaIconBadge(
                                              icon: Icons.inventory_2_outlined,
                                              color: Color(0xFFFF8A4C)),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text("${p["name"] ?? "Product"}",
                                                    style: theme.textTheme.bodyLarge
                                                        ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w700)),
                                                const SizedBox(height: 2),
                                                Text(
                                                    oppaMoney(oppaMinor(p["priceMinor"])),
                                                    style: theme.textTheme.bodyMedium
                                                        ?.copyWith(
                                                            color: ext.gradient[0],
                                                            fontWeight:
                                                                FontWeight.w800)),
                                              ],
                                            ),
                                          ),
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                                minimumSize: const Size(64, 42),
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 16)),
                                            onPressed: () => _orderAndPay(p),
                                            child: const Text("Buy"),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

/// Support / report screen (support-reporting surface): contacts support,
/// abuse reporting entry points and safety information.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;

    Widget item(IconData icon, String title, String subtitle, {Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OppaPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            radius: 18,
            color: ext.elevated,
            child: Row(
              children: [
                OppaIconBadge(icon: icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 10),
          child: Text(text, style: theme.textTheme.titleMedium),
        );

    return Scaffold(
      appBar: AppBar(title: const Text("Support & Safety")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          heading("Get help"),
          item(Icons.mail_outline_rounded, "support@oppa.africa", "Replies within 24 hours",
              color: ext.gradient[0]),
          heading("Safety"),
          item(Icons.report_outlined, "Report a user",
              "Chats → contact menu → Report. Reports are confidential.",
              color: const Color(0xFFF87171)),
          item(Icons.block_outlined, "Block a user",
              "Chats → contact menu → Block. Blocked users cannot message you.",
              color: const Color(0xFFF59E0B)),
          item(Icons.verified_user_outlined, "Your security",
              "Sessions are device-bound. Revoke lost devices from Me → Security.",
              color: ext.success),
          heading("Trust"),
          item(Icons.payments_outlined, "Money safety",
              "Balances are held server-side. Transfers require device-verified step-up confirmation. OPPA never asks for your OTP.",
              color: const Color(0xFF38BDF8)),
        ],
      ),
    );
  }
}
