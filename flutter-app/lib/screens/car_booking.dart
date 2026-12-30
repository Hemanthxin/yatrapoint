import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/api.dart';
import '../location.dart';
import '../state/auth.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/common.dart';
import 'login.dart';

// Car booking with Saafera's travel partner. Prices are worked out by the
// server from the partner's rate card; the app only shows totals.

Map<String, dynamic> _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(Object? v) => v is List ? v.whereType<Map>().map(Map<String, dynamic>.from).toList() : [];
int _int(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;

/// Photo, filter group, luggage and highlights per car type (same as the website's
/// car-meta.ts). Photos are Saafera's own studio shots on white.
class _CarMeta {
  const _CarMeta(this.photo, this.group, this.bags, this.ac, this.features, {this.tag});
  final String photo, group, ac;
  final String? tag;
  final int bags;
  final List<String> features;
}

const _carGroups = ['Hatchback', 'Sedan', 'SUV', 'Luxury'];

const _carMeta = <String, _CarMeta>{
  'hatchback': _CarMeta('assets/cars/hatchback.jpg', 'Hatchback', 2, 'AC', ['Trusted driver', 'Free cancellation', 'Pay after trip']),
  'sedan': _CarMeta('assets/cars/sedan.jpg', 'Sedan', 3, 'AC', ['Bigger boot', 'Smooth highway ride', 'Free cancellation']),
  'ertiga': _CarMeta('assets/cars/ertiga.jpg', 'SUV', 3, 'Rear AC vents', ['Ideal for families', 'Comfortable third row'], tag: 'Compact SUV'),
  'innova': _CarMeta('assets/cars/innova.jpg', 'SUV', 4, 'Rear AC', ['Most popular for groups', 'Roomy for long drives']),
  'crysta': _CarMeta('assets/cars/crysta.jpg', 'Luxury', 4, 'Rear AC', ['Premium comfort', 'Best for long trips', 'Top choice'], tag: 'Premium SUV'),
};

Widget _carPhoto(String? carType, double w, double h) {
  final m = _carMeta[carType];
  if (m == null) return SizedBox(width: w, height: h);
  return ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Container(
      width: w,
      height: h,
      color: Colors.white,
      padding: const EdgeInsets.all(3),
      child: Image.asset(m.photo, fit: BoxFit.contain, cacheWidth: (w * 3).round()),
    ),
  );
}

/// What a booking is for. [ref] identifies a stored trip; the planner sends its own figures.
class CarSource {
  const CarSource({required this.kind, this.ref, this.title, this.summary, this.km, this.days, this.hours});
  final String kind; // planner | group | long-trip | one-day
  final String? ref;
  final String? title;
  final String? summary;
  final num? km;
  final int? days;
  final num? hours;

  Map<String, dynamic> toJson() => {
        'kind': kind,
        if (ref != null) 'ref': ref,
        if (title != null) 'title': title,
        if (summary != null) 'summary': summary,
        if (km != null) 'km': km,
        if (days != null) 'days': days,
        if (hours != null) 'hours': hours,
      };
}

/// Opens the booking sheet. Asks the traveller to sign in first.
Future<void> openCarBooking(BuildContext context, CarSource source,
    {int passengers = 2, String? startDate, String? car, String? fuel}) async {
  if (!await requireSignIn(context, reason: 'Sign in to book a car.')) return;
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _BookCarSheet(source: source, passengers: passengers, startDate: startDate, initialCar: car, initialFuel: fuel),
  );
}

/// A full-width "Book a car for this trip" button.
class BookCarButton extends StatelessWidget {
  const BookCarButton({super.key, required this.source, this.passengers = 2, this.startDate, this.label = 'Book a car for this trip'});
  final CarSource source;
  final int passengers;
  final String? startDate;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: context.c.terra,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: () => openCarBooking(context, source, passengers: passengers, startDate: startDate),
          icon: const Icon(Icons.directions_car_rounded),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      );
}

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _hm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
String niceDate(String ymd) {
  final d = DateTime.tryParse(ymd);
  if (d == null) return ymd;
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${w[d.weekday - 1]}, ${d.day} ${m[d.month - 1]}';
}

String niceTime(String hm) {
  final p = hm.split(':');
  if (p.length != 2) return hm;
  final h = int.tryParse(p[0]) ?? 0;
  return '${((h + 11) % 12) + 1}:${p[1]} ${h < 12 ? 'AM' : 'PM'}';
}

class _BookCarSheet extends StatefulWidget {
  const _BookCarSheet({required this.source, required this.passengers, this.startDate, this.initialCar, this.initialFuel});
  final CarSource source;
  final int passengers;
  final String? startDate;
  final String? initialCar;
  final String? initialFuel;
  @override
  State<_BookCarSheet> createState() => _BookCarSheetState();
}

class _BookCarSheetState extends State<_BookCarSheet> {
  Map<String, dynamic>? _quote;
  String? _error;
  late int _pax = widget.passengers.clamp(1, 7);
  late String? _car = widget.initialCar;

  /// Fuel picked per car; a car with no entry uses its default.
  late final Map<String, String> _fuels = {
    if (widget.initialCar != null && widget.initialFuel != null) widget.initialCar!: widget.initialFuel!,
  };
  DateTime? _date;
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);
  /// Drop date the traveller picked; null follows the length of the trip.
  DateTime? _end;
  final _address = TextEditingController();
  final _drop = TextEditingController();
  bool _sameDrop = true;
  bool _locating = false;
  String? _locNote;
  bool _locFailed = false;

  /// True while the prices on screen don't match the form yet.
  bool _stale = true;
  late final _phone = TextEditingController(text: context.read<AuthState>().user?.phone ?? '');
  final _note = TextEditingController();
  bool _busy = false;
  int _quoteSeq = 0;

  static const _maxDays = 30;
  int get _planDays => math.max(1, _int(_map(_quote?['trip'])['days']));
  DateTime? get _dropDate => _end ?? (_date == null || _quote == null ? null : _addDays(_date!, _planDays - 1));
  int get _days => _date == null || _dropDate == null ? _planDays : _dayDiff(_date!, _dropDate!) + 1;

  // Calendar days, so a clock change can't shift them.
  static DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
  static int _dayDiff(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  @override
  void initState() {
    super.initState();
    final d = widget.startDate == null ? null : DateTime.tryParse(widget.startDate!);
    final today = DateUtils.dateOnly(DateTime.now());
    if (d != null && !d.isBefore(today)) _date = d;
    _load();
  }

  @override
  void dispose() {
    _address.dispose();
    _drop.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final seq = ++_quoteSeq;
    setState(() {
      _error = null;
      _stale = true;
    });
    try {
      final q = await Api.instance.post('/api/car-booking/quote', {
        'source': widget.source.toJson(),
        'passengers': _pax,
        'pickupTime': _hm(_time),
        if (_end != null) 'days': _days,
      });
      if (!mounted || seq != _quoteSeq) return;
      final cars = _maps(q['cars']);
      final pickup = _map(q['trip'])['pickup'];
      if (_address.text.isEmpty && pickup is String) _address.text = pickup;
      setState(() {
        _quote = q;
        _stale = false;
        final current = cars.where((c) => c['carType'] == _car && c['fits'] == true);
        if (current.isEmpty) _car = cars.where((c) => c['fits'] == true).map((c) => c['carType'] as String).firstOrNull;
      });
    } catch (e) {
      if (mounted && seq == _quoteSeq) setState(() => _error = '$e');
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateUtils.dateOnly(now),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _date ?? DateUtils.dateOnly(now).add(const Duration(days: 1)),
    );
    if (d == null) return;
    // A drop date picked by hand moves along, so the car is kept for as many days.
    final days = _days;
    setState(() {
      if (_end != null) _end = _addDays(d, days - 1);
      _date = d;
    });
  }

  Future<void> _pickDropDate() async {
    if (_date == null || _quote == null) return toast(context, 'Choose the pickup date first.');
    final d = await showDatePicker(
      context: context,
      firstDate: _addDays(_date!, _planDays - 1),
      lastDate: _addDays(_date!, math.max(_maxDays, _planDays) - 1),
      initialDate: _dropDate,
      helpText: _planDays > 1 ? 'Drop date (this trip takes $_planDays days)' : 'Drop date',
    );
    if (d == null || !mounted) return;
    setState(() => _end = d);
    _load();
  }

  Future<void> _useCurrentLocation() async {
    final before = _address.text;
    setState(() {
      _locating = true;
      _locNote = null;
    });
    try {
      final consent = _map(await Api.instance.rpc('consent.getMyConsentStatus'));
      if (consent['locationAllowed'] == false) throw 'Location is turned off in Saafera settings. Turn it on there, or type the pickup address.';
      final p = await currentPosition();
      Object? found;
      try {
        found = await Api.instance.rpc('geo.reverseGeocodeAddress', [p.latitude, p.longitude]);
      } catch (_) {
        // The coordinates still tell the driver where to come.
      }
      // Typed something meanwhile: that wins.
      if (!mounted || _address.text != before) return;
      _address.text = found is String && found.isNotEmpty
          ? found
          : 'Map location ${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';
      setState(() {
        _locFailed = false;
        _locNote = p.accuracy > 1000
            ? 'This is only your approximate area. Please correct the address.'
            : 'Check the address and add your house or flat number.';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _locFailed = true;
          _locNote = e is TimeoutException ? 'Couldn’t find your location. Type the pickup address instead.' : '$e';
        });
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time, helpText: 'Pickup between 6 AM and 10 PM');
    if (t == null) return;
    final mins = t.hour * 60 + t.minute;
    if (mins < 6 * 60 || mins > 22 * 60) {
      if (mounted) toast(context, 'Pickup is between 6 AM and 10 PM.');
      return;
    }
    setState(() => _time = t);
    _load();
  }

  Future<void> _book() async {
    if (_car == null) return setState(() => _error = 'Choose a car.');
    if (_date == null) return setState(() => _error = 'Choose the pickup date.');
    if (_address.text.trim().length < 5) return setState(() => _error = 'Enter the pickup location.');
    if (!_sameDrop && _drop.text.trim().length < 5) return setState(() => _error = 'Enter the drop location.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Api.instance.post('/api/car-booking/book', {
        'source': widget.source.toJson(),
        'carType': _car,
        'fuel': _maps(_quote?['cars']).where((x) => x['carType'] == _car).map((x) => _withFuel(x, _fuels[_car])['fuel']).firstOrNull,
        'passengers': _pax,
        'startDate': _ymd(_date!),
        'pickupTime': _hm(_time),
        'pickupAddress': _address.text.trim(),
        'endDate': _ymd(_dropDate!),
        'dropAddress': (_sameDrop ? _address : _drop).text.trim(),
        'phone': _phone.text.trim(),
        'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
      });
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop();
      await showCarBookedCelebration(nav.context, _map(r['booking']), r['saved'] is num ? (r['saved'] as num).round() : null);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _quote;
    final trip = _map(q?['trip']);
    final cars = [for (final x in _maps(q?['cars'])) _withFuel(x, _fuels[x['carType']])];
    final chosen = cars.where((x) => x['carType'] == _car).firstOrNull;
    final terms = (q?['terms'] as List?)?.map((e) => '$e').toList() ?? const <String>[];

    Widget label(String t, IconData i) => Padding(
          padding: const EdgeInsets.only(bottom: 6, top: 14),
          child: Row(children: [
            Icon(i, size: 15, color: c.muted),
            const SizedBox(width: 6),
            Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.muted)),
          ]),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 0, 18, 12), children: [
            Text('Book a car', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: .4)),
            Text('${trip['title'] ?? widget.source.title ?? 'Your trip'}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.ink)),
            if (trip['summary'] != null) ...[
              const SizedBox(height: 4),
              Text('${trip['summary']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
            ],
            label('Choose your car', Icons.directions_car_outlined),
            if (q == null && _error == null)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else
              for (final car in cars)
                _CarTile(
                  car: car,
                  selected: car['carType'] == _car,
                  pax: _pax,
                  onTap: () => setState(() => _car = car['carType'] as String),
                  onFuel: (f) => setState(() {
                    _car = car['carType'] as String;
                    _fuels[_car!] = f;
                  }),
                ),
            if (chosen != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Text('${chosen['label']}: ${'${chosen['covers']}'.toLowerCase()}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.muted)),
              ),
              PriceBreakdown(lines: _maps(chosen['breakdown']), total: _int(chosen['total']), saved: _savedOf(chosen)),
            ],
            label('Passengers', Icons.people_outline_rounded),
            Row(children: [
              IconButton.outlined(onPressed: _pax > 1 ? () { setState(() => _pax--); _load(); } : null, icon: const Icon(Icons.remove_rounded)),
              SizedBox(width: 48, child: Text('$_pax', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.ink))),
              IconButton.outlined(onPressed: _pax < 7 ? () { setState(() => _pax++); _load(); } : null, icon: const Icon(Icons.add_rounded)),
            ]),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  label('Pickup date', Icons.calendar_today_outlined),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), alignment: Alignment.centerLeft),
                    onPressed: _pickDate,
                    child: Text(_date == null ? 'Choose date' : niceDate(_ymd(_date!))),
                  ),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  label('Pickup time', Icons.schedule_rounded),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), alignment: Alignment.centerLeft),
                    onPressed: _pickTime,
                    child: Text(niceTime(_hm(_time))),
                  ),
                ]),
              ),
            ]),
            label('Pickup location', Icons.place_outlined),
            TextField(controller: _address, minLines: 1, maxLines: 4, textCapitalization: TextCapitalization.sentences,
                inputFormatters: [LengthLimitingTextInputFormatter(300)],
                decoration: const InputDecoration(hintText: 'House / building, area, landmark')),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: c.terra, minimumSize: const Size(0, 44)),
                onPressed: _locating ? null : _useCurrentLocation,
                icon: _locating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location_rounded, size: 18),
                label: Text(_locating ? 'Finding you…' : 'Use current location', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            if (_locNote != null)
              Text(_locNote!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _locFailed ? Theme.of(context).colorScheme.error : c.muted)),
            label('Drop location', Icons.flag_outlined),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: c.terra,
              value: _sameDrop,
              onChanged: (v) => setState(() => _sameDrop = v ?? true),
              title: Text('Same as pickup', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink)),
            ),
            if (!_sameDrop) ...[
              TextField(controller: _drop, minLines: 1, maxLines: 4, textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [LengthLimitingTextInputFormatter(300)],
                  decoration: const InputDecoration(hintText: 'Where should the driver drop you?')),
              const SizedBox(height: 6),
              Text('A different drop place can change the distance. The final amount is settled on the actual km.',
                  style: TextStyle(fontSize: 12, color: c.muted)),
            ],
            label('Drop date', Icons.event_available_outlined),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), alignment: Alignment.centerLeft),
              onPressed: _pickDropDate,
              child: Text(_dropDate == null ? 'Choose the pickup date first' : '${niceDate(_ymd(_dropDate!))} · $_days ${_days == 1 ? 'day' : 'days'}'),
            ),
            if (_days > _planDays)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${_days - _planDays} ${_days - _planDays == 1 ? 'day' : 'days'} more than the trip needs. The price includes this.', style: TextStyle(fontSize: 12, color: c.muted)),
              ),
            label('Mobile number (for WhatsApp updates)', Icons.phone_outlined),
            TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: '10-digit mobile number')),
            label('Anything the driver should know? (optional)', Icons.notes_rounded),
            TextField(controller: _note, decoration: const InputDecoration(hintText: 'Luggage, child seat, landmark…')),
            if (terms.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.cream, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final t in terms)
                    Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('•  $t', style: TextStyle(fontSize: 12, color: c.soft))),
                ]),
              ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
              ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.terra,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _stale ? (_error == null ? null : _load) : (_busy || chosen == null ? null : _book),
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : Text(_stale ? (_error == null ? 'Updating price…' : 'Try again') : chosen == null ? 'Choose a car' : 'Book ${chosen['label']} · ${rupees(_int(chosen['total']))}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            const SizedBox(height: 6),
            Text('Pay the driver after the trip. No payment now.', style: TextStyle(fontSize: 11.5, color: c.muted)),
          ]),
        ),
      ]),
    );
  }
}

class _CarTile extends StatelessWidget {
  const _CarTile({required this.car, required this.selected, required this.pax, required this.onTap, required this.onFuel});
  final Map<String, dynamic> car;
  final bool selected;
  final int pax;
  final VoidCallback onTap;
  final ValueChanged<String> onFuel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fits = car['fits'] == true;
    final saved = car['saved'] is num ? (car['saved'] as num).round() : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: fits ? 1 : .45,
        child: Material(
          color: selected ? c.terra.withAlpha(18) : c.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: selected ? c.terra : c.line, width: selected ? 2 : 1),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onTap: fits ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Row(children: [
                Stack(clipBehavior: Clip.none, children: [
                  _carMeta[car['carType']] != null
                      ? _carPhoto(car['carType'] as String?, 72, 48)
                      : Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: c.terra.withAlpha(26), borderRadius: BorderRadius.circular(12)),
                          child: Icon(Icons.directions_car_rounded, color: c.terra),
                        ),
                  if (selected)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(color: c.terra, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                      ),
                    ),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${car['label']}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c.ink)),
                    Text('${car['models']} · ${car['seats']} seats${fits ? '' : ' · too small for $pax'}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rupees(_int(car['total'])), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: c.ink)),
                  if (saved != null && saved > 0)
                    Text('Save ${rupees(saved)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF059669))),
                ]),
                ]),
                _FuelSelect(car: car, onChanged: fits ? onFuel : null),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// How a car total is made up. Lines carry amounts only, never a per-km rate.
class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({super.key, required this.lines, required this.total, this.saved});
  final List<Map<String, dynamic>> lines;
  final int total;
  final int? saved;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget row(String k, String v, {bool bold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(k, style: TextStyle(fontSize: 13, color: color ?? (bold ? c.ink : c.soft), fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            const SizedBox(width: 10),
            Text(v, style: TextStyle(fontSize: 13, color: color ?? c.ink, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.cream, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
      child: Column(children: [
        for (final l in lines) row('${l['label']}', rupees(_int(l['amount']))),
        row('Toll, permit & parking', 'at actuals', color: c.muted),
        Divider(height: 12, color: c.line),
        row('Total', rupees(total), bold: true),
        if (saved != null && saved! > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: Text('You save ${rupees(saved)} compared with usual cab prices',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF059669))),
          ),
      ]),
    );
  }
}

/// The car priced for the chosen fuel; unchanged for cars with no choice.
Map<String, dynamic> _withFuel(Map<String, dynamic> car, String? fuel) {
  final fuels = _maps(car['fuels']);
  if (fuels.isEmpty) return car;
  final f = fuels.firstWhere((x) => x['fuel'] == fuel, orElse: () => fuels.first);
  return {...car, 'fuel': f['fuel'], 'total': f['total'], 'saved': f['saved'], 'breakdown': f['breakdown']};
}

/// Fuel dropdown, shown only for cars that come in more than one.
class _FuelSelect extends StatelessWidget {
  const _FuelSelect({required this.car, required this.onChanged});
  final Map<String, dynamic> car;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fuels = _maps(car['fuels']);
    if (fuels.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(children: [
        Icon(Icons.local_gas_station_outlined, size: 15, color: c.muted),
        const SizedBox(width: 6),
        Text('Fuel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.muted)),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: car['fuel'] as String?,
                isExpanded: true,
                dropdownColor: c.paper,
                style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: c.ink),
                items: [for (final f in fuels) DropdownMenuItem(value: f['fuel'] as String, child: Text('${f['label']}'))],
                onChanged: onChanged == null ? null : (v) => v == null ? null : onChanged!(v),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

int? _savedOf(Map<String, dynamic> m) => m['saved'] is num ? (m['saved'] as num).round() : null;

// ───────────────────────────── Celebration ─────────────────────────────

Future<void> showCarBookedCelebration(BuildContext context, Map<String, dynamic> b, int? saved) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, __, ___) => _Celebration(booking: b, saved: saved),
    transitionBuilder: (_, a, __, child) => ScaleTransition(
      scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: a, child: child),
    ),
  );
}

class _Celebration extends StatelessWidget {
  const _Celebration({required this.booking, required this.saved});
  final Map<String, dynamic> booking;
  final int? saved;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Text(k, style: TextStyle(color: c.muted)),
            const Spacer(),
            Flexible(child: Text(v, textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w800, color: c.ink))),
          ]),
        );
    return Stack(children: [
      Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Material(
            color: c.bg,
            borderRadius: BorderRadius.circular(28),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFEA580C)]),
                  ),
                  child: const Center(child: Text('🎉', style: TextStyle(fontSize: 38))),
                ),
                const SizedBox(height: 16),
                Text('Congratulations!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: c.ink)),
                const SizedBox(height: 4),
                Text('Your car is booked for ${booking['tripTitle'] ?? 'your trip'}.',
                    textAlign: TextAlign.center, style: TextStyle(color: c.soft, fontSize: 14.5)),
                if (saved != null && saved! > 0) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0x1A10B981),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0x8010B981), width: 1.5),
                    ),
                    child: Column(children: [
                      const Text('YOU SAVED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1, color: Color(0xFF047857))),
                      Text(rupees(saved), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Color(0xFF059669))),
                      const Text('compared with usual cab prices', style: TextStyle(fontSize: 11.5, color: Color(0xFF047857))),
                    ]),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.line)),
                  child: Column(children: [
                    row('Booking ID', '${booking['ref'] ?? ''}'),
                    row('Car', '${booking['carLabel'] ?? ''}'),
                    row('Pickup', '${niceDate('${booking['startDate']}')}, ${niceTime('${booking['pickupTime']}')}'),
                    if (booking['dropDate'] is String) row('Drop', niceDate('${booking['dropDate']}')),
                    row('Estimated fare', rupees(_int(booking['fareEstimate']))),
                  ]),
                ),
                const SizedBox(height: 12),
                Text('We’ve sent the details to your WhatsApp. Driver name and car number follow once it’s confirmed.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: c.muted)),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: c.terra, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    CarBookingsTab.refresh.value++;
                  },
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        ),
      ),
      const Positioned.fill(child: IgnorePointer(child: ConfettiBurst())),
    ]);
  }
}

/// A party-popper burst from both bottom corners. Skipped when the system asks for less motion.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});
  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _Bit {
  _Bit(this.x0, this.vx, this.vy, this.spin, this.color, this.size, this.round);
  final double x0, vx, vy, spin, size;
  final Color color;
  final bool round;
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  final _bits = <_Bit>[];

  static const _colors = [Color(0xFFD4612A), Color(0xFFE9B44C), Color(0xFFF08A4B), Color(0xFF1F6B45), Color(0xFF3B82F6), Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFFFACC15)];

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    for (var i = 0; i < 180; i++) {
      final left = i.isEven;
      final angle = (left ? -60.0 : -120.0) + (rnd.nextDouble() - .5) * 50;
      final speed = 900 + rnd.nextDouble() * 900;
      final a = angle * math.pi / 180;
      _bits.add(_Bit(left ? 0 : 1, math.cos(a) * speed, math.sin(a) * speed, (rnd.nextDouble() - .5) * 18,
          _colors[rnd.nextInt(_colors.length)], 6 + rnd.nextDouble() * 7, rnd.nextDouble() < .3));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_bits, _c.value * 3.6), size: Size.infinite),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<_Bit> bits;
  final double t; // seconds

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 3.6) return;
    final fade = (3.6 - t).clamp(0.0, 0.8) / 0.8;
    final paint = Paint();
    const g = 1400.0;
    // Air drag: velocity decays, so position follows (1 - e^-kt)/k.
    const k = 1.6;
    final drag = (1 - math.exp(-k * t)) / k;
    for (final b in bits) {
      final x = b.x0 * size.width + b.vx * drag;
      final y = size.height * .95 + b.vy * drag + .5 * g * t * t * .55;
      if (y > size.height + 20) continue;
      paint.color = b.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * t);
      if (b.round) {
        canvas.drawCircle(Offset.zero, b.size / 2, paint);
      } else {
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * (.4 + .9 * math.cos(b.spin * t).abs())), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ───────────────────────────── Packages (ready-made trips) ─────────────────────────────

/// "Car packages" for a ready-made road trip or one-day trip: one total per car.
class CarPackagesCard extends StatefulWidget {
  const CarPackagesCard({super.key, required this.source});
  final CarSource source;
  @override
  State<CarPackagesCard> createState() => _CarPackagesCardState();
}

class _CarPackagesCardState extends State<CarPackagesCard> {
  Map<String, dynamic>? _q;
  String? _open;
  String _group = 'All';
  final Map<String, String> _fuels = {};

  @override
  void initState() {
    super.initState();
    if (context.read<AuthState>().signedIn) {
      Api.instance
          .post('/api/car-booking/quote', {'source': widget.source.toJson(), 'passengers': 1, 'pickupTime': '07:00'})
          .then((q) => mounted ? setState(() => _q = q) : null)
          .catchError((_) => null);
    }
  }

  Widget _ticks(BuildContext context, _CarMeta m) {
    final c = context.c;
    return Wrap(spacing: 10, runSpacing: 2, children: [
      for (final f in m.features)
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_rounded, size: 13, color: Color(0xFF059669)),
          const SizedBox(width: 3),
          Text(f, style: TextStyle(fontSize: 11, color: c.muted)),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final cars = _maps(_q?['cars']);
    final trip = _map(_q?['trip']);
    final route = _map(trip['route']);
    final days = _int(trip['days']);
    final length = days <= 1 ? 'Day trip' : '$days Days';
    final heading = _q == null
        ? 'Car packages'
        : route['from'] != null
            ? '${route['from']} → ${route['to']} ($length, Round Trip)'
            : '${trip['title'] ?? 'Your trip'} ($length, Round Trip)';
    final groups = _carGroups.where((g) => cars.any((x) => _carMeta[x['carType']]?.group == g)).toList();
    final shown = _group == 'All' ? cars : cars.where((x) => _carMeta[x['carType']]?.group == _group).toList();

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.cream, borderRadius: BorderRadius.circular(22), border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: c.terra, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.directions_car_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(heading, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink, height: 1.25)),
              const SizedBox(height: 2),
              Text('With trusted driver · Pay after trip · Driver allowance included', style: TextStyle(fontSize: 11.5, color: c.soft)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        if (_q == null)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: c.terra, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48)),
              onPressed: () => openCarBooking(context, widget.source),
              icon: const Icon(Icons.directions_car_rounded),
              label: const Text('See car prices & book'),
            ),
          )
        else ...[
          if (groups.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final g in ['All', ...groups])
                  ChoiceChip(
                    label: Text(g),
                    selected: _group == g,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _group = g),
                    selectedColor: c.terra,
                    backgroundColor: c.paper,
                    side: BorderSide(color: _group == g ? c.terra : c.line),
                    labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _group == g ? Colors.white : c.ink),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                  ),
              ]),
            ),
          for (final car in shown) _packageRow(context, _withFuel(car, _fuels[car['carType']])),
        ],
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: c.gold.withAlpha(30), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.gold.withAlpha(90))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 14, color: c.soft),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                  'Driver allowance included. Tolls, state permit and parking are paid at actuals. Driving after 10 PM adds a night allowance. No hidden charges. Tap a car to see how its price is made up.',
                  style: TextStyle(fontSize: 11, color: c.soft)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Representative photos; the car you get may differ.', style: TextStyle(fontSize: 10, color: c.muted)),
        ),
      ]),
    );
  }

  Widget _packageRow(BuildContext context, Map<String, dynamic> car) {
    final c = context.c;
    final type = car['carType'] as String?;
    final m = _carMeta[type];
    final open = _open == type;
    final saved = _savedOf(car) ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _open = open ? null : type),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 6),
            child: Row(children: [
              _carPhoto(type, 88, 60),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${car['label']}'),
                      if (m?.tag != null) TextSpan(text: ' (${m!.tag})', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: c.ink),
                  ),
                  const SizedBox(height: 1),
                  Text('${car['models']} · ${car['seats']} seats${m != null ? ' · ${m.ac} · ${m.bags} bags' : ''}',
                      style: TextStyle(fontSize: 11.5, color: c.muted)),
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(rupees(_int(car['total'])), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: c.ink)),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (saved > 0)
                    Text('Save ${rupees(saved)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF059669)))
                  else
                    Text('Price details', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.muted)),
                  Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 16, color: c.muted),
                ]),
              ]),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m != null) _ticks(context, m),
            _FuelSelect(car: car, onChanged: (f) => setState(() => _fuels[type!] = f)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: c.terra, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => openCarBooking(context, widget.source, car: type, fuel: car['fuel'] as String?, passengers: math.min(2, _int(car['seats']))),
                icon: const Icon(Icons.directions_car_rounded, size: 18),
                label: const Text('Book Now', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            if (open) ...[
              const SizedBox(height: 8),
              Text('${car['covers']}', style: TextStyle(fontSize: 12, color: c.muted)),
              const SizedBox(height: 6),
              PriceBreakdown(lines: _maps(car['breakdown']), total: _int(car['total'])),
            ],
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────────── Cars tab ─────────────────────────────

/// The "Cars" tab: every car booking with its status and driver.
class CarBookingsTab extends StatefulWidget {
  const CarBookingsTab({super.key});

  /// Bumped after a booking so the tab reloads.
  static final refresh = ValueNotifier<int>(0);

  @override
  State<CarBookingsTab> createState() => _CarBookingsTabState();
}

class _CarBookingsTabState extends State<CarBookingsTab> {
  Key _key = UniqueKey();

  @override
  void initState() {
    super.initState();
    CarBookingsTab.refresh.addListener(_reload);
  }

  @override
  void dispose() {
    CarBookingsTab.refresh.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (mounted) setState(() => _key = UniqueKey());
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthState>().signedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('My car bookings')),
      body: !signedIn
          ? EmptyView(
              icon: Icons.directions_car_rounded,
              title: 'Your car bookings live here',
              message: 'Sign in, open a road trip or group trip, then tap “Book a car”.',
              action: FilledButton(
                onPressed: () => requireSignIn(context, reason: 'Sign in to see your car bookings.'),
                child: const Text('Sign in'),
              ),
            )
          : AsyncView<List<Map<String, dynamic>>>(
              key: _key,
              load: () async => _maps((await Api.instance.get('/api/car-booking/bookings'))['bookings']),
              builder: (context, list, reload) => RefreshIndicator(
                onRefresh: reload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                  children: [
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: EmptyView(
                          icon: Icons.directions_car_rounded,
                          title: 'No car bookings yet',
                          message: 'Open a road trip package or finalise a group trip, then tap “Book a car”.',
                        ),
                      )
                    else
                      for (final b in list) _BookingCard(b: b, onChanged: reload),
                  ],
                ),
              ),
            ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.b, required this.onChanged});
  final Map<String, dynamic> b;
  final Future<void> Function() onChanged;

  static const _status = <String, (String, Color)>{
    'requested': ('Waiting for confirmation', Color(0xFFD97706)),
    'confirmed': ('Confirmed', Color(0xFF0284C7)),
    'completed': ('Completed', Color(0xFF059669)),
    'cancelled': ('Cancelled', Color(0xFF6B7280)),
  };

  Future<void> _cancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Cancel this booking?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Cancel booking')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await Api.instance.post('/api/car-booking/bookings/${b['id']}', {'action': 'cancel'});
      await onChanged();
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final status = '${b['status']}';
    final (label, tone) = _status[status] ?? (status, c.muted);
    final saved = b['saved'] is num ? (b['saved'] as num).round() : null;
    final fare = b['finalFare'] is num ? _int(b['finalFare']) : _int(b['fareEstimate']);
    final days = _int(b['days']);
    Widget line(IconData i, String t) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 16, color: c.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: TextStyle(fontSize: 13.5, color: c.soft))),
          ]),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(22), border: Border.all(color: c.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${b['ref']}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6, color: c.muted)),
              Text('${b['tripTitle']}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.ink)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: tone.withAlpha(30), borderRadius: BorderRadius.circular(99)),
            child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: tone)),
          ),
        ]),
        line(Icons.calendar_today_outlined, '${niceDate('${b['startDate']}')}, ${niceTime('${b['pickupTime']}')} · $days ${days == 1 ? 'day' : 'days'}'),
        line(Icons.directions_car_outlined, '${b['carLabel']} · ${b['passengers']} passengers'),
        line(Icons.place_outlined, 'Pickup: ${b['pickupAddress']}'),
        if (b['dropDate'] != null || b['dropAddress'] != null)
          line(Icons.flag_outlined,
              'Drop: ${b['dropDate'] == null ? '' : '${niceDate('${b['dropDate']}')} · '}${b['dropAddress'] == null || b['dropAddress'] == b['pickupAddress'] ? 'same as pickup' : b['dropAddress']}'),
        if (status == 'confirmed' && b['driverName'] != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0x1A0284C7), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.person_rounded, color: Color(0xFF0284C7)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${b['driverName']}', style: TextStyle(fontWeight: FontWeight.w800, color: c.ink)),
                  Text('${b['vehicleNo'] ?? ''}', style: TextStyle(fontSize: 12.5, color: c.soft)),
                ]),
              ),
              if (b['driverPhone'] != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                  onPressed: () => openUrl(context, 'tel:${b['driverPhone']}'),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: const Text('Call'),
                ),
            ]),
          ),
        if (_maps(b['breakdown']).isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              title: Text('Price details', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.terra)),
              children: [PriceBreakdown(lines: _maps(b['breakdown']), total: _int(b['fareEstimate']))],
            ),
          ),
        Divider(height: 26, color: c.line),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b['finalFare'] is num ? 'Final amount' : 'Estimated fare', style: TextStyle(fontSize: 11.5, color: c.muted)),
              Text(rupees(fare), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.ink)),
              if (saved != null && saved > 0 && status != 'cancelled')
                Text('You saved ${rupees(saved)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF059669))),
            ]),
          ),
          if (status == 'requested' || status == 'confirmed')
            OutlinedButton(onPressed: () => _cancel(context), child: const Text('Cancel')),
        ]),
      ]),
    );
  }
}
