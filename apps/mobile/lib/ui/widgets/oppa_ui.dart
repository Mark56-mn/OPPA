import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "../../design/oppa_themes.dart";

/// OPPA Pulse orb mark — drawn with gradients so it stays sharp at any size
/// and needs no raster asset (low data footprint).
class OppaOrb extends StatelessWidget {
  const OppaOrb({super.key, this.size = 72, this.glow = true, this.accent = const Color(0xFFF472D0)});

  final double size;
  final bool glow;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.75,
      height: size * 1.75,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (glow)
            Container(
              width: size * 1.75,
              height: size * 1.75,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF7C3AED).withValues(alpha: 0.38),
                  const Color(0xFF7C3AED).withValues(alpha: 0.0),
                ]),
              ),
            ),
          // Orbit ring
          Transform.rotate(
            angle: -0.32,
            child: Container(
              width: size * 1.45,
              height: size * 0.56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size),
                border: Border.all(
                  color: accent.withValues(alpha: 0.75),
                  width: math.max(1.4, size * 0.028),
                ),
              ),
            ),
          ),
          // Orb body
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.35, -0.4),
                radius: 1.05,
                colors: [
                  Color(0xFFD8C4FF),
                  Color(0xFFA66BFF),
                  Color(0xFF6A2BE0),
                  Color(0xFF24095E),
                  Color(0xFF0C0620),
                ],
                stops: [0.0, 0.22, 0.55, 0.86, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.65),
                  blurRadius: size * 0.42,
                  spreadRadius: size * 0.02,
                ),
              ],
            ),
            child: Container(
              margin: EdgeInsets.all(size * 0.045),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                  width: size * 0.022,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "OPPA" wordmark with the small PULSE brand line under it.
class OppaWordmark extends StatelessWidget {
  const OppaWordmark({super.key, this.fontSize = 28, this.showPulse = true, this.color});

  final double fontSize;
  final bool showPulse;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = color ?? theme.colorScheme.onSurface;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "OPPA",
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w900,
            fontSize: fontSize,
            letterSpacing: fontSize * 0.11,
            height: 1.05,
          ),
        ),
        if (showPulse) ...[
          SizedBox(height: fontSize * 0.08),
          Text(
            "PULSE",
            style: TextStyle(
              color: context.oppa.gradient[0],
              fontWeight: FontWeight.w700,
              fontSize: fontSize * 0.4,
              letterSpacing: fontSize * 0.26,
              height: 1.1,
            ),
          ),
        ],
      ],
    );
  }
}

/// Full-width brand-gradient primary action (52+ dp target, stable width
/// while loading).
class OppaGradientButton extends StatelessWidget {
  const OppaGradientButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final enabled = onPressed != null && !loading;
    final radius = BorderRadius.circular(18);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ],
      ],
    );
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            colors: enabled ? ext.gradient : [ext.gradient[0], ext.gradient[1]],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: ext.glow.withValues(alpha: 0.38),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded hero/surface panel used for balance cards and headers.
class OppaPanel extends StatelessWidget {
  const OppaPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.gradient,
    this.color,
    this.borderColor,
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final List<Color>? gradient;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final shape = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: shape,
        color: gradient == null ? (color ?? Theme.of(context).colorScheme.surface) : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                colors: gradient!,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        border: Border.all(color: borderColor ?? ext.border),
        boxShadow: gradient == null
            ? null
            : [
                BoxShadow(
                  color: ext.glow.withValues(alpha: 0.30),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Tinted rounded-square icon container (quick actions, list leading icons).
class OppaIconBadge extends StatelessWidget {
  const OppaIconBadge({super.key, required this.icon, this.color, this.size = 46, this.iconSize});

  final IconData icon;
  final Color? color;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.oppa.gradient[0];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: c.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, color: c, size: iconSize ?? size * 0.5),
    );
  }
}

/// Initial avatar with brand gradient fill.
class OppaAvatar extends StatelessWidget {
  const OppaAvatar({super.key, required this.name, this.size = 44, this.icon});

  final String name;
  final double size;
  final IconData? icon;

  static String initial(String s) {
    final t = s.trim();
    return t.isEmpty ? "?" : t.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: ext.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: ext.glow.withValues(alpha: 0.30),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: icon != null
          ? Icon(icon, color: Colors.white, size: size * 0.5)
          : Text(
              initial(name),
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

/// Small rounded status label.
class OppaPill extends StatelessWidget {
  const OppaPill({super.key, required this.label, this.color, this.icon});

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.oppa.gradient[0];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Section heading with an optional trailing action.
class OppaSectionTitle extends StatelessWidget {
  const OppaSectionTitle(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Soft gradient page backdrop for onboarding and other hero screens.
class OppaBackdrop extends StatelessWidget {
  const OppaBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ext = context.oppa;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: bg)),
        Positioned(
          top: -120,
          left: -80,
          child: _Glow(color: ext.gradient[0].withValues(alpha: 0.28), size: 320),
        ),
        Positioned(
          bottom: -140,
          right: -100,
          child: _Glow(color: ext.gradient[1].withValues(alpha: 0.26), size: 340),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

/// Formats integer minor units (kobo) as naira: 125000 → "₦ 1,250.00".
/// Reads a minor-unit amount from API JSON. Postgres bigint values arrive as
/// numeric strings, so accept int, num and String.
int oppaMinor(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String oppaMoney(num minor, {bool symbol = true}) {
  final value = minor / 100;
  final fixed = value.toStringAsFixed(2);
  final parts = fixed.split(".");
  final whole = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    final fromEnd = whole.length - i;
    buf.write(whole[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(",");
  }
  return "${symbol ? "₦ " : ""}$buf.${parts[1]}";
}
