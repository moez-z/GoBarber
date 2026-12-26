import 'dart:async';

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/models/employee_invitation.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/appointment_query.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/features/customer/explore_screen.dart';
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
  Future<bool> syncAcceptedBarbers(
          {required String shopId,
          required List<EmployeeInvitation> accepted,
          required String specialty}) async =>
      false;
}

class _CountingAppointmentRepository implements AppointmentRepository {
  _CountingAppointmentRepository({this.fail = false});
  final bool fail;
  final users = <AppUser>[];
  final filters = <Map<String, Object>>[];

  @override
  Future<List<Appointment>> allFor(AppUser user) async {
    users.add(user);
    filters.add(appointmentQueryFiltersFor(user));
    if (fail) throw const AppException(ErrorCode.permissionDenied);
    return const [];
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
}
