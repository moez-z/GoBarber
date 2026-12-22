import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/providers/appointment_provider.dart';
import 'package:gobarber/providers/auth_provider.dart';
import 'package:gobarber/providers/catalog_provider.dart';

/// Booking state shared by the barber profile's reservation tab.
class BarberBookingController extends ChangeNotifier {
  BarberBookingController({
    required this.barber,
    required this.catalog,
    required this.appointments,
    required this.auth,
    Service? initial,
  }) {
    final now = DateTime.now();
    firstDay = DateTime(now.year, now.month, now.day);
    day = firstDay;
    if (initial != null) selectedServiceIds.add(initial.id);
  }

  final Barber barber;
  final CatalogProvider catalog;
  final AppointmentProvider appointments;
  final AuthProvider auth;
  final Set<String> selectedServiceIds = {};
  late final DateTime firstDay;
  late DateTime day;
  DateTime? slot;
  List<DateTime> free = const [];
  bool saving = false;
  bool loading = true;
  ErrorCode? error;
  int windowStart = 0;
  bool _disposed = false;

  List<Service> get services => catalog.servicesForShop(barber.shopId);
  List<Service> get selected =>
      services.where((s) => selectedServiceIds.contains(s.id)).toList();
  int get minutes => selected.fold(0, (sum, s) => sum + s.minutes);
  int get price => selected.fold(0, (sum, s) => sum + s.priceMillimes);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool toggleService(Service service) {
    if (!selectedServiceIds.contains(service.id) &&
        (selectedServiceIds.length >= 2 || minutes + service.minutes > 60)) {
      return false;
    }
    if (!selectedServiceIds.remove(service.id)) {
      selectedServiceIds.add(service.id);
    }
    slot = null;
    _notify();
    loadAvailability();
    return true;
  }

  void selectDay(DateTime date) {
    day = date;
    slot = null;
    _notify();
    loadAvailability();
  }

  void selectTime(DateTime time) {
    slot = time;
    _notify();
  }

  void moveWindow(int offset) {
    windowStart += offset;
    _notify();
  }

  Future<void> loadAvailability() async {
    if (_disposed) return;
    final selectedServices = catalog.services
        .where((s) => selectedServiceIds.contains(s.id))
        .toList();
    if (selectedServices.isEmpty) {
      loading = false;
      _notify();
      return;
    }
    final duration = selectedServices.fold<int>(0, (sum, s) => sum + s.minutes);
    loading = true;
    error = null;
    _notify();
    try {
      final times = await appointments.slotsForBooking(barber, day, duration);
      if (!_disposed) free = times;
    } on AppException catch (e) {
      if (!_disposed) error = e.code;
    } catch (_) {
      if (!_disposed) error = ErrorCode.unknown;
    } finally {
      if (!_disposed) {
        loading = false;
        _notify();
      }
    }
  }

  /// Returns the existing error code for display, or null after a successful booking.
  Future<ErrorCode?> confirm() async {
    final at = slot!;
    final customer = auth.user!;
    final selectedServices = catalog.services
        .where((s) => selectedServiceIds.contains(s.id))
        .toList();
    saving = true;
    _notify();
    try {
      await appointments.book(
          customer: customer,
          barber: barber,
          services: selectedServices,
          start: at);
      if (!_disposed) {
        saving = false;
        slot = null;
        _notify();
        unawaited(loadAvailability());
      }
      return null;
    } on AppException catch (e) {
      if (!_disposed) {
        saving = false;
        slot = null;
        _notify();
        unawaited(loadAvailability());
      }
      return e.code;
    } catch (_) {
      if (!_disposed) {
        saving = false;
        _notify();
      }
      return ErrorCode.unknown;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
