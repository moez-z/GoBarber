import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/app.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/service.dart';
import 'package:gobarber/models/user.dart';

void main() {
  testWidgets('employee startup skips catalog/customer loading and requests employee data only', (tester) async {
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

    await tester.pumpWidget(GoBarberApp(deps: dependencies, useGoogleFonts: false, demoEnabled: false));
    await tester.pumpAndSettle();

    expect(catalog.barberLoads, 0);
    expect(catalog.serviceLoads, 0);
    expect(appointments.users, [employee]);
    expect(appointments.users.single.role, Role.employee);
  });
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
  Future<Barber> addBarber({required String name, required String email, required String specialty, required String shop, String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> removeBarber(String id, {String? shopId}) => throw UnimplementedError();

  @override
  Future<Service> addService({required String name, required int minutes, required int priceMillimes, String? shopId}) =>
      throw UnimplementedError();

  @override
  Future<void> removeService(String id, {String? shopId}) => throw UnimplementedError();
}

class _CountingAppointmentRepository implements AppointmentRepository {
  final users = <AppUser>[];

  @override
  Future<List<Appointment>> allFor(AppUser user) async {
    users.add(user);
    return const [];
  }

  @override
  Future<Appointment> book(Appointment draft) => throw UnimplementedError();

  @override
  Future<void> setStatus(String id, Status status) async {}
}
