import "package:material_ui/material_ui.dart";

import "../../core/connectivity_service.dart";
import "../../core/device_key_manager.dart";
import "../../core/screen_data.dart";
import "../../core/session_store.dart";
import "../../data/repositories.dart";
import "../../design/oppa_themes.dart";
import "../widgets/common.dart";
import "../widgets/oppa_ui.dart";

/// Wallet tab. Financial truth lives on the server: this screen renders
/// server-confirmed balances only and refuses to fake success offline.
class WalletScreen extends StatefulWidget {
  const WalletScreen({
    super.key,
    required this.wallet,
    required this.session,
    required this.connectivity,
  });

  final WalletRepository wallet;
  final SessionStore session;
  final ConnectivityService connectivity;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  dynamic _overview = const ViewLoading();
  dynamic _history = const ViewLoading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _overview = const ViewLoading();
      _history = const ViewLoading();
    });
    final overviewSource = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.wallet.overview,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "wallet.overview",
    );
    final historySource = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.wallet.history,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "wallet.history",
    );
    final o = await overviewSource.load();
    final h = await historySource.load();
    if (mounted) {
      setState(() {
        _overview = o;
        _history = h;
      });
    }
  }

  Future<void> _transfer() async {
    if (widget.connectivity.state != ConnectState.online) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Transfers need a connection — your money is not queued offline")));
      return;
    }
    final form = await showModalBottomSheet<_TransferDraft>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _TransferSheet(),
    );
    if (form == null) return;
    final ref = "t-${DateTime.now().microsecondsSinceEpoch}";
    final deviceId = await widget.session.tokens.deviceId() ?? "";
    // The exact intent the server binds the challenge to (and the wallet
    // route re-derives). Both sides canonicalize identically.
    final intent = <String, dynamic>{
      "toUserId": form.toUserId,
      "amountMinor": form.amountMinor,
      "currency": "NGN",
      "reference": ref,
    };
    // Step 1: request a step-up challenge bound to this exact intent.
    final challenge = await widget.wallet.requestTransferChallenge(
      deviceId: deviceId,
      toUserId: form.toUserId,
      amountMinor: form.amountMinor,
      reference: ref,
    );
    if (!mounted) return;
    if (!challenge.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(challenge.errorCode ?? "Could not start transfer")));
      return;
    }
    // Step 2: real ECDSA device signature over challenge.canonicalIntent —
    // verified server-side against the enrolled device key.
    final challengeValue = "${(challenge.body as Map?)?["challenge"] ?? ""}";
    final signer = DeviceKeyManager();
    final signature = await signer.signStepUp(
      challenge: challengeValue,
      canonicalIntent: canonicalJson(intent),
    );
    final transfer = await widget.wallet.transfer(
      toUserId: form.toUserId,
      amountMinor: form.amountMinor,
      reference: ref,
      deviceId: deviceId,
      challenge: challengeValue,
      signature: signature,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(transfer.isSuccess
            ? "Transfer confirmed"
            : (transfer.errorCode ?? "Transfer failed"))));
    if (transfer.isSuccess) _load();
  }

  Future<void> _addMoney() async {
    final form = await showModalBottomSheet<_FundDraft>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _FundSheet(),
    );
    if (form == null) return;
    final response = await widget.wallet.initializePayment(
      provider: form.provider,
      amountMinor: form.amountMinor,
      email: form.email,
    );
    if (!mounted) return;
    if (response.isSuccess) {
      final url = (response.body as Map?)?["authorizationUrl"];
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const OppaIconBadge(icon: Icons.open_in_new_rounded),
          title: const Text("Complete your payment"),
          content: Text(
            "Open this secure payment link in your browser to finish adding money:\n\n$url",
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Got it"),
            ),
          ],
        ),
      );
      if (mounted) _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(response.errorCode ?? "Payment could not start")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Wallet"),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _BalanceCard(
              state: _overview,
              onRetry: _load,
              onAddMoney: _addMoney,
              onSend: _transfer,
            ),
            const SizedBox(height: 24),
            const OppaSectionTitle("Recent transactions"),
            _buildHistory(theme, ext),
          ],
        ),
      ),
    );
  }

  Widget _buildHistory(ThemeData theme, OppaThemeExt ext) {
    return switch (_history) {
      ViewLoading() => const StateViews.loading(),
      ViewOffline() => const StateViews.empty(
          "Offline — balances are only shown when confirmed by the server",
          icon: Icons.cloud_off_rounded),
      ViewError(:final message) => StateViews.error(message, onRetry: _load),
      ViewReady<Map>(:final data) =>
        ((((data["transactions"] as List?) ?? const []).isEmpty))
            ? const StateViews.empty("No transactions yet",
                icon: Icons.receipt_long_outlined)
            : Column(
                children: [
                  for (final t in (data["transactions"] as List))
                    _TransactionTile(tx: (t as Map).cast<String, dynamic>()),
                ],
              ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});

  final Map tx;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final theme = Theme.of(context);
    final type = "${tx["type"] ?? ""}";
    final credit = type == "credit";
    final amount = (tx["amountMinor"] as num?)?.toInt() ?? 0;
    final description = "${tx["description"] ?? ""}".trim();
    final reference = "${tx["reference"] ?? ""}";
    final created = "${tx["createdAt"] ?? ""}";
    final color = credit ? ext.success : theme.colorScheme.error;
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
              icon: credit ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: color,
              size: 42,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    description.isNotEmpty
                        ? description
                        : (credit ? "Money received" : "Payment sent"),
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (created.length >= 10) created.substring(0, 10),
                      if (reference.isNotEmpty) reference,
                    ].join(" · "),
                    style: theme.textTheme.bodySmall?.copyWith(color: ext.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "${credit ? "+" : "−"} ${oppaMoney(amount)}",
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.state,
    required this.onRetry,
    required this.onAddMoney,
    required this.onSend,
  });

  final dynamic state;
  final VoidCallback onRetry;
  final VoidCallback onAddMoney;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    const onCard = Colors.white;

    Widget action({required IconData icon, required String label, required VoidCallback onTap}) {
      return Expanded(
        child: Material(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: onCard, size: 18),
                  const SizedBox(width: 6),
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return OppaPanel(
      gradient: ext.gradient,
      borderColor: Colors.white.withValues(alpha: 0.18),
      padding: const EdgeInsets.all(20),
      child: switch (state) {
        ViewLoading() => const SizedBox(
            height: 120,
            child: Center(
                child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)),
          ),
        ViewOffline() => SizedBox(
            height: 120,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off_rounded, color: Colors.white),
                const SizedBox(height: 8),
                Text("Wallet unavailable offline",
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
              ],
            ),
          ),
        ViewError(:final message) => Column(
            children: [
              Text(message, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white, foregroundColor: ext.gradient[1]),
                child: const Text("Retry"),
              ),
            ],
          ),
        ViewReady<Map>(:final data) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text("Total Balance",
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.account_balance_wallet_rounded,
                            size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text("NGN",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                oppaMoney((data["balanceMinor"] as num?)?.toInt() ?? 0),
                style: theme.textTheme.headlineMedium
                    ?.copyWith(color: onCard, fontWeight: FontWeight.w800, fontSize: 34),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  action(icon: Icons.add_rounded, label: "Add money", onTap: onAddMoney),
                  const SizedBox(width: 10),
                  action(icon: Icons.send_rounded, label: "Send", onTap: onSend),
                ],
              ),
            ],
          ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _TransferDraft {
  const _TransferDraft(this.toUserId, this.amountMinor);
  final String toUserId;
  final int amountMinor;
}

class _TransferSheet extends StatefulWidget {
  const _TransferSheet();

  @override
  State<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<_TransferSheet> {
  final _to = TextEditingController();
  final _amount = TextEditingController();

  @override
  void initState() {
    super.initState();
    _to.addListener(() => setState(() {}));
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _to.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_amount.text.trim());
    if (_to.text.trim().isEmpty || amount == null || amount <= 0) return;
    Navigator.pop(context, _TransferDraft(_to.text.trim(), amount * 100));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final valid = _to.text.trim().isNotEmpty && (int.tryParse(_amount.text.trim()) ?? 0) > 0;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16, left: 20, right: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const OppaIconBadge(icon: Icons.send_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text("Send money", style: theme.textTheme.titleLarge)),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _to,
            decoration: const InputDecoration(
              labelText: "Recipient user id",
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              labelText: "Amount",
              prefixText: "₦ ",
              prefixStyle: TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 16, color: ext.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Transfers are confirmed by the server before your balance changes.",
                  style: theme.textTheme.bodySmall?.copyWith(color: ext.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OppaGradientButton(
            label: "Review transfer",
            icon: Icons.arrow_forward_rounded,
            onPressed: valid ? _submit : null,
          ),
        ],
      ),
    );
  }
}

class _FundDraft {
  const _FundDraft(this.provider, this.amountMinor, this.email);
  final String provider;
  final int amountMinor;
  final String email;
}

class _FundSheet extends StatefulWidget {
  const _FundSheet();

  @override
  State<_FundSheet> createState() => _FundSheetState();
}

class _FundSheetState extends State<_FundSheet> {
  final _amount = TextEditingController();
  final _email = TextEditingController();
  String _provider = "paystack";

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
    _email.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0 || !_email.text.contains("@")) return;
    Navigator.pop(context, _FundDraft(_provider, amount * 100, _email.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final valid =
        (int.tryParse(_amount.text.trim()) ?? 0) > 0 && _email.text.contains("@");

    Widget providerTile(String id, String name, IconData icon, Color color) {
      final selected = _provider == id;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _provider = id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.14) : ext.elevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: selected ? color : ext.border,
                  width: selected ? 1.8 : 1),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 6),
                Text(name,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 16, left: 20, right: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const OppaIconBadge(icon: Icons.add_card_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text("Add Money", style: theme.textTheme.titleLarge)),
            ],
          ),
          const SizedBox(height: 18),
          Text("Enter amount",
              style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              prefixText: "₦ ",
              prefixStyle: TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              hintText: "5,000",
            ),
          ),
          const SizedBox(height: 18),
          Text("Select payment method",
              style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
          const SizedBox(height: 8),
          Row(
            children: [
              providerTile("paystack", "Paystack", Icons.bolt_rounded,
                  const Color(0xFF22C1A5)),
              const SizedBox(width: 10),
              providerTile("flutterwave", "Flutterwave", Icons.waves_rounded,
                  const Color(0xFFF59E0B)),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: "Email for receipt",
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          const SizedBox(height: 18),
          OppaGradientButton(
            label: "Continue",
            icon: Icons.lock_outline_rounded,
            onPressed: valid ? _submit : null,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: ext.muted),
              const SizedBox(width: 6),
              Text("Secure payment",
                  style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
            ],
          ),
        ],
      ),
    );
  }
}
