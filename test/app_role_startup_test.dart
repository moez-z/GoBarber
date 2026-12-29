import 'dart:async';

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/appointment_query.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/customer/explore_screen.dart';
import 'package:gobarber/features/customer/appointments_screen.dart';
import 'package:gobarber/l10n/app_localizations.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/shop.dart';
import 'package:gobarber/models/user.dart';

void main() {
  testWidgets(
      'customer startup loads public shops and does not preload every shop catalog',
      (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final base = AppDependencies.memory();
    final catalog = _CountingCatalogRepository();
    final shops = _CountingShopRepository();
    final appointments = _CountingAppointmentRepository();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: catalog,
      appointments: appointments,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: shops,
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(shops.loads, 1);
    expect(catalog.barberLoads, 0);
    expect(catalog.serviceLoads, 0);
    expect(appointments.users, [customer]);
    expect(appointments.filters, [
      {'customerId': customer.id}
    ]);
  });

  testWidgets(
      'appointment permission failure does not block the customer dashboard',
      (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final base = AppDependencies.memory();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: _CountingCatalogRepository(),
      appointments: _CountingAppointmentRepository(fail: true),
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(find.byType(ExploreScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('appointments')));
    await tester.pumpAndSettle();
    expect(find.text('Action non autorisée pour ce compte.'), findsOneWidget);
  });

  testWidgets('customer can filter appointments by status', (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final now = DateTime.now();
    final appointments = _CountingAppointmentRepository(appointments: [
      Appointment(
        id: 'confirmed',
        customerId: customer.id,
        customerName: customer.name,
        barberId: 'barber-1',
        barberName: 'Confirmed Barber',
        serviceId: 'service-1',
        serviceName: 'Cut',
        start: now.add(const Duration(days: 2)),
        minutes: 30,
        priceMillimes: 10000,
        status: Status.confirmed,
      ),
      Appointment(
        id: 'pending',
        customerId: customer.id,
        customerName: customer.name,
        barberId: 'barber-2',
        barberName: 'Pending Barber',
        serviceId: 'service-2',
        serviceName: 'Cut',
        start: now.add(const Duration(days: 3)),
        minutes: 30,
        priceMillimes: 10000,
        status: Status.pending,
      ),
      Appointment(
        id: 'rejected',
        customerId: customer.id,
        customerName: customer.name,
        barberId: 'barber-3',
        barberName: 'Rejected Barber',
        serviceId: 'service-3',
        serviceName: 'Cut',
        start: now.subtract(const Duration(days: 2)),
        minutes: 30,
        priceMillimes: 10000,
        status: Status.rejected,
      ),
    ]);
    final base = AppDependencies.memory();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: _CountingCatalogRepository(),
      appointments: appointments,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('appointments')));
    await tester.pumpAndSettle();
    final l =
        AppLocalizations.of(tester.element(find.byType(AppointmentsScreen)));

    expect(find.text('Confirmed Barber'), findsNWidgets(2));
    expect(find.text('Pending Barber'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey<String>('gb-filter-chip-2')));
    await tester.pumpAndSettle();
    expect(find.text('Pending Barber'), findsNWidgets(2));
    expect(find.text('Confirmed Barber'), findsNothing);

    await tester.tap(find.textContaining(l.tabPast(1)));
    await tester.pumpAndSettle();
    final rejectedFilter =
        find.byKey(const ValueKey<String>('gb-filter-chip-4'));
    await tester.ensureVisible(rejectedFilter);
    await tester.pumpAndSettle();
    await tester.tap(rejectedFilter);
    await tester.pumpAndSettle();
    expect(find.text('Rejected Barber'), findsNWidgets(2));
    expect(find.text('Pending Barber'), findsNothing);
  });

  testWidgets('customer can rate the shop after a completed appointment',
      (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final appointment = Appointment(
      id: 'completed-appointment',
      customerId: customer.id,
      customerName: customer.name,
      barberId: 'barber-1',
      barberName: 'Completed Barber',
      serviceId: 'service-1',
      serviceName: 'Cut',
      start: DateTime.now().subtract(const Duration(days: 2)),
      minutes: 30,
      priceMillimes: 10000,
      status: Status.checkedIn,
      shopId: 'shop-1',
    );
    final previousCompletedAppointment = Appointment(
      id: 'previous-completed-appointment',
      customerId: customer.id,
      customerName: customer.name,
      barberId: 'barber-2',
      barberName: 'Another Barber',
      serviceId: 'service-2',
      serviceName: 'Trim',
      start: DateTime.now().subtract(const Duration(days: 3)),
      minutes: 30,
      priceMillimes: 8000,
      status: Status.completed,
      shopId: 'shop-2',
      shopRating: 5,
    );
    final repository = _CountingAppointmentRepository(
        appointments: [appointment, previousCompletedAppointment],
        liveUpdates: true);
    final base = AppDependencies.memory();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: _CountingCatalogRepository(),
      appointments: repository,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('appointments')));
    await tester.pumpAndSettle();
    final l =
        AppLocalizations.of(tester.element(find.byType(AppointmentsScreen)));
    expect(find.text(l.rateShopPrompt), findsNothing);

    repository.publishStatus(Status.completed);
    await tester.pumpAndSettle();
    expect(find.text(l.rateShopPrompt), findsOneWidget);
    expect(find.text('Completed Barber • Cut'), findsOneWidget);

    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();
    repository.publishStatus(Status.completed);
    await tester.pumpAndSettle();
    expect(find.text(l.rateShopPrompt), findsNothing);

    final rateAction =
        find.byKey(const ValueKey<String>('rate-shop-completed-appointment'));
    await tester.ensureVisible(rateAction);
    await tester.tap(rateAction);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('shop-rating-star-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.submitRating));
    await tester.pumpAndSettle();

    expect(appointment.shopRating, 4);
    expect(find.text(l.shopRatingSaved), findsOneWidget);
    expect(find.text(l.rateShopPrompt), findsNothing);
    await tester.tap(find.text(l.close));
    await tester.pumpAndSettle();
    await repository.close();
  });

  testWidgets('prompts for an unrated completion already present at startup',
      (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final completedAppointment = Appointment(
      id: 'completed-while-away',
      customerId: customer.id,
      customerName: customer.name,
      barberId: 'barber-1',
      barberName: 'Completed Barber',
      serviceId: 'service-1',
      serviceName: 'Cut',
      start: DateTime.now().subtract(const Duration(days: 1)),
      minutes: 30,
      priceMillimes: 10000,
      status: Status.completed,
      shopId: 'shop-1',
    );
    final base = AppDependencies.memory();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: _CountingCatalogRepository(),
      appointments:
          _CountingAppointmentRepository(appointments: [completedAppointment]),
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('appointments')));
    await tester.pumpAndSettle();

    final l =
        AppLocalizations.of(tester.element(find.byType(AppointmentsScreen)));
    expect(find.text(l.rateShopPrompt), findsOneWidget);
  });

  testWidgets(
      'optional shop catalog failure still opens the customer dashboard',
      (tester) async {
    const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    final base = AppDependencies.memory();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(customer),
      catalog: _CountingCatalogRepository(),
      appointments: _CountingAppointmentRepository(),
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(fail: true),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(find.text('Problème de connexion. Vérifiez votre réseau.'),
        findsOneWidget);
  });

  testWidgets(
      'employee startup skips catalog/customer loading and requests employee data only',
      (tester) async {
    const employee = AppUser(
      id: 'employee-1',
      name: 'Employee',
      email: 'employee@example.com',
      role: Role.employee,
      shopId: 'shop-a',
    );
    final base = AppDependencies.memory();
    final catalog = _CountingCatalogRepository();
    final appointments = _CountingAppointmentRepository();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(employee),
      catalog: catalog,
      appointments: appointments,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: base.shops,
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(catalog.barberLoads, 0);
    expect(catalog.serviceLoads, 0);
    expect(appointments.users, [employee]);
    expect(appointments.users.single.role, Role.employee);
    expect(appointments.filters, [
      {'shopId': 'shop-a', 'employeeId': employee.id}
    ]);
  });

  testWidgets('owner startup loads only shop-scoped appointment data',
      (tester) async {
    const owner = AppUser(
      id: 'owner-1',
      name: 'Owner',
      email: 'owner@example.com',
      role: Role.owner,
      shopId: 'shop-a',
    );
    final base = AppDependencies.memory();
    final appointments = _CountingAppointmentRepository();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(owner),
      catalog: _CountingCatalogRepository(),
      appointments: appointments,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(appointments.filters, [
      {'shopId': 'shop-a'}
    ]);
  });

  testWidgets('platform admin startup does not initialize appointment queries',
      (tester) async {
    const admin = AppUser(
      id: 'admin-1',
      name: 'Admin',
      email: 'admin@example.com',
      role: Role.platformAdmin,
    );
    final base = AppDependencies.memory();
    final appointments = _CountingAppointmentRepository();
    final dependencies = AppDependencies(
      auth: _EmployeeAuthRepository(admin),
      catalog: _CountingCatalogRepository(),
      appointments: appointments,
      ownerApplications: base.ownerApplications,
      invitations: base.invitations,
      shops: _CountingShopRepository(),
    );

    await tester.pumpWidget(GoBarberApp(
        deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(appointments.users, isEmpty);
    expect(appointments.filters, isEmpty);
  });
}

class _CountingShopRepository implements ShopRepository {
  _CountingShopRepository({this.fail = false});
  final bool fail;
  int loads = 0;

  @override
  Future<List<Shop>> activeShops() async {
    loads++;
    if (fail) throw const AppException(ErrorCode.network);
    return const [Shop(id: 'active', name: 'Active', city: 'Tunis')];
  }

  @override
  Future<Shop?> activeShop(String shopId) async => null;

  @override
  Future<Shop?> ownerShop(String shopId) async => null;

  @override
  Future<void> updateIdentity({
    required String shopId,
    required String name,
    required String city,
  }) async {}

  @override
  Future<void> updatePhotos({
    required String shopId,
    required List<String> photoUrls,
  }) async {}

  @override
  Future<void> updateLocation({
    required String shopId,
    required String address,
    required double latitude,
    required double longitude,
  }) async {}

  @override
  Future<void> updateSchedule({
    required String shopId,
    required int openMinutes,
    required int closeMinutes,
    required int dayOff,
    required DayOffPolicy dayOffPolicy,
  }) async {}
}

class _EmployeeAuthRepository implements AuthRepository {
  _EmployeeAuthRepository(this.user);
  final AppUser user;

  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingCatalogRepository implements CatalogRepository {
  int barberLoads = 0;
  int serviceLoads = 0;

  @override
  Future<List<Barber>> barbers({String? shopId}) async {
    barberLoads++;
    return const [];
  }

  @override
  Future<List<Service>> services({String? shopId}) async {
    serviceLoads++;
    return const [];
  }

  @override
  Future<Barber> addBarber(
          {required String name,
          required String email,
          required String specialty,
          required String shop,
          String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> removeBarber(String id, {String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> updateBarber({
    required String id,
    required String name,
    required String specialty,
    required String shopId,
  }) async {}

  @override
  Future<void> updateBarberDayOff({
    required String id,
    required int dayOff,
    required String shopId,
  }) async {}

  @override
  Future<Service> addService(
          {required String name,
          required int minutes,
          required int priceMillimes,
          String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> removeService(String id, {String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> updateService({
    required String id,
    required String name,
    required int minutes,
    required int priceMillimes,
    required String shopId,
  }) async {}

  @override
  Future<bool> syncAcceptedBarbers(
          {required String shopId,
          required List<EmployeeInvitation> accepted,
          required String specialty}) async =>
      false;
}

class _CountingAppointmentRepository implements AppointmentRepository {
  _CountingAppointmentRepository(
      {this.fail = false,
      this.appointments = const [],
      bool liveUpdates = false})
      : _updates = liveUpdates
            ? StreamController<List<Appointment>>.broadcast()
            : null;
  final bool fail;
  final List<Appointment> appointments;
  final StreamController<List<Appointment>>? _updates;
  final users = <AppUser>[];
  final filters = <Map<String, Object>>[];

  @override
  Future<List<Appointment>> allFor(AppUser user) async {
    users.add(user);
    filters.add(appointmentQueryFiltersFor(user));
    if (fail) throw const AppException(ErrorCode.permissionDenied);
    return appointments;
  }

  @override
  Stream<List<Appointment>> watchFor(AppUser user) {
    final updates = _updates;
    if (updates == null) return Stream.fromFuture(allFor(user));
    return Stream.multi((output) {
      allFor(user).then(output.add, onError: output.addError);
      final subscription = updates.stream.listen(output.add);
      output.onCancel = subscription.cancel;
    });
  }

  @override
  Future<Appointment> book(Appointment draft) => throw UnimplementedError();

  @override
  Future<List<DateTime>> reservedSlotStarts(
          Barber barber, DateTime day) async =>
      const [];

  @override
  Stream<int> checkedInAhead(Appointment appointment) => Stream.value(0);

  @override
  Future<void> setStatus(String id, Status status) async {}

  @override
  Future<void> rateShop(Appointment appointment, int rating) async {
    final stored =
        appointments.where((item) => item.id == appointment.id).firstOrNull;
    if (stored != null) stored.shopRating = rating;
  }

  void publishStatus(Status status) {
    if (appointments.isNotEmpty) appointments.first.status = status;
    _updates?.add(List.of(appointments));
  }

  Future<void> close() async => _updates?.close();
}
