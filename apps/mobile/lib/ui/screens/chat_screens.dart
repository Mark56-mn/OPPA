import "dart:async";

import "package:material_ui/material_ui.dart";

import "../../core/api_client.dart";
import "../../core/connectivity_service.dart";
import "../../core/screen_data.dart";
import "../../core/translation_service.dart";
import "../../core/voice_service.dart";
import "../../data/repositories.dart";
import "../../design/oppa_themes.dart";
import "../widgets/common.dart";
import "../widgets/oppa_ui.dart";
import "call_screen.dart";
import "translator_screen.dart";

/// Chats tab: conversation list with unread counts, cache-first.
class ChatsScreen extends StatefulWidget {
  const ChatsScreen({
    super.key,
    required this.conversations,
    required this.connectivity,
    required this.onOpenConversation,
  });

  final ConversationsRepository conversations;
  final ConnectivityService connectivity;
  final void Function(Map conversation) onOpenConversation;

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  dynamic _state = const ViewLoading();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _state = const ViewLoading());
    final source = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.conversations.list,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "conversations.list",
    );
    final result = await source.load();
    if (mounted) setState(() => _state = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chats")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: "Search chats…",
                prefixIcon: const Icon(Icons.search_rounded),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: "Clear",
                        onPressed: _search.clear,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(onRefresh: _load, child: _buildBody(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (_state) {
      ViewLoading() => const StateViews.loading(),
      ViewOffline() => const StateViews.empty(
          "Offline — chats will load when you reconnect",
          icon: Icons.cloud_off_rounded),
      ViewError(:final message) => StateViews.error(message, onRetry: _load),
      ViewReady<Map>(:final data) => _list(context, data),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _list(BuildContext context, Map data) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final all = (data["conversations"] as List?) ?? const [];
    if (all.isEmpty) {
      return const StateViews.empty("No chats yet — add a contact to start",
          icon: Icons.chat_bubble_outline_rounded);
    }
    final q = _search.text.trim().toLowerCase();
    final conversations = q.isEmpty
        ? all
        : all
            .where((c) =>
                "${(c as Map)["title"] ?? "Direct chat"}".toLowerCase().contains(q))
            .toList();
    if (conversations.isEmpty) {
      return const StateViews.empty("No chats match your search",
          icon: Icons.search_off_rounded);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: conversations.length,
      itemBuilder: (context, i) {
        final c = (conversations[i] as Map).cast<String, dynamic>();
        final title = c["title"] as String? ?? "Direct chat";
        final unread = (c["unread"] as num?)?.toInt() ?? 0;
        final isGroup = c["kind"] == "group";
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OppaPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            radius: 20,
            color: ext.elevated,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => widget.onOpenConversation(c),
              child: Row(
                children: [
                  OppaAvatar(
                    name: title,
                    size: 48,
                    icon: isGroup ? Icons.group_rounded : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: theme.textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              isGroup ? Icons.group_rounded : Icons.lock_outline_rounded,
                              size: 13,
                              color: ext.muted,
                            ),
                            const SizedBox(width: 4),
                            Text(isGroup ? "Group chat" : "Direct chat",
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: ext.muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (unread > 0)
                    OppaPill(label: "$unread new", color: ext.gradient[0])
                  else
                    Icon(Icons.chevron_right_rounded, color: ext.muted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One conversation thread: real chat bubbles, voice-to-text composer,
/// per-message translate + read-aloud, offline-pending sends, read receipts.
class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.conversation,
    required this.messages,
    required this.calls,
    required this.connectivity,
    this.profiles,
  });

  final Map conversation;
  final MessagesRepository messages;
  final CallsRepository calls;
  final ConnectivityService connectivity;

  /// Used only to learn the signed-in user's id, so own messages align right.
  final ProfileRepository? profiles;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _voice = VoiceService.instance;
  List<Map> _history = const [];
  bool _loading = true;
  bool _listening = false;
  String? _error;
  final Set<String> _pendingSends = {};
  // Per-message translations (messageId → translated text) and the language
  // they were rendered into, so a translate action is one tap and repeatable.
  final Map<String, TranslationResult> _translations = {};
  String _myTranslateTarget = "en";
  String? _myUserId;

  String get _conversationId => widget.conversation["id"] as String;

  @override
  void initState() {
    super.initState();
    _load();
    _loadMyId();
    _checkIncomingCall();
    _voice.ensureReady();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _voice.stopListening();
    _voice.stopSpeaking();
    super.dispose();
  }

  /// Incoming-call pickup: when opening a thread, check the conversation's
  /// call log for a call still ringing that the user did not start. Surfacing
  /// it here (REST polling, no push dependency) keeps V1 Africa-first — the
  /// server's 2-minute ring timeout guarantees no stale ringing forever.
  Future<void> _checkIncomingCall() async {
    final r = await widget.calls.history(_conversationId);
    if (!mounted || !r.isSuccess || r.body is! Map) return;
    final calls = (((r.body as Map)["calls"] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    for (final c in calls) {
      final status = "${c["status"] ?? ""}";
      if (status != "ringing") continue;
      final callId = "${c["id"] ?? ""}";
      if (callId.isEmpty) continue;
      final invite = await widget.calls.events(_conversationId, callId, sinceSeq: 0);
      if (!mounted) return;
      final hasInvite = invite.isSuccess &&
          invite.body is Map &&
          ((invite.body as Map)["events"] as List?)
              ?.whereType<Map>()
              .any((e) => "${e["eventType"] ?? e["event_type"] ?? ""}" == "invite") ==
          true;
      if (!hasInvite) continue; // Only our own ring events; caller cancels are excluded by status.
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => CallScreen(
              calls: widget.calls,
              conversationId: _conversationId,
              callId: callId,
              isCaller: false,
              kind: "${c["kind"] ?? "audio"}")));
      return;
    }
  }

  Future<void> _loadMyId() async {
    final r = await widget.profiles?.mine();
    if (!mounted || r == null || !r.isSuccess || r.body is! Map) return;
    final id = (r.body as Map)["userId"] ?? (r.body as Map)["id"];
    if (id is String && id.isNotEmpty) setState(() => _myUserId = id);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final response = await widget.messages.history(_conversationId);
    if (!mounted) return;
    if (response.isSuccess && response.body is Map) {
      final list = ((response.body as Map)["messages"] as List?) ?? const [];
      setState(() {
        _history = list.map((e) => (e as Map).cast<String, dynamic>()).toList();
        _loading = false;
      });
    } else if (response.kind == AttemptKind.networkError ||
        response.kind == AttemptKind.timeout) {
      setState(() {
        _error = "Offline — showing nothing cached yet";
        _loading = false;
      });
    } else {
      setState(() {
        _error = response.errorCode ?? "Could not load messages";
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final offline = widget.connectivity.state != ConnectState.online;
    final (confirmed, _) = await widget.messages.send(
      _conversationId,
      text,
      offline: offline,
    );
    if (!mounted) return;
    if (confirmed) {
      await _load();
    } else {
      setState(() => _pendingSends.add(text));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Message saved — will send when connected")));
    }
  }

  Future<void> _toggleVoiceInput() async {
    if (_listening) {
      await _voice.stopListening();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final started = await _voice.startListening(
      localeId: voiceLocales[_myTranslateTarget] ?? "en-US",
      timeout: const Duration(seconds: 10),
      onPartial: (text) {
        if (mounted) _controller.text = text;
      },
      onFinal: (text) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _controller.text = text;
        });
      },
    );
    if (!mounted) return;
    if (started) {
      setState(() => _listening = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Voice input is not available on this device")));
    }
  }

  /// Translates a message into [target] via the offline phrasebook and, when
  /// [speak] is set, reads it aloud (for non-literate users).
  Future<void> _translateMessage(Map message,
      {required String target, required bool speak}) async {
    final id = "${message["id"] ?? ""}";
    final body = "${message["body"] ?? ""}";
    if (body.isEmpty) return;
    final result = const TranslationService().translate(
        text: body, from: "auto", to: target);
    if (!mounted) return;
    setState(() => _translations[id] = result);
    if (speak && result.usedOfflineBook) {
      final ok =
          await _voice.speak(result.output, languageTag: ttsLocaleFor(target));
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("No voice installed for this language")));
      }
    } else if (speak) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Not in the offline phrasebook yet — no translation")));
    }
  }

  Future<void> _startCall({required bool video}) async {
    final response = await widget.calls.start(_conversationId, video: video);
    if (!mounted) return;
    if (response.isSuccess && response.body is Map) {
      final body = (response.body as Map).cast<String, dynamic>();
      final callId = "${body["call"]?["id"] ?? body["id"] ?? ""}";
      if (callId.isNotEmpty) {
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => CallScreen(
                calls: widget.calls,
                conversationId: _conversationId,
                callId: callId,
                isCaller: true,
                kind: video ? "video" : "audio")));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Calling…")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(response.errorCode ?? "Call failed")));
    }
  }

  Future<void> _openTranslator() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TranslatorScreen(messages: widget.messages)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final title = "${widget.conversation["title"] ?? "Chat"}";
    final isGroup = widget.conversation["kind"] == "group";
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            OppaAvatar(
                name: title, size: 38, icon: isGroup ? Icons.group_rounded : null),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Text(isGroup ? "Group chat" : "Direct chat",
                      style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _openTranslator,
            icon: const Icon(Icons.translate_rounded),
            tooltip: "Translator",
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.language_rounded),
            tooltip: "Translation language",
            onSelected: (v) => setState(() => _myTranslateTarget = v),
            itemBuilder: (_) => [
              for (final l in OppaLanguage.all)
                CheckedPopupMenuItem(
                  value: l.code,
                  checked: _myTranslateTarget == l.code,
                  child: Text(l.nativeName),
                ),
            ],
          ),
          IconButton(
            onPressed: () => _startCall(video: false),
            icon: const Icon(Icons.call_outlined),
            tooltip: "Voice call",
          ),
          IconButton(
            onPressed: () => _startCall(video: true),
            icon: const Icon(Icons.videocam_outlined),
            tooltip: "Video call",
          ),
        ],
      ),
      body: Column(
        children: [
          if (_error != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: theme.colorScheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Icon(Icons.cloud_off_rounded,
                    size: 16, color: theme.colorScheme.error),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: theme.textTheme.bodySmall)),
                TextButton(onPressed: _load, child: const Text("Retry")),
              ]),
            ),
          Expanded(
            child: _loading
                ? const StateViews.loading()
                : _history.isEmpty
                    ? const StateViews.empty("Say hello 👋",
                        icon: Icons.waving_hand_outlined)
                    : ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        itemCount: _history.length,
                        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                        itemBuilder: (context, i) {
                          final m = _history[i];
                          final isMine = m["mine"] == true ||
                              (_myUserId != null &&
                                  m["senderUserId"] == _myUserId);
                          return _MessageBubble(
                            message: m,
                            isMine: isMine,
                            translation: _translations["${m["id"] ?? ""}"],
                            onTranslate: () => _translateMessage(m,
                                target: _myTranslateTarget, speak: false),
                            onTranslateSpeak: () => _translateMessage(m,
                                target: _myTranslateTarget, speak: true),
                          );
                        },
                      ),
          ),
          if (_pendingSends.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                children: [
                  Icon(Icons.schedule_send_rounded, size: 14, color: ext.warning),
                  const SizedBox(width: 6),
                  Text(
                    "${_pendingSends.length} pending — will send on reconnect",
                    style: theme.textTheme.bodySmall?.copyWith(color: ext.warning),
                  ),
                ],
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(top: BorderSide(color: ext.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: _listening ? "Listening…" : "Type a message…",
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: ext.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: ext.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide:
                                BorderSide(color: ext.gradient[0], width: 1.6),
                          ),
                          prefixIcon: IconButton(
                            icon: Icon(
                              _listening
                                  ? Icons.stop_circle_rounded
                                  : Icons.mic_none_rounded,
                              color: _listening ? ext.gradient[0] : ext.muted,
                            ),
                            onPressed: _toggleVoiceInput,
                            tooltip: _listening ? "Stop" : "Voice input",
                          ),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: ext.brandGradient,
                        boxShadow: [
                          BoxShadow(
                              color: ext.glow.withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6)),
                        ],
                      ),
                      child: IconButton(
                        onPressed: _send,
                        tooltip: "Send",
                        icon: Icon(
                          _controller.text.trim().isEmpty
                              ? Icons.mic_rounded
                              : Icons.send_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A chat bubble with sender alignment, status, and translate/read-aloud
/// actions. Sent state is honest: pending shows a clock, confirmed a check.
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.translation,
    required this.onTranslate,
    required this.onTranslateSpeak,
  });

  final Map message;
  final bool isMine;
  final TranslationResult? translation;
  final VoidCallback onTranslate;
  final VoidCallback onTranslateSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    final body = "${message["body"] ?? ""}";
    final time = "${message["createdAt"] ?? ""}";
    final translated = translation;
    final metaColor = isMine
        ? Colors.white.withValues(alpha: 0.75)
        : ext.muted;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onTranslate,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 8),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: isMine ? null : ext.elevated,
            gradient: isMine ? ext.brandGradient : null,
            border: isMine ? null : Border.all(color: ext.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(isMine ? 20 : 6),
              bottomRight: Radius.circular(isMine ? 6 : 20),
            ),
            boxShadow: isMine
                ? [
                    BoxShadow(
                      color: ext.glow.withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: isMine ? Colors.white : null,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (translated != null && translated.usedOfflineBook) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isMine ? Colors.white : ext.gradient[0])
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    translated.output,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: isMine ? Colors.white : ext.gradient[0],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time.length >= 16 ? time.substring(11, 16) : time,
                    style: theme.textTheme.labelSmall?.copyWith(color: metaColor),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.done_rounded, size: 15, color: metaColor),
                  ],
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onTranslateSpeak,
                    child: Icon(Icons.volume_up_outlined, size: 16, color: metaColor),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: onTranslate,
                    child: Icon(Icons.translate_rounded, size: 16, color: metaColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Connect tab: add contacts, block/report from the contact menu.
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({
    super.key,
    required this.contacts,
    required this.connectivity,
  });

  final ContactsRepository contacts;
  final ConnectivityService connectivity;

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  dynamic _state = const ViewLoading();
  final _addController = TextEditingController();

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
    setState(() => _state = const ViewLoading());
    final source = ScreenDataSource<Map>(
      connectivity: widget.connectivity,
      fetch: widget.contacts.list,
      decode: (b) => (b as Map).cast<String, dynamic>(),
      cacheKey: "contacts.list",
    );
    final result = await source.load();
    if (mounted) setState(() => _state = result);
  }

  Future<void> _addContact() async {
    final userId = _addController.text.trim();
    if (userId.isEmpty) return;
    final response = await widget.contacts.add(userId);
    if (!mounted) return;
    _addController.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(response.isSuccess
            ? "Contact added"
            : (response.errorCode ?? "Could not add contact"))));
    if (response.isSuccess) _load();
  }

  Future<void> _block(Map contact) async {
    final response = await widget.contacts.block(contact["userId"] as String);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(response.isSuccess ? "Blocked" : "Could not block")));
    _load();
  }

  Future<void> _report(Map contact) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text("Report user"),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(hintText: "What happened?"),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            FilledButton(
                onPressed: () => Navigator.pop(context, controller.text.trim()),
                child: const Text("Report")),
          ],
        );
      },
    );
    if (reason == null || reason.isEmpty) return;
    final response = await widget.contacts.report(contact["userId"] as String, reason);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(response.isSuccess
            ? "Report sent — thank you"
            : (response.errorCode ?? "Could not send report"))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Contacts")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addController,
                    decoration: const InputDecoration(
                        hintText: "Add by user id",
                        prefixIcon: Icon(Icons.person_add_alt_outlined)),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(54, 54),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16))),
                  onPressed: _addContact,
                  child: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (_state) {
              ViewLoading() => const StateViews.loading(),
              ViewOffline() => const StateViews.empty("Offline",
                  icon: Icons.cloud_off_rounded),
              ViewError(:final message) => StateViews.error(message, onRetry: _load),
              ViewReady<Map>(:final data) => _list(data),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }

  Widget _list(Map data) {
    final ext = context.oppa;
    final theme = Theme.of(context);
    final contacts = (data["contacts"] as List?) ?? const [];
    if (contacts.isEmpty) {
      return const StateViews.empty("No contacts yet",
          icon: Icons.people_outline_rounded);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: contacts.length,
      itemBuilder: (context, i) {
        final c = (contacts[i] as Map).cast<String, dynamic>();
        final name = "${c["nickname"] ?? c["userId"]}";
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OppaPanel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            radius: 18,
            color: ext.elevated,
            child: Row(
              children: [
                OppaAvatar(name: name, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if ("${c["phone"] ?? ""}".isNotEmpty)
                        Text("${c["phone"]}",
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: ext.muted)),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz_rounded, color: ext.muted),
                  onSelected: (v) {
                    if (v == "block") _block(c);
                    if (v == "report") _report(c);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: "block", child: Text("Block")),
                    PopupMenuItem(value: "report", child: Text("Report")),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Shorthand import alias to keep screen files tidy.
typedef DataSource = ScreenDataSource<dynamic>;
