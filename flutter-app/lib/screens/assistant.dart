import 'package:flutter/material.dart';

import '../api/api.dart';
import '../location.dart';
import '../theme.dart';
import '../util.dart';

class _Msg {
  _Msg(this.role, this.content);
  final String role; // "user" | "assistant"
  final String content;
}

/// Chat with Pip, the Saafera travel assistant.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _messages = <_Msg>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;
  bool _useLocation = false;
  (double, double)? _here;
  String? _contextPlace;
  List<String> _suggestions = const [
    'Best places to visit in Karnataka this month',
    'Weekend trip under ₹5,000 from Bangalore',
    'Hidden waterfalls near Bangalore',
    'How does the budget planner work?',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggleLocation() async {
    if (_useLocation) return setState(() => _useLocation = false);
    try {
      final p = await currentPosition();
      if (!mounted) return;
      setState(() {
        _here = (p.latitude, p.longitude);
        _useLocation = true;
      });
      toast(context, 'Pip will use your location for "near me" questions.');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty || _sending) return;
    _input.clear();
    setState(() {
      _messages.add(_Msg('user', q));
      _sending = true;
      _suggestions = const [];
    });
    _toBottom();
    try {
      final r = await Api.instance.post('/assistant', {
        'messages': _messages
            .map((m) => {'role': m.role, 'content': m.content})
            .toList(),
        if (_useLocation && _here != null)
          'location': {'lat': _here!.$1, 'lng': _here!.$2},
        if (_contextPlace != null) 'contextPlace': _contextPlace,
      });
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg('assistant',
            (r['reply'] as String?) ?? 'Sorry, I could not answer that.'));
        final place = r['place'];
        _contextPlace = place is String && place.isNotEmpty ? place : null;
        _suggestions = (r['suggestions'] is List)
            ? (r['suggestions'] as List).whereType<String>().toList()
            : const [];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(_Msg('assistant', '$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
      _toBottom();
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Icon(Icons.explore_rounded,
              color: Theme.of(context).colorScheme.primary),
          SizedBox(width: 8),
          Text('Ask Pip'),
        ]),
        actions: [
          IconButton(
            tooltip:
                _useLocation ? 'Stop using my location' : 'Use my location',
            icon: Icon(
                _useLocation
                    ? Icons.my_location_rounded
                    : Icons.location_searching_rounded,
                color: _useLocation ? scheme.primary : null),
            onPressed: _toggleLocation,
          ),
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'New chat',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => setState(() {
                _messages.clear();
                _contextPlace = null;
              }),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 24),
                      Icon(Icons.auto_awesome,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 12),
                      Text('Hi, I\'m Pip',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text(
                        'Ask about places by season, budget or distance, or how anything in Saafera works.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Brand.muted),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    itemCount: _messages.length + (_sending ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length) {
                        return const _Bubble(
                            mine: false, typing: true, text: '');
                      }
                      final m = _messages[i];
                      return _Bubble(mine: m.role == 'user', text: m.content);
                    },
                  ),
          ),
          if (_suggestions.isNotEmpty && !_sending)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                    label: Text(_suggestions[i]),
                    onPressed: () => _send(_suggestions[i])),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                          hintText: 'Ask anything about your trip'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _sending ? null : () => _send(),
                    icon: const Icon(Icons.arrow_upward_rounded),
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.mine, required this.text, this.typing = false});
  final bool mine;
  final String text;
  final bool typing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = mine
        ? scheme.primary
        : Theme.of(context).cardTheme.color ?? scheme.surfaceContainerHighest;
    final fg = mine ? Colors.white : scheme.onSurface;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: bg,
          border: mine ? null : Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: typing
            ? const SizedBox(
                width: 36,
                height: 18,
                child: Center(child: LinearProgressIndicator()))
            : SelectableText(text.replaceAll('**', ''),
                style: TextStyle(color: fg, height: 1.4)),
      ),
    );
  }
}
