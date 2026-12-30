import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gobarber/core/domain/availability.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/user.dart';

class AppointmentProvider extends ChangeNotifier {
  AppointmentProvider(this._repo);
  final AppointmentRepository _repo;

  List<Appointment> _items = const [];
  bool _loaded = false;
  ErrorCode? _error;
  AppUser? _user;
  int _generation = 0;
  StreamSubscription<List<Appointment>>? _subscription;

  List<Appointment> get all => _items;
  bool get loaded => _loaded;
  ErrorCode? get error => _error;

  Future<void> load(AppUser user) async {
    final generation = ++_generation;
    await _subscription?.cancel();
    if (generation != _generation) return;
    _user = user;
    _loaded = false;
    _error = null;
    _items = const [];
    final firstEvent = Completer<void>();
    _subscription = _repo.watchFor(user).listen(
      (items) {
        if (generation != _generation) return;
        _items = items;
        _error = null;
        _loaded = true;
        notifyListeners();
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
      onError: (Object error) {
        if (generation == _generation) {
          _error = error is AppException ? error.code : ErrorCode.unknown;
          notifyListeners();
        }
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
      onDone: () {
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
    );
    await firstEvent.future;
  }

  void clear() {
    _generation++;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _user = null;
    _items = const [];
    _error = null;
    _loaded = true;
    notifyListeners();
  }

  List<Appointment> forCustomer(String customerId) =>
      _items.where((a) => a.customerId == customerId).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  List<Appointment> forBarberDay(String barberId, DateTime d) => _items
      .where((a) =>
          a.barberId == barberId &&
          !a.status.releasesSlot &&
          a.start.year == d.year &&
          a.start.month == d.month &&
          a.start.day == d.day)
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  List<Appointment> forEmployeeDay(String employeeId, DateTime d) => _items
      .where((a) =>
          a.employeeId == employeeId &&
          !a.status.releasesSlot &&
          a.start.year == d.year &&
          a.start.month == d.month &&
          a.start.day == d.day)
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  List<Appointment> forShopDay(DateTime d) => _items
      .where((a) =>
          a.start.year == d.year &&
          a.start.month == d.month &&
          a.start.day == d.day)
      .toList()
    ..sort((a, b) {
      final byBarber =
          a.barberName.toLowerCase().compareTo(b.barberName.toLowerCase());
      return byBarber != 0 ? byBarber : a.start.compareTo(b.start);
    });

  List<DateTime> slots(Barber b, DateTime day, int minutes) => freeSlots(
      barber: b,
      day: day,
      minutes: minutes,
      existing: _items,
      now: DateTime.now());

  Future<List<DateTime>> slotsForBooking(
      Barber barber, DateTime day, int minutes) async {
    final occupied = await _repo.reservedSlotStarts(barber, day);
    final slotHolds = [
      for (var i = 0; i < occupied.length; i++)
        Appointment(
          id: 'hold-$i',
          customerId: '',
          customerName: '',
          barberId: barber.id,
          barberName: barber.name,
          serviceId: '',
          serviceName: '',
          start: occupied[i],
          minutes: 30,
          priceMillimes: 0,
        ),
    ];
    final customerBusy = _items.where((appointment) =>
        appointment.customerId == _user?.id &&
        (appointment.status == Status.confirmed ||
            appointment.status == Status.checkedIn));
    return freeSlots(
            barber: barber,
            day: day,
            minutes: minutes,
            existing: [..._items, ...slotHolds],
            now: DateTime.now())
        .where((slot) => !customerBusy.any((appointment) => overlaps(
            slot,
            slot.add(Duration(minutes: minutes)),
            appointment.start,
            appointment.end)))
        .toList(growable: false);
  }

  DateTime? nextSlot(Barber b, int minutes) => nextFreeSlot(
      barber: b, minutes: minutes, existing: _items, now: DateTime.now());

  Stream<int> checkedInAhead(Appointment appointment) =>
      _repo.checkedInAhead(appointment);

  /// Throws AppException(slotTaken) if the slot was taken meanwhile.
  Future<void> book({
    required AppUser customer,
    required Barber barber,
    required List<Service> services,
    required DateTime start,
  }) async {
    if (services.isEmpty) {
      throw const AppException(ErrorCode.invalidInput);
    }
    final minutes =
        services.fold<int>(0, (total, service) => total + service.minutes);
    final price = services.fold<int>(
        0, (total, service) => total + service.priceMillimes);
    final latestAppointments = await _repo.allFor(customer);
    if (latestAppointments.any((appointment) =>
        appointment.customerId == customer.id &&
        (appointment.status == Status.confirmed ||
            appointment.status == Status.checkedIn) &&
        overlaps(start, start.add(Duration(minutes: minutes)),
            appointment.start, appointment.end))) {
      throw const AppException(ErrorCode.slotTaken);
    }
    await _repo.book(Appointment(
        id: '',
        customerId: customer.id,
        customerName: customer.name,
        barberId: barber.id,
        barberName: barber.name,
        serviceId: services.first.id,
        serviceName: services.first.name,
        start: start,
        minutes: minutes,
        priceMillimes: price,
        status: Status.pending,
        shopId: barber.shopId,
        employeeId: barber.userId,
        serviceIds: services.map((service) => service.id).toList(),
        serviceNames: services.map((service) => service.name).toList()));
    await load(customer);
  }

  Future<void> setStatus(Appointment a, Status s) async {
    final user = _user;
    if (user?.role == Role.customer && s == Status.cancelled) {
      final generation = _generation;
      final latestItems = await _repo.allFor(user!);
      if (generation != _generation) return;
      _items = latestItems;
      _loaded = true;
      _error = null;
      notifyListeners();
      final latestAppointment =
          latestItems.where((item) => item.id == a.id).firstOrNull;
      if (latestAppointment == null ||
          !latestAppointment.status.customerCanCancel) {
        return;
      }
    }
    await _repo.setStatus(a.id, s);
    if (user != null) await load(user);
  }

  Future<void> rateShop(Appointment appointment, int rating) async {
    final user = _user;
    if (user == null ||
        rating < 1 ||
        rating > 5 ||
        user.role != Role.customer ||
        user.id != appointment.customerId ||
        appointment.status != Status.completed ||
        appointment.shopId.isEmpty ||
        appointment.shopRating != null) {
      throw const AppException(ErrorCode.permissionDenied);
    }
    await _repo.rateShop(appointment, rating);
    for (final item in _items) {
      if (item.id == appointment.id) item.shopRating = rating;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
