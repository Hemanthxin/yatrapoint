import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api.dart';
import '../theme.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/pip.dart';

class _Msg {
  _Msg(this.role, this.content, {this.suggestions = const []});
  final String role; // "user" | "assistant"
  final String content;
  final List<String> suggestions;
}

const _starters = [
  'Best places to visit this month',
  'What’s near me?',
  'My trip plans',
  'Plan a 2 day trip to Coorg'
];

const _tiles = <(String q, String emoji, String hint)>[
  ('Best places to visit this month', '🏞️', 'Fresh ideas for now'),
  ('What’s near me?', '📍', 'Spots around you'),
  ('My trip plans', '🗺️', 'Your saved plans'),
  ('Plan a 2 day trip to Coorg', '🧭', 'A ready day-by-day plan'),
];

const _thinking = [
  'Pip is flipping through the map…',
  'Hoo — checking the trail…',
  'Counting the coins…',
  'Sniffing out hidden gems…',
];

const _greeting =
    'Hoo! I’m Pip, your Saafera guide. Ask me about a place, your trips, or how the app works — or pick one of these to start:';

/// Chat with Pip, the Saafera assistant (the website's floating assistant panel).
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.firstQuestion});

  /// Sent as soon as the chat opens (used by shortcuts into the assistant).
  final String? firstQuestion;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _messages = <_Msg>[
    _Msg('assistant', _greeting, suggestions: _starters)
  ];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;
  String? _contextPlace;
  int _think = 0;
  Timer? _thinkTimer;
  // The newest reply is revealed word by word, as if Pip were speaking.
  int? _typingIndex;
  int _shownWords = 0;
  Timer? _typeTimer;

  @override
  void initState() {
    super.initState();
    if (widget.firstQuestion != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _send(widget.firstQuestion));
    }
  }

  @override
  void dispose() {
    _thinkTimer?.cancel();
    _typeTimer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _fresh => _messages.length == 1;

  void _reset() {
    _typeTimer?.cancel();
    setState(() {
      _messages
        ..clear()
        ..add(_Msg('assistant', _greeting, suggestions: _starters));
      _contextPlace = null;
      _typingIndex = null;
    });
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty || _sending) return;
    _input.clear();
    setState(() {
      _messages.add(_Msg('user', q));
      _sending = true;
      _think = 0;
    });
    _thinkTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (mounted) setState(() => _think = (_think + 1) % _thinking.length);
    });
    _toBottom();
    try {
      // Questions about "near me" need to know where the traveller is.
      Map<String, double>? location;
      if (RegExp(r'near|around|close|nearby', caseSensitive: false)
          .hasMatch(q)) {
        final loc = await HomeLocation.get();
        if (loc.real) location = {'lat': loc.lat, 'lng': loc.lng};
      }
      final r = await Api.instance.post('/assistant', {
        // The greeting is Pip's own words, not part of the conversation.
        'messages': _messages
            .skip(1)
            .map((m) => {'role': m.role, 'content': m.content})
            .toList(),
        if (location != null) 'location': location,
        if (_contextPlace != null) 'contextPlace': _contextPlace,
      });
      if (!mounted) return;
      final reply =
          ((r['reply'] as String?) ?? 'Sorry, I could not answer that.')
              .replaceAll('**', '');
      final place = r['place'];
      setState(() {
        _messages.add(_Msg('assistant', reply,
            suggestions: r['suggestions'] is List
                ? (r['suggestions'] as List).whereType<String>().toList()
                : const []));
        _contextPlace = place is String && place.isNotEmpty ? place : null;
      });
      _typeOut(_messages.length - 1);
    } catch (e) {
      if (mounted) setState(() => _messages.add(_Msg('assistant', '$e')));
    } finally {
      _thinkTimer?.cancel();
      if (mounted) setState(() => _sending = false);
      _toBottom();
    }
  }

  void _typeOut(int index) {
    _typeTimer?.cancel();
    final words = _messages[index].content.split(RegExp(r'\s+')).length;
    setState(() {
      _typingIndex = index;
      _shownWords = 0;
    });
    _typeTimer = Timer.periodic(const Duration(milliseconds: 28), (t) {
      if (!mounted) return t.cancel();
      if (_shownWords >= words) {
        t.cancel();
        setState(() => _typingIndex = null);
        _toBottom();
        return;
      }
      setState(() => _shownWords += 2);
      _toBottom();
    });
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut);
        }
      });

  String _visible(int i, String text) {
    if (_typingIndex != i) return text;
    final words = text.split(RegExp(r'\s+'));
    return words.take(_shownWords.clamp(0, words.length)).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final lastAssistant =
        _messages.lastIndexWhere((m) => m.role == 'assistant');
    return Scaffold(
      backgroundColor: c.bg,
      body: Column(children: [
        _Header(
          busy: _sending,
          contextPlace: _contextPlace,
          canReset: !_sending && !_fresh,
          onReset: _reset,
          onClose: () => Navigator.of(context).maybePop(),
        ),
        if (_contextPlace != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: c.sand,
            child: Row(children: [
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: '📍 Talking about '),
                    TextSpan(
                        text: _contextPlace,
                        style: const TextStyle(fontWeight: FontWeight.w800))
                  ]),
                  style: TextStyle(fontSize: 12.5, color: c.ink),
                ),
              ),
              TextButton(
                  onPressed: () => setState(() => _contextPlace = null),
                  child: const Text('Change topic')),
            ]),
          ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            children: [
              if (_fresh)
                const Padding(
                  padding: EdgeInsets.only(top: 6, bottom: 14),
                  child: Center(
                      child: SizedBox(
                          width: 150,
                          height: 130,
                          child:
                              PipSparkles(child: PipOwl(size: 96, bob: true)))),
                ),
              for (var i = 0; i < _messages.length; i++) ...[
                _Bubble(
                    msg: _messages[i], text: _visible(i, _messages[i].content)),
                if (i == lastAssistant &&
                    !_sending &&
                    _typingIndex == null &&
                    _messages[i].suggestions.isNotEmpty &&
                    !_fresh)
                  _Chips(items: _messages[i].suggestions, onTap: _send),
              ],
              if (_fresh) _TileGrid(onTap: _send),
              if (_sending) _Thinking(text: _thinking[_think]),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
                color: c.paper, border: Border(top: BorderSide(color: c.line))),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                      hintText: 'Ask Pip about a place, trip or the app'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                  tooltip: 'Send',
                  onPressed: _sending ? null : () => _send(),
                  icon: const Icon(Icons.arrow_upward_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(
      {required this.busy,
      required this.contextPlace,
      required this.canReset,
      required this.onReset,
      required this.onClose});
  final bool busy, canReset;
  final String? contextPlace;
  final VoidCallback onReset, onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 10, 8, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: c.isDark
              ? const [Color(0xFF1A1208), Color(0xFF000000)]
              : const [Color(0xFFE8DCF7), Color(0xFFFFE6CC)],
        ),
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(children: [
        PipBadge(size: 48, busy: busy),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Saafera Assistant',
                style: TextStyle(
                    fontFamily: Brand.serif,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.ink)),
            const SizedBox(height: 2),
            Row(children: [
              Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Color(0xFF22C55E))),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    contextPlace != null
                        ? 'Talking about $contextPlace'
                        : 'Pip · online — trips, places & app help',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: c.soft)),
              ),
            ]),
          ]),
        ),
        IconButton(
            tooltip: 'Start a fresh chat',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: canReset ? onReset : null),
        IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: onClose),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.msg, required this.text});
  final _Msg msg;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final scheme = Theme.of(context).colorScheme;
    final mine = msg.role == 'user';
    final bg = mine
        ? scheme.primary
        : (c.isDark ? const Color(0xFF111111) : Colors.white);
    final fg = mine ? scheme.onPrimary : c.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[const PipBadge(size: 30), const SizedBox(width: 8)],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.78),
              decoration: BoxDecoration(
                color: bg,
                border: mine ? null : Border.all(color: c.line),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(mine ? 18 : 4),
                  bottomRight: Radius.circular(mine ? 4 : 18),
                ),
              ),
              child: SelectableText(text,
                  style: TextStyle(color: fg, height: 1.42)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const PipBadge(size: 30, busy: true),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.isDark ? const Color(0xFF111111) : Colors.white,
            border: Border.all(color: c.line),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(text,
                    key: ValueKey(text),
                    style: TextStyle(fontSize: 13, color: c.soft))),
            const SizedBox(width: 8),
            SizedBox(
                width: 14,
                height: 14,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: c.muted)),
          ]),
        ),
      ]),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.items, required this.onTap});
  final List<String> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(38, 4, 0, 6),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in items)
            ActionChip(label: Text(s), onPressed: () => onTap(s))
        ]),
      );
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.onTap});
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (q, emoji, hint) in _tiles)
            SizedBox(
              width: w,
              child: Material(
                color: c.paper,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: c.line)),
                child: InkWell(
                  customBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  onTap: () => onTap(q),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(emoji, style: const TextStyle(fontSize: 24)),
                          const SizedBox(height: 6),
                          Text(q,
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                  height: 1.25)),
                          const SizedBox(height: 2),
                          Text(hint,
                              style: TextStyle(fontSize: 11.5, color: c.muted)),
                        ]),
                  ),
                ),
              ),
            ),
        ]);
      }),
    );
  }
}

/// Opens the assistant over everything, like the website's docked panel.
Future<void> openAssistant(BuildContext context, {String? question}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => AssistantScreen(firstQuestion: question),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic))
            .animate(anim),
        child: FadeTransition(opacity: anim, child: child),
      ),
    ),
  );
}
