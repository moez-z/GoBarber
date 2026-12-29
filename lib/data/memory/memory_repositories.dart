import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/core/domain/availability.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/demo/demo_accounts.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Demo data shared by the in-memory repositories. Not persisted.
class MemoryDb {
  MemoryDb() {
    users.addAll(demoUsers);
    barbers.addAll(const [
      Barber(
          id: 'b1',
          userId: 'u2',
          name: 'Marcus Vance',
          specialty: 'Fade',
          shop: 'Downtown Barber Co.',
          shopId: 'demo-downtown',
          rating: 4.9,
          reviews: 184),
      Barber(
          id: 'b2',
          userId: 'u3',
          name: 'Devon Taylor',
          specialty: 'Barbier maître',
          shop: 'Atelier Blades',
          shopId: 'demo-atelier',
          rating: 5.0,
          reviews: 312),
    ]);
    services.addAll(const [
      Service(
          id: 's1',
          name: 'Coupe & coiffage',
          minutes: 40,
          priceMillimes: 35000,
          desc: 'Consultation incluse',
          shopId: 'demo-downtown'),
      Service(
          id: 's2',
          name: 'Barbe & taille',
          minutes: 25,
          priceMillimes: 20000,
          desc: 'Serviette chaude et finition au rasoir',
          shopId: 'demo-atelier'),
      Service(
          id: 's3',
          name: 'Coupe + barbe',
          minutes: 60,
          priceMillimes: 50000,
          desc: 'Soin signature complet',
          shopId: 'demo-downtown'),
      Service(
          id: 's4',
          name: 'Contours express',
          minutes: 15,
          priceMillimes: 18000,
          desc: 'Contours et nuque',
          shopId: 'demo-atelier'),
    ]);
    final t = DateTime.now(), d = DateTime(t.year, t.month, t.day);
    _seed(
        barbers[0], services[0], d.add(const Duration(hours: 14, minutes: 30)));
    _seed(barbers[0], services[2], d.add(const Duration(hours: 16)));
    _seed(barbers[1], services[1], d.add(const Duration(hours: 11)));
  }

  int _id = 100;
  String nextId() => '${_id++}';
  final users = <AppUser>[];
  final barbers = <Barber>[];
  final services = <Service>[];
  final appointments = <Appointment>[];
  final shopRatings = <String, List<int>>{};
  final shopSettings = <String, Shop>{};

  void _seed(Barber b, Service s, DateTime at) => appointments.add(Appointment(
      id: nextId(),
      customerId: 'u4',
      customerName: 'Alex Wright',
      barberId: b.id,
      barberName: b.name,
      serviceId: s.id,
      serviceName: s.name,
      start: at,
      minutes: s.minutes,
      priceMillimes: s.priceMillimes,
      shopId: b.shopId,
      employeeId: b.userId));
}

class MemoryCatalogRepository implements CatalogRepository {
  MemoryCatalogRepository(this._db);
  final MemoryDb _db;

  @override
  Future<List<Barber>> barbers({String? shopId}) async {
    final shops = {
      for (final shop in await MemoryShopRepository(_db).activeShops())
        shop.id: shop,
    };
    return [
      for (final barber in _db.barbers)
        if (shopId == null || barber.shopId.isEmpty || barber.shopId == shopId)
          _withShopSchedule(barber, shops[barber.shopId]),
    ];
  }

  Barber _withShopSchedule(Barber barber, Shop? shop) => Barber(
        id: barber.id,
        userId: barber.userId,
        name: barber.name,
        specialty: barber.specialty,
        shop: barber.shop,
        shopId: barber.shopId,
        email: barber.email,
        photoUrl: barber.photoUrl,
        active: barber.active,
        rating: barber.rating,
        reviews: barber.reviews,
        shopOpenMinutes: shop?.openMinutes ?? barber.shopOpenMinutes,
        shopCloseMinutes: shop?.closeMinutes ?? barber.shopCloseMinutes,
        dayOff: barber.dayOff,
        shopDayOff: shop?.dayOff ?? 0,
        shopWideDayOff:
            shop == null || shop.dayOffPolicy == DayOffPolicy.shopWide,
      );

  @override
  Future<List<Service>> services({String? shopId}) async => [
        for (final s in _db.services)
          if (shopId == null || s.shopId.isEmpty || s.shopId == shopId) s,
      ];

  @override
  Future<Barber> addBarber({
    required String name,
    required String email,
    required String specialty,
    required String shop,
    String? shopId,
  }) async {
    final e = email.trim().toLowerCase();
    if (name.trim().isEmpty ||
        !_emailRe.hasMatch(e) ||
        _db.users.any((u) => u.email == e)) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final user = AppUser(
        id: _db.nextId(), name: name.trim(), email: e, role: Role.employee);
    _db.users.add(user);
    final b = Barber(
        id: _db.nextId(),
        userId: user.id,
        name: user.name,
        specialty: specialty.trim(),
        shop: shop.trim(),
        shopId: shopId ?? '');
    _db.barbers.add(b);
    return b;
  }

  /// Removing a barber keeps appointment history; upcoming active appointments are cancelled.
  @override
  Future<void> removeBarber(String id, {String? shopId}) async {
    final matches = _db.barbers
        .where((b) =>
            b.id == id &&
            (shopId == null || b.shopId.isEmpty || b.shopId == shopId))
        .toList();
    if (matches.isEmpty) return;
    _db.barbers.remove(matches.first);
    _db.users.removeWhere((u) => u.id == matches.first.userId);
    final now = DateTime.now();
    for (final a in _db.appointments) {
      if (a.barberId == id &&
          a.end.isAfter(now) &&
          (a.status == Status.pending ||
              a.status == Status.confirmed ||
              a.status == Status.checkedIn)) {
        a.status = Status.cancelled;
      }
    }
  }

  @override
  Future<void> updateBarber({
    required String id,
    required String name,
    required String specialty,
    required String shopId,
  }) async {
    if (name.trim().isEmpty ||
        name.trim().length > 80 ||
        specialty.trim().isEmpty ||
        specialty.trim().length > 80) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final index = _db.barbers.indexWhere(
      (b) => b.id == id && (b.shopId.isEmpty || b.shopId == shopId),
    );
    if (index < 0) return;
    final barber = _db.barbers[index];
    _db.barbers[index] = Barber(
      id: barber.id,
      userId: barber.userId,
      name: name.trim(),
      specialty: specialty.trim(),
      shop: barber.shop,
      shopId: barber.shopId,
      email: barber.email,
      photoUrl: barber.photoUrl,
      active: barber.active,
      rating: barber.rating,
      reviews: barber.reviews,
      shopOpenMinutes: barber.shopOpenMinutes,
      shopCloseMinutes: barber.shopCloseMinutes,
      dayOff: barber.dayOff,
    );
  }

  @override
  Future<void> updateBarberDayOff({
    required String id,
    required int dayOff,
    required String shopId,
  }) async {
    if (dayOff < 0 || dayOff > 7) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final shop = await MemoryShopRepository(_db).activeShop(shopId);
    if (shop?.dayOffPolicy != DayOffPolicy.perBarber) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    final index = _db.barbers.indexWhere(
      (b) => b.id == id && (b.shopId.isEmpty || b.shopId == shopId),
    );
    if (index < 0) return;
    final barber = _db.barbers[index];
    _db.barbers[index] = Barber(
      id: barber.id,
      userId: barber.userId,
      name: barber.name,
      specialty: barber.specialty,
      shop: barber.shop,
      shopId: barber.shopId,
      email: barber.email,
      photoUrl: barber.photoUrl,
      active: barber.active,
      rating: barber.rating,
      reviews: barber.reviews,
      shopOpenMinutes: barber.shopOpenMinutes,
      shopCloseMinutes: barber.shopCloseMinutes,
      dayOff: dayOff,
    );
  }

  @override
  Future<Service> addService(
      {required String name,
      required int minutes,
      required int priceMillimes,
      String? shopId}) async {
    if (name.trim().isEmpty ||
        minutes <= 0 ||
        minutes > 60 ||
        priceMillimes < 0) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final s = Service(
        id: _db.nextId(),
        name: name.trim(),
        minutes: minutes,
        priceMillimes: priceMillimes,
        shopId: shopId ?? '');
    _db.services.add(s);
    return s;
  }

  @override
  Future<void> removeService(String id, {String? shopId}) async =>
      _db.services.removeWhere((s) =>
          s.id == id &&
          (shopId == null || s.shopId.isEmpty || s.shopId == shopId));

  @override
  Future<void> updateService({
    required String id,
    required String name,
    required int minutes,
    required int priceMillimes,
    required String shopId,
  }) async {
    if (name.trim().isEmpty ||
        minutes <= 0 ||
        minutes > 60 ||
        priceMillimes < 0) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final index = _db.services.indexWhere(
      (s) => s.id == id && (s.shopId.isEmpty || s.shopId == shopId),
    );
    if (index < 0) return;
    final service = _db.services[index];
    _db.services[index] = Service(
      id: service.id,
      name: name.trim(),
      minutes: minutes,
      priceMillimes: priceMillimes,
      desc: service.desc,
      shopId: service.shopId,
      active: service.active,
    );
  }

  @override
  Future<bool> syncAcceptedBarbers(
          {required String shopId,
          required List<EmployeeInvitation> accepted,
          required String specialty}) async =>
      false;
}

class MemoryShopRepository implements ShopRepository {
  MemoryShopRepository([this._db]);
  final MemoryDb? _db;

  @override
  Future<List<Shop>> activeShops() async => [
        Shop(
            id: 'demo-downtown',
            name: 'Downtown Barber Co.',
            city: 'Tunis',
            // Illustrative city-center pins for the in-memory demo only.
            latitude: 36.8065,
            longitude: 10.1815,
            description: 'Barber shop in the heart of Tunis.'),
        Shop(
            id: 'demo-atelier',
            name: 'Atelier Blades',
            city: 'Sfax',
            latitude: 34.7406,
            longitude: 10.7603,
            description: 'A modern barbershop in Sfax.'),
      ].map(_withRatings).toList(growable: false);

  Shop _withRatings(Shop shop) {
    final settings = _db?.shopSettings[shop.id];
    final ratings = _db?.shopRatings[shop.id] ?? const <int>[];
    return Shop(
      id: shop.id,
      name: shop.name,
      city: shop.city,
      photoUrls: shop.photoUrls,
      description: shop.description,
      address: shop.address,
      latitude: shop.latitude,
      longitude: shop.longitude,
      rating: ratings.isEmpty
          ? shop.rating
          : ratings.reduce((sum, value) => sum + value) / ratings.length,
      reviews: ratings.isEmpty ? shop.reviews : ratings.length,
      openMinutes: settings?.openMinutes ?? shop.openMinutes,
      closeMinutes: settings?.closeMinutes ?? shop.closeMinutes,
      dayOff: settings?.dayOff ?? shop.dayOff,
      dayOffPolicy: settings?.dayOffPolicy ?? shop.dayOffPolicy,
    );
  }

  @override
  Future<Shop?> activeShop(String shopId) async =>
      (await activeShops()).where((shop) => shop.id == shopId).firstOrNull;

  @override
  Future<Shop?> ownerShop(String shopId) => activeShop(shopId);

  @override
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) =>
      Future.error(const AppException(ErrorCode.permissionDenied));

  @override
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) =>
      Future.error(const AppException(ErrorCode.permissionDenied));

  @override
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) =>
      Future.error(const AppException(ErrorCode.permissionDenied));

  @override
  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async {
    if (_db == null) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    if (openMinutes < 0 ||
        openMinutes >= 24 * 60 ||
        closeMinutes <= 0 ||
        closeMinutes > 24 * 60 ||
        openMinutes >= closeMinutes ||
        dayOff < 0 ||
        dayOff > 7 ||
        (dayOffPolicy == DayOffPolicy.perBarber && dayOff != 0)) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final shop = await activeShop(shopId);
    if (shop == null) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    _db!.shopSettings[shopId] = Shop(
      id: shop.id,
      name: shop.name,
      city: shop.city,
      photoUrls: shop.photoUrls,
      description: shop.description,
      address: shop.address,
      latitude: shop.latitude,
      longitude: shop.longitude,
      rating: shop.rating,
      reviews: shop.reviews,
      openMinutes: openMinutes,
      closeMinutes: closeMinutes,
      dayOff: dayOff,
      dayOffPolicy: dayOffPolicy,
    );
  }
}

class MemoryAppointmentRepository implements AppointmentRepository {
  MemoryAppointmentRepository(this._db);
  final MemoryDb _db;

  @override
  Future<List<Appointment>> allFor(AppUser user) async => switch (user.role) {
        Role.customer =>
          _db.appointments.where((a) => a.customerId == user.id).toList(),
        Role.employee =>
          _db.appointments.where((a) => a.employeeId == user.id).toList(),
        Role.owner || Role.platformAdmin => List.of(_db.appointments),
      };

  @override
  Stream<List<Appointment>> watchFor(AppUser user) =>
      Stream.fromFuture(allFor(user));

  @override
  Future<Appointment> book(Appointment draft) async {
    if (!isFree(_db.appointments, draft.barberId, draft.start, draft.minutes)) {
      throw const AppException(ErrorCode.slotTaken);
    }
    final barber = (await MemoryCatalogRepository(_db).barbers())
        .where((candidate) => candidate.id == draft.barberId)
        .firstOrNull;
    if (barber != null &&
        !freeSlots(
          barber: barber,
          day: draft.start,
          minutes: draft.minutes,
          existing: const [],
          now: draft.start.subtract(const Duration(minutes: 1)),
        ).contains(draft.start)) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    final a = draft.copyWithId(_db.nextId());
    _db.appointments.add(a);
    return a;
  }

  @override
  Future<List<DateTime>> reservedSlotStarts(Barber barber, DateTime day) async {
    final startOfDay = DateTime(day.year, day.month, day.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final starts = <DateTime>[];
    for (final appointment in _db.appointments) {
      if (appointment.barberId != barber.id ||
          appointment.status.releasesSlot ||
          appointment.start.isBefore(startOfDay) ||
          !appointment.start.isBefore(endOfDay)) {
        continue;
      }
      starts.add(appointment.start);
      for (var offset = 30; offset < appointment.minutes; offset += 30) {
        starts.add(appointment.start.add(Duration(minutes: offset)));
      }
    }
    return starts;
  }

  @override
  Stream<int> checkedInAhead(Appointment appointment) => Stream.value(
        _db.appointments
            .where((candidate) =>
                candidate.barberId == appointment.barberId &&
                candidate.status == Status.checkedIn &&
                candidate.start.year == appointment.start.year &&
                candidate.start.month == appointment.start.month &&
                candidate.start.day == appointment.start.day &&
                candidate.start.isBefore(appointment.start))
            .length,
      );

  @override
  Future<void> setStatus(String id, Status status) async {
    for (final a in _db.appointments) {
      if (a.id == id) a.status = status;
    }
  }

  @override
  Future<void> rateShop(Appointment appointment, int rating) async {
    final current =
        _db.appointments.where((a) => a.id == appointment.id).firstOrNull;
    if (rating < 1 ||
        rating > 5 ||
        appointment.shopId.isEmpty ||
        current == null ||
        current.customerId != appointment.customerId ||
        current.shopId != appointment.shopId ||
        current.status != Status.completed ||
        current.shopRating != null) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    current.shopRating = rating;
    _db.shopRatings.putIfAbsent(current.shopId, () => []).add(rating);
  }
}
