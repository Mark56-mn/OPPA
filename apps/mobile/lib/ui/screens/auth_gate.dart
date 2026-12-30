import "package:material_ui/material_ui.dart";
import "package:flutter/services.dart";

import "../../core/device_key_manager.dart";
import "../../core/session_store.dart";
import "../../core/voice_service.dart";
import "../../design/oppa_themes.dart";
import "../widgets/oppa_ui.dart";

/// Real auth journey: phone → OTP → profile (voice name) → session.
/// The profile step supports voice input for users who cannot spell —
/// "Tap to speak your name" (approved UI). Device id is generated once and
/// kept in secure storage; the server binds sessions to it.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.session,
    required this.themeId,
    required this.onThemeChanged,
  });

  final SessionStore session;
  final OppaThemeId themeId;
  final void Function(OppaThemeId) onThemeChanged;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

enum _AuthStep { phone, otp, profile }

class _AuthGateState extends State<AuthGate> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _codeFocus = FocusNode();
  final _deviceKeys = DeviceKeyManager();
  final _voice = VoiceService.instance;
  _AuthStep _step = _AuthStep.phone;
  bool _sending = false;
  bool _verifying = false;
  bool _savingProfile = false;
  bool _listening = false;
  bool _voiceMode = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _voice.ensureReady();
    _codeFocus.addListener(() => setState(() {}));
    _codeController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _nameController.dispose();
    _codeFocus.dispose();
    _voice.stopListening();
    _voice.stopSpeaking();
    super.dispose();
  }

  Future<String> _deviceId() => _deviceKeys.publicKeyPem();

  Future<void> _sendOtp() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final phone = _phoneController.text.trim();
      final response = await widget.session.requestOtp(phone);
      if (!mounted) return;
      if (response.isSuccess) {
        setState(() => _step = _AuthStep.otp);
      } else {
        setState(() => _error = response.errorCode ?? "Could not send the code");
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final deviceId = await _deviceId();
      final response = await widget.session.verifyOtp(
        _phoneController.text.trim(),
        _codeController.text.trim(),
        deviceId,
      );
      if (!mounted) return;
      if (response.isSuccess) {
        // Session is live; the name step is a local profile save before the
        // shell swaps in. Users can also skip and add it later in Me.
        setState(() => _step = _AuthStep.profile);
      } else {
        setState(() => _error = response.errorCode ?? "Verification failed");
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _toggleListenName() async {
    if (_listening) {
      await _voice.stopListening();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final started = await _voice.startListening(
      localeId: voiceLocales["en"] ?? "en-US",
      timeout: const Duration(seconds: 6),
      onPartial: (text) {
        if (mounted) _nameController.text = text;
      },
      onFinal: (text) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _nameController.text = text;
        });
        // Read the name back so non-literate users confirm what was heard.
        _voice.speak(text, languageTag: voiceLocales["en"] ?? "en-US");
      },
    );
    if (!mounted) return;
    setState(() => _listening = started);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              "Voice input is not available on this device — type your name instead")));
      setState(() => _voiceMode = false);
    }
  }

  Future<void> _finishProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      // Skip: the shell handles a blank profile; user can add it in Me.
      widget.session.completeOnboarding();
      return;
    }
    setState(() => _savingProfile = true);
    try {
      await widget.session.completeOnboarding(displayName: name);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = context.oppa;
    return Scaffold(
      body: OppaBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      if (_step != _AuthStep.phone)
                        IconButton(
                          tooltip: "Back",
                          onPressed: () => setState(() {
                            _error = null;
                            _step = _step == _AuthStep.profile
                                ? _AuthStep.otp
                                : _AuthStep.phone;
                          }),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      const Spacer(),
                      if (_step != _AuthStep.phone)
                        const OppaWordmark(fontSize: 18),
                    ],
                  ),
                ),
                SizedBox(height: _step == _AuthStep.phone ? 12 : 4),
                Center(child: OppaOrb(size: _step == _AuthStep.phone ? 86 : 56)),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: switch (_step) {
                    _AuthStep.phone => _phoneStep(theme, ext),
                    _AuthStep.otp => _otpStep(theme, ext),
                    _AuthStep.profile => _profileStep(theme, ext),
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: theme.colorScheme.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            size: 18, color: theme.colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: TextStyle(
                                  color: theme.colorScheme.error, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                ThemePicker(
                  selected: widget.themeId,
                  onThemeChanged: widget.onThemeChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _phoneStep(ThemeData theme, OppaThemeExt ext) => Column(
        key: const ValueKey("phone"),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const Center(child: OppaWordmark(fontSize: 32)),
          const SizedBox(height: 24),
          Text("Welcome to OPPA",
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            "Connect with friends, family and businesses. Send money, shop, make calls and more.",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: ext.muted),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            decoration: const InputDecoration(
              labelText: "Phone number",
              hintText: "+234 801 234 5678",
              prefixIcon: Icon(Icons.phone_iphone_rounded),
            ),
            onSubmitted: (_) => _sending ? null : _sendOtp(),
          ),
          const SizedBox(height: 16),
          OppaGradientButton(
            label: "Get Started",
            loading: _sending,
            onPressed: _sending ? null : _sendOtp,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _sending ? null : _sendOtp,
            child: const Text("I already have an account"),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.language_rounded, size: 16, color: ext.muted),
              const SizedBox(width: 6),
              Text("English",
                  style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
            ],
          ),
        ],
      );

  Widget _otpStep(ThemeData theme, OppaThemeExt ext) => Column(
        key: const ValueKey("otp"),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text("Verify your number", style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text("We sent a 6-digit code to",
              style: theme.textTheme.bodyMedium?.copyWith(color: ext.muted)),
          Text(
            _phoneController.text.trim(),
            style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 24),
          _OtpBoxes(
            controller: _codeController,
            focusNode: _codeFocus,
            onCompleted: _verifying ? null : _verifyOtp,
          ),
          const SizedBox(height: 24),
          OppaGradientButton(
            label: "Verify",
            loading: _verifying,
            onPressed: _verifying ? null : _verifyOtp,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Didn't get the code?",
                  style: theme.textTheme.bodySmall?.copyWith(color: ext.muted)),
              TextButton(
                onPressed: _sending ? null : _sendOtp,
                child: Text(_sending ? "Sending…" : "Resend code"),
              ),
            ],
          ),
          Center(
            child: TextButton(
              onPressed: _verifying
                  ? null
                  : () => setState(() {
                        _error = null;
                        _codeController.clear();
                        _step = _AuthStep.phone;
                      }),
              child: const Text("Change number"),
            ),
          ),
        ],
      );

  Widget _profileStep(ThemeData theme, OppaThemeExt ext) => Column(
        key: const ValueKey("profile"),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: OppaAvatar(
              name: _nameController.text,
              size: 88,
              icon: Icons.person_rounded,
            ),
          ),
          const SizedBox(height: 16),
          Text("My Profile", textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text("What should we call you?",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: ext.muted)),
          const SizedBox(height: 20),
          // Voice / type mode switch (approved UI: "Type ⌨ | 🎙 Speak").
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.keyboard_alt_outlined),
                  label: Text("Type")),
              ButtonSegment(
                  value: true, icon: Icon(Icons.mic_rounded), label: Text("Speak")),
            ],
            selected: {_voiceMode},
            onSelectionChanged: (s) => setState(() => _voiceMode = s.first),
          ),
          const SizedBox(height: 20),
          if (_voiceMode) ...[
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _toggleListenName,
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _listening ? ext.brandGradient : null,
                        color: _listening ? null : ext.elevated,
                        border: Border.all(
                            color: _listening
                                ? Colors.transparent
                                : ext.gradient[0].withValues(alpha: 0.5),
                            width: 1.5),
                        boxShadow: _listening
                            ? [
                                BoxShadow(
                                    color: ext.glow.withValues(alpha: 0.45),
                                    blurRadius: 26,
                                    spreadRadius: 2),
                              ]
                            : null,
                      ),
                      child: Icon(
                        _listening ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 38,
                        color: _listening ? Colors.white : ext.gradient[0],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _listening ? "Listening… say your name" : "Tap to speak your name",
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Approved flow: speak → EDIT the transcription → confirm.
            // Speech recognition is imperfect; the user must be able to fix
            // what was heard before it is saved to their profile.
            TextField(
              controller: _nameController,
              maxLength: 80,
              enabled: !_listening,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              decoration: InputDecoration(
                labelText: "Check and edit your name",
                helperText: "Is this right? Tap to correct it",
                suffixIcon: _nameController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: "Clear",
                        onPressed: () => setState(() => _nameController.clear()),
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ] else ...[
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              maxLength: 80,
              autofocus: true,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              decoration: const InputDecoration(
                  labelText: "Your name", prefixIcon: Icon(Icons.badge_outlined)),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          OppaGradientButton(
            label: _nameController.text.trim().isEmpty
                ? "Skip — add it later"
                : "Confirm and continue",
            loading: _savingProfile,
            onPressed: _savingProfile ? null : _finishProfile,
          ),
          TextButton(
            onPressed: _savingProfile ? null : () => widget.session.completeOnboarding(),
            child: const Text("Skip for now"),
          ),
        ],
      );
}

/// Six rounded code boxes over one hidden text field. Tapping anywhere in the
/// row opens the keyboard; each digit fills the next box.
class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focusNode, this.onCompleted});

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback? onCompleted;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final code = controller.text;
    final focused = focusNode.hasFocus;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => focusNode.requestFocus(),
      child: Stack(
        children: [
          Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) {
                if (v.length == 6) onCompleted?.call();
              },
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ext.elevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: i == code.length && focused && code.length < 6
                            ? ext.gradient[0]
                            : (i < code.length ? ext.gradient[0].withValues(alpha: 0.55) : ext.border),
                        width: i == code.length && focused && code.length < 6 ? 1.8 : 1.2,
                      ),
                    ),
                    child: Text(
                      i < code.length ? code[i] : "",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Theme chooser shown at onboarding: three live preview cards
/// (OPPA Pulse, OPPA Sunrise, OPPA Earth).
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key, this.onThemeChanged, this.selected});

  final void Function(OppaThemeId)? onThemeChanged;
  final OppaThemeId? selected;

  @override
  Widget build(BuildContext context) {
    final active = selected ?? context.oppa.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Choose your theme",
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.oppa.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final t in OppaThemeId.values) ...[
              if (t != OppaThemeId.values.first) const SizedBox(width: 10),
              Expanded(
                child: _ThemePreview(
                  tokens: oppaTokens[t]!,
                  selected: active == t,
                  onTap: onThemeChanged == null ? null : () => onThemeChanged!(t),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.tokens, required this.selected, this.onTap});

  final OppaTokens tokens;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final isDark = t.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? t.gradient[0] : t.border,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                      color: t.glow.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 6)),
                ]
              : null,
        ),
        child: Column(
          children: [
            Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: t.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.white.withValues(alpha: 0.9),
                    t.gradient[0].withValues(alpha: 0.2),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.name.replaceFirst("OPPA ", ""),
              style: TextStyle(
                color: isDark ? t.onSurface : t.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            Text(
              t.tagline,
              style: TextStyle(color: t.muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}
