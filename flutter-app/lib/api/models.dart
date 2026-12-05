// Plain data classes for what /api/mobile returns.

String _s(Object? v) => v is String ? v : '';
String? _sn(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
int? _i(Object? v) => v is num ? v.toInt() : null;
double? _d(Object? v) => v is num ? v.toDouble() : null;
bool _b(Object? v) => v == true;
List<String> _strings(Object? v) =>
    v is List ? v.whereType<String>().toList() : const [];
List<Map<String, dynamic>> _maps(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

class AppUser {
  AppUser({required this.id, this.name, this.phone, this.email, this.image});
  final String id;
  final String? name;
  final String? phone;
  final String? email;
  final String? image;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: _s(j['id']),
        name: _sn(j['name']),
        phone: _sn(j['phone']),
        email: _sn(j['email']),
        image: _sn(j['image']),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'phone': phone, 'email': email, 'image': image};

  String get displayName => name ?? phone ?? email ?? 'Traveller';
}

class Category {
  Category(this.slug, this.label, this.emoji);
  final String slug;
  final String label;
  final String emoji;
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(_s(j['slug']), _s(j['label']), _s(j['emoji']));
}

class Destination {
  Destination.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        slug = _s(j['slug']),
        name = _s(j['name']),
        state = _s(j['state']),
        district = _sn(j['district']),
        category = _s(j['category']),
        shortDescription = _s(j['shortDescription']),
        imageUrl = _sn(j['imageUrl']),
        budgetPerDay = _i(j['budgetPerDay']) ?? 0,
        recommendedDays = _i(j['recommendedDays']) ?? 1,
        isHidden = _b(j['isHidden']),
        rating = _d(j['rating']),
        ratingCount = _i(j['ratingCount']),
        lat = _d(j['lat']),
        lng = _d(j['lng']),
        description = _sn(j['description']),
        placeType = _sn(j['placeType']),
        openingTimings = _sn(j['openingTimings']),
        entryFees = _i(j['entryFees']),
        entryFeesForeigner = _i(j['entryFeesForeigner']),
        entryFeesChild = _i(j['entryFeesChild']),
        ticketOptions = _maps(j['ticketOptions'])
            .map((m) => TicketOption(_s(m['label']), _i(m['price']) ?? 0))
            .toList(),
        bookingUrl = _sn(j['bookingUrl']),
        visitorGuidelines = _sn(j['visitorGuidelines']),
        bestMonths = _sn(j['bestMonths']);

  final String id, slug, name, state, category, shortDescription;
  final String? district, imageUrl;
  final int budgetPerDay, recommendedDays;
  final bool isHidden;
  final double? rating, lat, lng;
  final int? ratingCount;
  // Detail-only fields (null on list cards).
  final String? description,
      placeType,
      openingTimings,
      bookingUrl,
      visitorGuidelines,
      bestMonths;
  final int? entryFees, entryFeesForeigner, entryFeesChild;
  final List<TicketOption> ticketOptions;

  String get location => [district, state]
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .join(', ');
}

class TicketOption {
  TicketOption(this.label, this.price);
  final String label;
  final int price;
}

class DayTrip {
  DayTrip.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        slug = _s(j['slug']),
        name = _s(j['name']),
        baseCity = _s(j['baseCity']),
        category = _s(j['category']),
        shortDescription = _s(j['shortDescription']),
        description = _s(j['description']),
        imageUrl = _sn(j['imageUrl']),
        distanceKm = _i(j['distanceKm']) ?? 0,
        drivingMinutes = _i(j['drivingMinutes']) ?? 0,
        entryFeePerPerson = _i(j['entryFeePerPerson']) ?? 0,
        idealHoursAtPlace = _i(j['idealHoursAtPlace']) ?? 0,
        bestStartTime = _sn(j['bestStartTime']),
        highlights = _strings(j['highlights']),
        bookingUrl = _sn(j['bookingUrl']),
        rating = _d(j['rating']),
        ratingCount = _i(j['ratingCount']),
        lat = _d(j['lat']),
        lng = _d(j['lng']);

  final String id,
      slug,
      name,
      baseCity,
      category,
      shortDescription,
      description;
  final String? imageUrl, bestStartTime, bookingUrl;
  final int distanceKm, drivingMinutes, entryFeePerPerson, idealHoursAtPlace;
  final List<String> highlights;
  final double? rating, lat, lng;
  final int? ratingCount;
}

class CityPlace {
  CityPlace.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        slug = _s(j['slug']),
        name = _s(j['name']),
        city = _s(j['city']),
        kind = _s(j['kind']),
        category = _s(j['category']),
        area = _sn(j['area']),
        shortDescription = _s(j['shortDescription']),
        description = _s(j['description']),
        imageUrl = _sn(j['imageUrl']),
        entryFeePerPerson = _i(j['entryFeePerPerson']) ?? 0,
        avgCostForTwo = _i(j['avgCostForTwo']),
        idealMinutesAtPlace = _i(j['idealMinutesAtPlace']) ?? 60,
        openTime = _sn(j['openTime']),
        closeTime = _sn(j['closeTime']),
        openDays = _sn(j['openDays']),
        tags = _strings(j['tags']),
        bookingUrl = _sn(j['bookingUrl']),
        rating = _d(j['rating']),
        ratingCount = _i(j['ratingCount']),
        lat = _d(j['lat']),
        lng = _d(j['lng']);

  final String id,
      slug,
      name,
      city,
      kind,
      category,
      shortDescription,
      description;
  final String? area, imageUrl, openTime, closeTime, openDays, bookingUrl;
  final int entryFeePerPerson, idealMinutesAtPlace;
  final int? avgCostForTwo, ratingCount;
  final List<String> tags;
  final double? rating, lat, lng;

  String? get hours =>
      openTime != null && closeTime != null ? '$openTime – $closeTime' : null;
}

class LongTrip {
  LongTrip.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        slug = _s(j['slug']),
        title = _s(j['title']),
        baseCity = _s(j['baseCity']),
        state = _s(j['state']),
        days = _i(j['days']) ?? 1,
        distanceKm = _i(j['distanceKm']),
        summary = _s(j['summary']),
        saved = _b(j['saved']),
        itinerary = _maps(j['itinerary'])
            .map((m) => DayPlan(_i(m['day']) ?? 0, _strings(m['items'])))
            .toList();

  final String id, slug, title, baseCity, state, summary;
  final int days;
  final int? distanceKm;
  final bool saved;
  final List<DayPlan> itinerary;
}

class DayPlan {
  DayPlan(this.day, this.items);
  final int day;
  final List<String> items;
}

class Hotel {
  Hotel.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        name = _s(j['name']),
        city = _sn(j['city']),
        area = _sn(j['area']),
        state = _sn(j['state']),
        pricePerNight = _i(j['pricePerNight']),
        taxPerNight = _i(j['taxPerNight']),
        rating = _d(j['rating']),
        starRating = _i(j['starRating']),
        reviews = _i(j['reviews']),
        propertyType = _sn(j['propertyType']),
        roomType = _sn(j['roomType']),
        nearestLandmark = _sn(j['nearestLandmark']),
        lat = _d(j['lat']),
        lng = _d(j['lng']);

  final String id, name;
  final String? city, area, state, propertyType, roomType, nearestLandmark;
  final int? pricePerNight, taxPerNight, starRating, reviews;
  final double? rating, lat, lng;

  String get location =>
      [area, city].whereType<String>().where((s) => s.isNotEmpty).join(', ');
}

class Festival {
  Festival.fromJson(Map<String, dynamic> j)
      : name = _s(j['name']),
        hub = _sn(j['hub']),
        emoji = _sn(j['emoji']) ?? '🎉',
        significance = _sn(j['significance']),
        dateLabel = _s(j['dateLabel']),
        date = _sn(j['date']) == null ? null : DateTime.tryParse(_s(j['date'])),
        daysUntil = _i(j['daysUntil']);

  final String name, emoji, dateLabel;
  final String? hub, significance;
  final DateTime? date;
  final int? daysUntil;
}

class GalleryImage {
  GalleryImage(this.url, this.caption);
  final String url;
  final String? caption;
  static List<GalleryImage> listFrom(Object? v) => _maps(v)
      .where((m) => _sn(m['url']) != null)
      .map((m) => GalleryImage(_s(m['url']), _sn(m['caption'])))
      .toList();
}

class Review {
  Review.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        authorName = _sn(j['authorName']) ?? 'Traveller',
        authorImage = _sn(j['authorImage']),
        rating = _i(j['rating']) ?? 0,
        body = _s(j['body']),
        images = _strings(j['images']),
        mine = _b(j['mine']),
        createdAt = DateTime.tryParse(_s(j['createdAt']));

  final bool mine;
  final String id, authorName, body;
  final String? authorImage;
  final int rating;
  final List<String> images;
  final DateTime? createdAt;
}

List<T> listOf<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    _maps(v).map(f).toList();
List<String> stringsOf(Object? v) => _strings(v);
