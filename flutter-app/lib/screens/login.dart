import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../state/auth.dart';
import '../theme.dart';

/// Asks the person to sign in when an action needs an account.
/// Returns true when they are signed in afterwards.
Future<bool> requireSignIn(BuildContext context,
    {String reason = 'Sign in to save places and trips.'}) async {
  final auth = context.read<AuthState>();
  if (auth.signedIn) return true;
  await Navigator.of(context, rootNavigator: true)
      .push(MaterialPageRoute(builder: (_) => LoginScreen(reason: reason)));
  return auth.signedIn;
}

// Colours taken from the website's mobile login (Tailwind palette).
class _C {
  /// Set from the app theme at the top of the login screen's build.
  static bool dark = false;
  static Color _p(int light, int darkValue) => Color(dark ? darkValue : light);

  static Color get bg => _p(0xFFF6F1E7, 0xFF000000);
  static Color get surface => _p(0xFFFFFFFF, 0xFF0D0D0D);
  static Color get slate900 => _p(0xFF0F172A, 0xFFF4F4F4);
  static Color get slate700 => _p(0xFF334155, 0xFFD0D0D0);
  static Color get slate600 => _p(0xFF475569, 0xFFB8B8B8);
  static Color get slate500 => _p(0xFF64748B, 0xFF9A9A9A);
  static Color get slate400 => _p(0xFF94A3B8, 0xFF7A7A7A);
  static Color get slate300 => _p(0xFFCBD5E1, 0xFF4A4A4A);
  static Color get slate200 => _p(0xFFE2E8F0, 0xFF262626);
  // The accent: green on Light, the orange accent on the black Dark theme.
  static Color get emerald50 => _p(0xFFECFDF5, 0xFF1E130B);
  static Color get emerald400 => _p(0xFF34D399, 0xFFF08A52);
  static Color get emerald600 => _p(0xFF059669, 0xFFF08A52);
  static Color get emerald700 => _p(0xFF047857, 0xFFF2A06E);
  static Color get onAccent => dark ? Colors.black : Colors.white;
  static Color get ring =>
      dark ? const Color(0x2EF08A52) : const Color(0x2E10B981);
  static Color get buttonShadow =>
      dark ? const Color(0x4DF08A52) : const Color(0x4D059669);
  static Color get red => _p(0xFFE14434, 0xFFFF6A57);
  static Color get rose50 => _p(0xFFFFF1F2, 0xFF2A0F14);
  static Color get rose200 => _p(0xFFFECDD3, 0xFF5C1F2A);
  static Color get rose700 => _p(0xFFBE123C, 0xFFFF8FA3);
}

String _digits(String v) {
  final d = v.replaceAll(RegExp(r'\D'), '');
  return d.length > 10 ? d.substring(0, 10) : d;
}

/// The Saafera mobile login, the same as saafera.com on a phone: photo banner
/// with the logo, "Explore More. Fulfill Soul.", then a white sheet with
/// Log In / Sign Up.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.reason, this.startWithSignup = false});
  final String? reason;
  final bool startWithSignup;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();

  late bool _signup = widget.startWithSignup;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPw = false;
  bool _remember = true;
  bool _privacyOk = false;
  bool _termsOk = false;
  bool _submitting = false;
  String? _error;

  bool get _agreed => _privacyOk && _termsOk;

  @override
  void dispose() {
    _intro.dispose();
    for (final c in [_name, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _switch(bool signup) => setState(() {
        _signup = signup;
        _error = null;
      });

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final phone = _phone.text;
    final password = _password.text;

    String? problem;
    if (_signup) {
      if (!_agreed) {
        problem =
            'Please accept both the Privacy Policy and the Terms of Service to continue.';
      } else if (_name.text.trim().length < 2) {
        problem = 'Enter your name';
      }
    }
    problem ??= !RegExp(r'^[6-9]\d{9}$').hasMatch(phone)
        ? 'Enter a valid 10-digit Indian mobile number'
        : null;
    if (problem == null && _signup && password.length < 6) {
      problem = 'Password must be at least 6 characters';
    }
    if (problem == null && !_signup && password.isEmpty) {
      problem = 'Enter your password';
    }
    if (problem == null && _signup && password != _confirm.text) {
      problem = 'Passwords do not match';
    }
    if (problem != null) return setState(() => _error = problem);

    setState(() => _submitting = true);
    final auth = context.read<AuthState>();
    try {
      if (_signup) {
        await auth.signup(
          name: _name.text.trim(),
          phone: phone,
          password: password,
          confirmPassword: _confirm.text,
        );
      } else {
        await auth.login(phone, password, remember: _remember);
      }
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openLegal(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);

  /// 0..1 progress of the intro between [from] and [to] (fractions of 1.4 s).
  Animation<double> _seg(double from, double to) => CurvedAnimation(
      parent: _intro,
      curve: Interval(from, to, curve: const Cubic(0.16, 1, 0.3, 1)));

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    _C.dark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        // Follows the app theme: the website's light look, or pure black.
        data: Theme.of(context),
        child: Scaffold(
          backgroundColor: _C.bg,
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              // ── Hero photo banner ──
              _Reveal(
                anim: _seg(0, 0.5),
                scaleFrom: 1.12,
                child: SizedBox(
                  height: 224 + top,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(40)),
                    child: Stack(fit: StackFit.expand, children: [
                      Image.asset('assets/images/login-hero.jpg',
                          fit: BoxFit.cover),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x73000000),
                              Color(0x1A000000),
                              Color(0x00000000)
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 64,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [_C.bg, _C.bg.withAlpha(0)],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        top: top + 24,
                        child: _Reveal(
                          anim: _seg(0.2, 0.55),
                          slideX: -16,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/logo.jpg', width: 96),
                          ),
                        ),
                      ),
                      if (canPop)
                        Positioned(
                          right: 16,
                          top: top + 16,
                          child: Material(
                            color: const Color(0x55000000),
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Close',
                              color: Colors.white,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),

              // ── Heading on the cream canvas ──
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Reveal(
                      anim: _seg(0.25, 0.55),
                      slideY: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                            color: _C.emerald50,
                            borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Transform.rotate(
                            angle: -0.31,
                            child: Icon(Icons.flight_rounded,
                                size: 14, color: _C.emerald700),
                          ),
                          const SizedBox(width: 6),
                          Text('Your journey starts here',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _C.emerald700)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AnimatedWords('Explore More.',
                        anim: _seg(0.32, 0.7), color: _C.slate900),
                    _AnimatedWords('Fulfill Soul.',
                        anim: _seg(0.46, 0.85), color: _C.red),
                    const SizedBox(height: 12),
                    _Reveal(
                      anim: _seg(0.62, 0.9),
                      scaleXFrom: 0,
                      child: Container(
                        height: 4,
                        width: 36,
                        decoration: BoxDecoration(
                            color: _C.emerald600,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Reveal(
                      anim: _seg(0.7, 1),
                      slideY: 8,
                      child: SizedBox(
                        width: 272,
                        child: Text(
                          'Smart itineraries, real budgets and unforgettable experiences.',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.6,
                              color: _C.slate500),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bottom-sheet form card ──
              _Reveal(
                anim: _seg(0.35, 0.75),
                slideY: 48,
                child: Container(
                  margin: const EdgeInsets.only(top: 28),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                  constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.55),
                  decoration: BoxDecoration(
                    color: _C.surface,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(36)),
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 40,
                          offset: Offset(0, -12),
                          spreadRadius: -12),
                    ],
                  ),
                  child: _form(canPop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form(bool canPop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _signup ? 'Create account ✨' : 'Welcome back! 👋',
          style: TextStyle(
              fontFamily: Brand.serif,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: _C.slate900,
              letterSpacing: -0.4),
        ),
        const SizedBox(height: 4),
        Text(
          widget.reason ??
              (_signup
                  ? 'Join and start planning in seconds'
                  : 'Log in to continue your adventure'),
          style: TextStyle(fontSize: 14, color: _C.slate500),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
              child: _ToggleBtn(
                  label: 'Log In',
                  active: !_signup,
                  onTap: () => _switch(false))),
          const SizedBox(width: 8),
          Expanded(
              child: _ToggleBtn(
                  label: 'Sign Up',
                  active: _signup,
                  onTap: () => _switch(true))),
        ]),
        const SizedBox(height: 16),
        _Collapse(
          show: _signup,
          below: true,
          child: _Field(
            controller: _name,
            hint: 'Full name',
            icon: Icons.person_outline_rounded,
            autofill: AutofillHints.name,
            capitalize: true,
          ),
        ),
        _PhoneField(controller: _phone),
        const SizedBox(height: 12),
        _Field(
          controller: _password,
          hint: 'Enter your password',
          icon: Icons.lock_outline_rounded,
          obscure: !_showPw,
          autofill:
              _signup ? AutofillHints.newPassword : AutofillHints.password,
          onSubmitted: _signup ? null : (_) => _submit(),
          trailing: IconButton(
            tooltip: _showPw ? 'Hide password' : 'Show password',
            icon: Icon(
                _showPw
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: _C.slate400),
            onPressed: () => setState(() => _showPw = !_showPw),
          ),
        ),
        _Collapse(
          show: _signup,
          below: false,
          child: _Field(
            controller: _confirm,
            hint: 'Confirm password',
            icon: Icons.lock_outline_rounded,
            obscure: !_showPw,
            autofill: AutofillHints.newPassword,
          ),
        ),
        const SizedBox(height: 12),
        if (!_signup)
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _remember = !_remember),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _Check(on: _remember, size: 20),
                  const SizedBox(width: 8),
                  Text('Remember me',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _C.slate600)),
                ]),
              ),
            ),
          )
        else ...[
          _Consent(
            on: _privacyOk,
            onTap: () => setState(() => _privacyOk = !_privacyOk),
            before: 'I have read the ',
            link: 'Privacy Policy',
            after: ' and agree to Saafera using my details as described in it.',
            onLink: () => _openLegal(kPrivacyUrl),
          ),
          const SizedBox(height: 8),
          _Consent(
            on: _termsOk,
            onTap: () => setState(() => _termsOk = !_termsOk),
            before: 'I agree to the ',
            link: 'Terms of Service',
            after: '.',
            onLink: () => _openLegal(kTermsUrl),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _C.rose50,
              border: Border.all(color: _C.rose200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_error!,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _C.rose700)),
          ),
        ],
        const SizedBox(height: 16),
        _SubmitButton(
          label: _submitting
              ? 'Please wait…'
              : (_signup ? 'Create account' : 'Log In'),
          showArrow: !_submitting,
          enabled: !_submitting && (!_signup || _agreed),
          onTap: _submit,
        ),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.verified_user_outlined, size: 14, color: _C.emerald600),
          SizedBox(width: 6),
          Text('Your data is safe with us',
              style: TextStyle(fontSize: 11, color: _C.slate400)),
        ]),
        // App-only: both stores want people to be able to look around without an account.
        if (!canPop)
          Center(
            child: TextButton(
              onPressed: () => context.read<AuthState>().continueAsGuest(),
              style: TextButton.styleFrom(foregroundColor: _C.slate500),
              child: Text('Browse as guest',
                  style: TextStyle(
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                      decorationColor: _C.slate500)),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────────── Pieces ─────────────────────────────

/// Fades (and optionally slides or scales) a child in as [anim] goes 0 → 1.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.anim,
    required this.child,
    this.slideX = 0,
    this.slideY = 0,
    this.scaleFrom = 1,
    this.scaleXFrom,
  });
  final Animation<double> anim;
  final Widget child;
  final double slideX, slideY, scaleFrom;
  final double? scaleXFrom;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: anim,
        child: child,
        builder: (_, c) {
          final t = anim.value.clamp(0.0, 1.0);
          Widget w = c!;
          if (scaleXFrom != null) {
            w = Align(
              alignment: Alignment.centerLeft,
              child: Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.diagonal3Values(
                    scaleXFrom! + (1 - scaleXFrom!) * t, 1, 1),
                child: w,
              ),
            );
            return w;
          }
          if (scaleFrom != 1) {
            w = Transform.scale(
                scale: scaleFrom + (1 - scaleFrom) * t, child: w);
          }
          return Opacity(
            opacity: t,
            child: Transform.translate(
                offset: Offset(slideX * (1 - t), slideY * (1 - t)), child: w),
          );
        },
      );
}

/// Shows or hides a field with a height + fade animation (the website's sign-up fields).
class _Collapse extends StatelessWidget {
  const _Collapse(
      {required this.show, required this.below, required this.child});
  final bool show;
  final bool below; // gap under the child (true) or above it (false)
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Cubic(0.16, 1, 0.3, 1),
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: show ? 1 : 0,
        duration: Duration(milliseconds: 200),
        child: show
            ? Padding(
                padding: below
                    ? EdgeInsets.only(bottom: 12)
                    : EdgeInsets.only(top: 12),
                child: child)
            : SizedBox(width: double.infinity),
      ),
    );
  }
}

/// Heading that fades its words up one after another, like the website.
class _AnimatedWords extends StatelessWidget {
  const _AnimatedWords(this.text, {required this.anim, required this.color});
  final String text;
  final Animation<double> anim;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    return AnimatedBuilder(
      animation: anim,
      builder: (_, __) => Wrap(
        children: [
          for (var i = 0; i < words.length; i++)
            Builder(builder: (_) {
              final start = i / (words.length + 1);
              final t = ((anim.value - start) / (1 - start)).clamp(0.0, 1.0);
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - t)),
                  child: Text(
                    '${words[i]}${i < words.length - 1 ? ' ' : ''}',
                    style: TextStyle(
                      fontFamily: Brand.serif,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      height: 1.12,
                      letterSpacing: -0.6,
                      color: color,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ToggleBtn extends StatelessWidget {
  const _ToggleBtn(
      {required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? _C.emerald50 : _C.surface,
          border: Border.all(color: active ? _C.emerald600 : _C.slate200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: active ? _C.emerald700 : _C.slate500)),
      ),
    );
  }
}

/// Rounded input with a green focus ring, like the website's fields.
class _FieldBox extends StatefulWidget {
  const _FieldBox({required this.builder});
  final Widget Function(FocusNode focus) builder;
  @override
  State<_FieldBox> createState() => _FieldBoxState();
}

class _FieldBoxState extends State<_FieldBox> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    return AnimatedContainer(
      duration: Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: on ? _C.emerald400 : _C.slate200),
        boxShadow: on ? [BoxShadow(color: _C.ring, spreadRadius: 4)] : null,
      ),
      child: widget.builder(_focus),
    );
  }
}

InputDecoration get _inputDecoration => InputDecoration(
      isDense: true,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: EdgeInsets.symmetric(vertical: 15),
      hintStyle: TextStyle(color: _C.slate400, fontSize: 14),
    );

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.trailing,
    this.autofill,
    this.capitalize = false,
    this.onSubmitted,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? trailing;
  final String? autofill;
  final bool capitalize;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return _FieldBox(
      builder: (focus) => Row(children: [
        SizedBox(width: 14),
        Icon(icon, size: 17, color: _C.slate400),
        SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            obscureText: obscure,
            textCapitalization:
                capitalize ? TextCapitalization.words : TextCapitalization.none,
            autofillHints: autofill == null ? null : [autofill!],
            onSubmitted: onSubmitted,
            style: TextStyle(fontSize: 14, color: _C.slate900),
            decoration: _inputDecoration.copyWith(hintText: hint),
          ),
        ),
        trailing ?? SizedBox(width: 12),
      ]),
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return _FieldBox(
      builder: (focus) => Row(children: [
        Container(
          margin: EdgeInsets.only(left: 12),
          padding: EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
              border: Border(right: BorderSide(color: _C.slate200))),
          child: Row(children: [
            Text('🇮🇳', style: TextStyle(fontSize: 16)),
            SizedBox(width: 4),
            Text('+91',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _C.slate700)),
          ]),
        ),
        SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            keyboardType: TextInputType.phone,
            autofillHints: [AutofillHints.telephoneNumberNational],
            inputFormatters: [
              TextInputFormatter.withFunction((_, v) {
                final d = _digits(v.text);
                return TextEditingValue(
                    text: d,
                    selection: TextSelection.collapsed(offset: d.length));
              }),
            ],
            style: TextStyle(fontSize: 14, color: _C.slate900),
            decoration:
                _inputDecoration.copyWith(hintText: 'Enter mobile number'),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(right: 12),
          child: Icon(Icons.smartphone_rounded, size: 17, color: _C.emerald600),
        ),
      ]),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.on, this.size = 16});
  final bool on;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: on ? _C.emerald600 : _C.surface,
          border: Border.all(color: on ? _C.emerald600 : _C.slate300),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: on
            ? Icon(Icons.check_rounded, size: size * 0.72, color: _C.onAccent)
            : null,
      );
}

class _Consent extends StatelessWidget {
  const _Consent({
    required this.on,
    required this.onTap,
    required this.before,
    required this.link,
    required this.after,
    required this.onLink,
  });
  final bool on;
  final VoidCallback onTap;
  final String before, link, after;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontSize: 12, height: 1.45, color: _C.slate500);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: EdgeInsets.only(top: 1), child: _Check(on: on)),
        SizedBox(width: 10),
        Expanded(
          child: Wrap(children: [
            Text(before, style: base),
            GestureDetector(
              onTap: onLink,
              child: Text(link,
                  style: base.copyWith(
                    fontWeight: FontWeight.w700,
                    color: _C.emerald700,
                    decoration: TextDecoration.underline,
                    decorationColor: _C.emerald700,
                  )),
            ),
            Text(after, style: base),
          ]),
        ),
      ]),
    );
  }
}

class _SubmitButton extends StatefulWidget {
  const _SubmitButton(
      {required this.label,
      required this.showArrow,
      required this.enabled,
      required this.onTap});
  final String label;
  final bool showArrow;
  final bool enabled;
  final VoidCallback onTap;
  @override
  State<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<_SubmitButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        child: AnimatedOpacity(
          opacity: widget.enabled ? 1 : 0.6,
          duration: const Duration(milliseconds: 150),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_C.emerald600, _C.emerald700]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: _C.buttonShadow,
                    blurRadius: 16,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(widget.label,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _C.onAccent)),
              if (widget.showArrow) ...[
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 17, color: _C.onAccent),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
