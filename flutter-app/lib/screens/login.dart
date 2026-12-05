import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/ticket.dart';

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

final _phoneFormatter = [
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(10)
];

String? _validatePhone(String? v) => RegExp(r'^[6-9]\d{9}$').hasMatch(v ?? '')
    ? null
    : 'Enter a valid 10-digit mobile number';

const _slides = <(String image, String place, String line)>[
  (
    'assets/images/welcome-1.jpg',
    'Temple by the lake',
    'Golden-hour darshans, mapped and budgeted.'
  ),
  (
    'assets/images/welcome-2.jpg',
    'Coastal hills',
    'One backpack. A plan that fits your wallet.'
  ),
  (
    'assets/images/welcome-3.jpg',
    'Every road',
    'Day trips, road trips and festivals across India.'
  ),
];

// ───────────────────────────── Welcome ─────────────────────────────

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _i = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _i = (_i + 1) % _slides.length);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final s in _slides) {
      precacheImage(AssetImage(s.$1), context);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_i];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Brand.forest,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Slow zoom on each photo, cross-fading between them.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_i),
                tween: Tween(begin: 1.0, end: 1.12),
                duration: const Duration(seconds: 7),
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Image.asset(slide.$1,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Color(0x00000000),
                    Color(0xCC0B2A1F),
                    Color(0xF20B2A1F)
                  ],
                  stops: [0, 0.3, 0.62, 1],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Glass(
                          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset('assets/icon.png',
                                  width: 28, height: 28),
                            ),
                            const SizedBox(width: 8),
                            const Text('Saafera',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontFamily: Brand.serif,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17)),
                          ]),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              context.read<AuthState>().continueAsGuest(),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      layoutBuilder: _leftAligned,
                      child: _Glass(
                        key: ValueKey('p$_i'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.place_rounded,
                              size: 15, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(slide.$2,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Explore more,',
                      style: TextStyle(
                        fontFamily: Brand.serif,
                        fontWeight: FontWeight.w700,
                        fontSize: 46,
                        height: 1.0,
                        letterSpacing: -1,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'fulfil soul.',
                      style: TextStyle(
                          fontFamily: Brand.script,
                          fontWeight: FontWeight.w700,
                          fontSize: 52,
                          height: 1.05,
                          color: Brand.sunset),
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      layoutBuilder: _leftAligned,
                      child: Text(
                        slide.$3,
                        key: ValueKey('l$_i'),
                        style: const TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 16,
                            height: 1.45),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: List.generate(
                        _slides.length,
                        (k) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.only(right: 6),
                          height: 4,
                          width: k == _i ? 28 : 10,
                          decoration: BoxDecoration(
                            color: k == _i
                                ? Colors.white
                                : const Color(0x66FFFFFF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: Brand.green,
                            foregroundColor: Colors.white),
                        onPressed: () => _open(const SignupScreen()),
                        child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Start exploring'),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_rounded, size: 20),
                            ]),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                              color: Color(0x88FFFFFF), width: 1.4),
                          backgroundColor: const Color(0x1AFFFFFF),
                        ),
                        onPressed: () => _open(const LoginScreen()),
                        child: const Text('I already have an account'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: TextButton(
                        style: TextButton.styleFrom(
                            foregroundColor: const Color(0xD9FFFFFF)),
                        onPressed: () =>
                            context.read<AuthState>().continueAsGuest(),
                        child: const Text('Browse as guest'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({super.key, required this.child, required this.padding});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0x40FFFFFF)),
        ),
        child: child,
      );
}

// ───────────────────────── Boarding-pass frame ─────────────────────────

/// Photo header with the ticket card overlapping it.
class _PassScaffold extends StatelessWidget {
  const _PassScaffold(
      {required this.image, required this.ticket, this.note, this.footer});
  final String image;
  final Widget ticket;
  final String? note;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            SizedBox(
              height: 300 + top,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(image,
                    fit: BoxFit.cover, alignment: const Alignment(0, 0.2)),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x66000000),
                        const Color(0x22000000),
                        Theme.of(context).scaffoldBackgroundColor
                      ],
                      stops: const [0, 0.55, 1],
                    ),
                  ),
                ),
              ]),
            ),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: const Color(0x33FFFFFF),
                      shape: const CircleBorder(
                          side: BorderSide(color: Color(0x40FFFFFF))),
                      child: IconButton(
                        tooltip: 'Back',
                        color: Colors.white,
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
                  SizedBox(height: note != null ? 96 : 130),
                  if (note != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Brand.forest.withAlpha(220),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(children: [
                        const Icon(Icons.lock_outline_rounded,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(note!,
                                style: const TextStyle(color: Colors.white))),
                      ]),
                    ),
                  ticket,
                  if (footer != null) ...[const SizedBox(height: 18), footer!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// FROM → TO strip at the top of a pass.
class _Route extends StatelessWidget {
  const _Route(
      {required this.from,
      required this.to,
      required this.fromLabel,
      required this.toLabel});
  final String from, to, fromLabel, toLabel;

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TicketField(label: fromLabel, value: from),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Row(children: [
              Expanded(child: _dots(green)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Transform.rotate(
                    angle: 1.5708,
                    child: Icon(Icons.flight_rounded, color: green, size: 22)),
              ),
              Expanded(child: _dots(green)),
            ]),
          ),
        ),
        TicketField(label: toLabel, value: to, end: true),
      ],
    );
  }

  Widget _dots(Color c) => LayoutBuilder(
        builder: (_, box) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            (box.maxWidth / 8).floor().clamp(1, 40),
            (_) => Container(
                width: 3,
                height: 3,
                decoration: BoxDecoration(
                    color: c.withAlpha(120), shape: BoxShape.circle)),
          ),
        ),
      );
}

class _Stub extends StatelessWidget {
  const _Stub({required this.route, required this.title, required this.meta});
  final Widget route;
  final String title;
  final List<(String, String)> meta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('SAAFERA PASS',
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary)),
            const Spacer(),
            const Icon(Icons.qr_code_2_rounded, size: 22, color: Brand.muted),
          ]),
          const SizedBox(height: 14),
          route,
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (k, v) in meta)
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(k.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 9.5,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                                color: Brand.muted)),
                        const SizedBox(height: 2),
                        Text(v,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13.5)),
                      ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "+91" phone field with the flag.
class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller, this.enabled = true});
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      inputFormatters: _phoneFormatter,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      style: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 1),
      decoration: InputDecoration(
        hintText: 'Mobile number',
        hintStyle:
            const TextStyle(letterSpacing: 0, fontWeight: FontWeight.w400),
        prefixIcon: Container(
          margin: const EdgeInsets.only(left: 6, right: 10),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
              border: Border(
                  right: BorderSide(color: Theme.of(context).dividerColor))),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Text('🇮🇳', style: TextStyle(fontSize: 18)),
            SizedBox(width: 6),
            Text('+91',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ]),
        ),
      ),
      validator: _validatePhone,
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy();
  @override
  Widget build(BuildContext context) => const SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white));
}

// ───────────────────────────── Log in ─────────────────────────────

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.reason});
  final String? reason;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _otp = false;

  @override
  Widget build(BuildContext context) {
    return _PassScaffold(
      image: 'assets/images/welcome-2.jpg',
      note: widget.reason,
      ticket: Ticket(
        stub: const _Stub(
          route: _Route(
              fromLabel: 'From', from: 'Here', toLabel: 'To', to: 'Anywhere'),
          title: 'Welcome back, traveller',
          meta: [('Gate', 'Log in'), ('Seat', 'Window'), ('Boarding', 'Now')],
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Toggle(
                left: 'Password',
                right: 'SMS code',
                rightSelected: _otp,
                onChanged: (v) => setState(() => _otp = v),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _otp
                    ? const _OtpForm(key: ValueKey('otp'))
                    : const _PasswordForm(key: ValueKey('pw')),
              ),
            ],
          ),
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('New to Saafera?', style: TextStyle(color: Brand.muted)),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const SignupScreen())),
            child: const Text('Get your pass'),
          ),
        ],
      ),
    );
  }
}

/// Two-option pill switch with a sliding thumb.
class _Toggle extends StatelessWidget {
  const _Toggle(
      {required this.left,
      required this.right,
      required this.rightSelected,
      required this.onChanged});
  final String left, right;
  final bool rightSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget label(String text, bool selected, bool value) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(value),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: selected ? Colors.white : Brand.muted,
                ),
                child: Text(text),
              ),
            ),
          ),
        );
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(22),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment:
              rightSelected ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                      color: scheme.primary.withAlpha(80),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ],
              ),
            ),
          ),
        ),
        Row(children: [
          label(left, !rightSelected, false),
          label(right, rightSelected, true)
        ]),
      ]),
    );
  }
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm({super.key});
  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.read<AuthState>().login(_phone.text, _password.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PhoneField(controller: _phone),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.key_rounded),
                suffixIcon: IconButton(
                  tooltip: _hide ? 'Show password' : 'Hide password',
                  icon: Icon(_hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Enter your password' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const _Busy()
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Text('Board now'),
                          SizedBox(width: 8),
                          Icon(Icons.flight_takeoff_rounded, size: 20),
                        ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _OtpForm extends StatefulWidget {
  const _OtpForm({super.key});
  @override
  State<_OtpForm> createState() => _OtpFormState();
}

class _OtpFormState extends State<_OtpForm> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldown = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    final err = _validatePhone(_phone.text);
    if (err != null) return toast(context, err);
    setState(() => _busy = true);
    try {
      await context.read<AuthState>().sendOtp(_phone.text);
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
      toast(context, 'Code sent to +91 ${_phone.text}');
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text)) {
      return toast(context, 'Enter the 6-digit code');
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthState>().verifyOtp(_phone.text, _code.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PhoneField(controller: _phone, enabled: !_sent),
        if (_sent) ...[
          const SizedBox(height: 16),
          Text('Enter the code sent to +91 ${_phone.text}',
              style: const TextStyle(color: Brand.muted)),
          const SizedBox(height: 10),
          _OtpBoxes(controller: _code, onCompleted: _verify),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : (_sent ? _verify : _send),
          child: _busy
              ? const _Busy()
              : Text(_sent ? 'Verify and board' : 'Send code'),
        ),
        if (_sent)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _sent = false;
                  _code.clear();
                }),
                child: const Text('Change number'),
              ),
              TextButton(
                onPressed: _cooldown > 0 || _busy ? null : _send,
                child: Text(
                    _cooldown > 0 ? 'Resend in ${_cooldown}s' : 'Resend code'),
              ),
            ],
          ),
      ],
    );
  }
}

/// Six digit boxes over one hidden text field (keeps paste and SMS autofill working).
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({required this.controller, required this.onCompleted});
  final TextEditingController controller;
  final VoidCallback onCompleted;
  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = Theme.of(context).inputDecorationTheme.fillColor;
    return Stack(
      children: [
        ListenableBuilder(
          listenable: widget.controller,
          builder: (_, __) {
            final text = widget.controller.text;
            return Row(
              children: List.generate(6, (i) {
                final active = _focus.hasFocus &&
                    (i == text.length || (i == 5 && text.length == 6));
                final filled = i < text.length;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 56,
                    margin: EdgeInsets.only(right: i < 5 ? 8 : 0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: filled ? scheme.primary.withAlpha(18) : fill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active
                            ? scheme.primary
                            : Theme.of(context).dividerColor,
                        width: active ? 2 : 1.2,
                      ),
                    ),
                    child: Text(filled ? text[i] : '',
                        style: const TextStyle(
                            fontFamily: Brand.serif,
                            fontSize: 24,
                            fontWeight: FontWeight.w700)),
                  ),
                );
              }),
            );
          },
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6)
              ],
              showCursor: false,
              enableInteractiveSelection: false,
              decoration: const InputDecoration(
                  border: InputBorder.none, filled: false),
              onChanged: (v) {
                if (v.length == 6) widget.onCompleted();
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── Sign up ─────────────────────────────

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _privacy = false;
  bool _terms = false;
  bool _busy = false;
  bool _hide = true;
  final _links = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    // The pass shows the traveller's first name as they type it.
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _password, _confirm]) {
      c.dispose();
    }
    for (final r in _links) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer _link(String url) {
    final r = TapGestureRecognizer()..onTap = () => openUrl(context, url);
    _links.add(r);
    return r;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_privacy || !_terms) {
      return toast(
          context, 'Please accept the Privacy Policy and Terms of Service.');
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthState>().signup(
            name: _name.text.trim(),
            phone: _phone.text,
            password: _password.text,
            confirmPassword: _confirm.text,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _consent(
      bool value, ValueChanged<bool> onChanged, String label, String url) {
    final linkStyle = TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w700);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Checkbox(
            value: value,
            onChanged: (v) => onChanged(v ?? false),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          Expanded(
            child: Text.rich(TextSpan(children: [
              const TextSpan(text: 'I agree to the '),
              TextSpan(text: label, style: linkStyle, recognizer: _link(url)),
            ])),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = _name.text.trim().split(' ').first;
    final passenger = first.isEmpty
        ? 'You'
        : (first.length > 9 ? '${first.substring(0, 9)}…' : first);
    return _PassScaffold(
      image: 'assets/images/welcome-1.jpg',
      ticket: Ticket(
        stub: _Stub(
          route: _Route(
              fromLabel: 'Passenger',
              from: passenger,
              toLabel: 'Class',
              to: 'Explorer'),
          title: 'Get your Saafera pass',
          meta: const [
            ('Fare', 'Free'),
            ('Valid', 'Lifetime'),
            ('Trips', 'Unlimited')
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                        hintText: 'Your name',
                        prefixIcon: Icon(Icons.person_outline_rounded)),
                    validator: (v) =>
                        (v ?? '').trim().length < 2 ? 'Enter your name' : null,
                  ),
                  const SizedBox(height: 12),
                  _PhoneField(controller: _phone),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _hide,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      hintText: 'Password (6+ characters)',
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        tooltip: _hide ? 'Show password' : 'Hide password',
                        icon: Icon(_hide
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                    validator: (v) => (v ?? '').length < 6
                        ? 'Password must be at least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _hide,
                    decoration: const InputDecoration(
                        hintText: 'Confirm password',
                        prefixIcon: Icon(Icons.key_rounded)),
                    validator: (v) =>
                        v != _password.text ? 'Passwords do not match' : null,
                  ),
                  const SizedBox(height: 10),
                  _consent(_privacy, (v) => setState(() => _privacy = v),
                      'Privacy Policy', kPrivacyUrl),
                  _consent(_terms, (v) => setState(() => _terms = v),
                      'Terms of Service', kTermsUrl),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const _Busy()
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                                Text('Issue my pass'),
                                SizedBox(width: 8),
                                Icon(Icons.confirmation_number_outlined,
                                    size: 20),
                              ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Already have a pass?',
              style: TextStyle(color: Brand.muted)),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: const Text('Log in'),
          ),
        ],
      ),
    );
  }
}

/// AnimatedSwitcher layout that fades old and new children from the left edge.
Widget _leftAligned(Widget? current, List<Widget> previous) => Stack(
      alignment: Alignment.centerLeft,
      children: [...previous, if (current != null) current],
    );
