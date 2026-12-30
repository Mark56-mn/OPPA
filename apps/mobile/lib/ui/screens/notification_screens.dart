import "package:material_ui/material_ui.dart";

import "../../core/connectivity_service.dart";
import "../../core/screen_data.dart";
import "../../data/repositories.dart";
import "../../design/oppa_themes.dart";
import "../widgets/common.dart";
import "../widgets/oppa_ui.dart";

/// Notifications screen: full list, unread badge, mark one/all read and
/// per-category preferences (real API: GET /notifications, unread-count,
/// POST /notifications/read, GET/PUT /notifications/preferences).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.notifications,
    required this.connectivity,
  });

  final NotificationsRepository notifications;
  final ConnectivityService connectivity;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  dynamic _state = const ViewLoading();
  int _unread = 0;
  String _filter = "all";

  static const _filters = <(String, String)>[
    ("all", "All"),
    ("message", "Messages"),
    ("payment", "Payments"),
    ("system", "System"),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _state = const ViewLoading());
    final source = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.notifications.list,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "notifications.list",
    );
    final result = await source.load();
    if (!mounted) return;
    setState(() => _state = result);
    final count = await widget.notifications.unreadCount();
    if (!mounted) return;
    if (count.isSuccess && count.body is Map) {
      setState(() =>
          _unread = ((count.body as Map)["unread"] as num?)?.toInt() ?? 0);
    }
  }

  Future<void> _markRead(Map notification) async {
    final id = "${notification["id"] ?? ""}";
    if (id.isEmpty) return;
    await widget.notifications.markRead(id);
    if (mounted) _load();
  }

  Future<void> _markAllRead() async {
    await widget.notifications.markAllRead();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("All marked as read")));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        actions: [
          if (_unread > 0)
            TextButton(
              onPressed: _markAllRead,
              child: Text("Mark all read ($_unread)"),
            ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final (key, label) in _filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == key,
                      onSelected: (_) => setState(() => _filter = key),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: switch (_state) {
                ViewLoading() => const StateViews.loading(),
                ViewOffline() => const StateViews.empty(
                    "Offline — notifications will load when you reconnect",
                    icon: Icons.cloud_off_rounded),
                ViewError(:final message) =>
                  StateViews.error(message, onRetry: _load),
                ViewReady<Map>(:final data) => _list(theme, ext, data),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _matches(String category) {
    if (_filter == "all") return true;
    if (_filter == "system") {
      return !const ["message", "payment", "wallet"].contains(category);
    }
    if (_filter == "payment") {
      return category == "payment" || category == "wallet";
    }
    return category == _filter;
  }

  Widget _list(ThemeData theme, OppaThemeExt ext, Map data) {
    final all = (data["notifications"] as List?) ?? const [];
    if (all.isEmpty) {
      return const StateViews.empty("You're all caught up 🎉",
          icon: Icons.done_all_rounded);
    }
    final items = all.where((raw) {
      final n = (raw as Map).cast<String, dynamic>();
      final payload = (n["payload"] as Map?)?.cast<String, dynamic>() ?? const {};
      final category = "${payload["category"] ?? n["category"] ?? "system"}";
      return _matches(category);
    }).toList();
    if (items.isEmpty) {
      return const StateViews.empty("Nothing in this view yet",
          icon: Icons.notifications_none_rounded);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final n = (items[i] as Map).cast<String, dynamic>();
        final payload = (n["payload"] as Map?)?.cast<String, dynamic>() ?? const {};
        final title = "${payload["title"] ?? n["title"] ?? "Notification"}";
        final body = "${payload["body"] ?? n["body"] ?? ""}";
        final category = "${payload["category"] ?? n["category"] ?? "system"}";
        final read = n["readAt"] != null;
        return OppaPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          radius: 18,
          color: ext.elevated,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OppaIconBadge(icon: _categoryIcon(category), size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight:
                                    read ? FontWeight.w500 : FontWeight.w700),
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
                    if (body.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: ext.muted)),
                      ),
                  ],
                ),
              ),
              if (!read)
                IconButton(
                  tooltip: "Mark as read",
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.done_all_rounded, size: 20, color: ext.muted),
                  onPressed: () => _markRead(n),
                ),
            ],
          ),
        );
      },
    );
  }

  IconData _categoryIcon(String category) => switch (category) {
        "message" => Icons.chat_bubble_rounded,
        "wallet" => Icons.account_balance_wallet_rounded,
        "payment" => Icons.payments_rounded,
        "security" => Icons.security_rounded,
        "device" => Icons.phonelink_rounded,
        "business" => Icons.storefront_rounded,
        "support" => Icons.support_agent_rounded,
        _ => Icons.notifications_rounded,
      };
}
