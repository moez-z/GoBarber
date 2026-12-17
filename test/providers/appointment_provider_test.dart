import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/data/repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/barber.dart';
import 'package:gobarber/models/user.dart';
import 'package:gobarber/providers/appointment_provider.dart';

void main() {
  test('customers cannot cancel a checked-in appointment from stale data',
      () async {
    final staleAppointment = _appointment(
      'checked-in',
      'Ari',
      DateTime(2026, 12, 16, 9),
      status: Status.confirmed,
    );
    final latestAppointment = _appointment(
      'checked-in',
      'Ari',
      DateTime(2026, 12, 16, 9),
      status: Status.checkedIn,
    );
    final repository = _AppointmentRepository([latestAppointment]);
    final provider = AppointmentProvider(repository);
    const customer = AppUser(
      id: 'customer',
      name: 'Customer',
      email: 'customer@example.com',
      role: Role.customer,
    );
    await provider.load(customer);

    await expectLater(
      provider.setStatus(staleAppointment, Status.cancelled),
      completes,
    );
    expect(repository.lastStatus, isNull);
    expect(provider.forCustomer(customer.id).single.status, Status.checkedIn);
  });

  test(
      'shop agenda filters by date, groups by barber name, and keeps all statuses',
      () async {
    final provider = AppointmentProvider(_AppointmentRepository([
      _appointment('barber-b', 'Zed', DateTime(2026, 12, 16, 9)),
      _appointment('barber-a-late', 'Ari', DateTime(2026, 12, 16, 11)),
      _appointment('barber-a-early', 'Ari', DateTime(2026, 12, 16, 8)),
      _appointment('other-day', 'Ari', DateTime(2026, 12, 17, 8)),
      _appointment('cancelled', 'Zed', DateTime(2026, 12, 16, 10),
          status: Status.cancelled),
    ]));
    await provider.load(const AppUser(
        id: 'owner',
        name: 'Owner',
        email: 'owner@example.com',
        role: Role.owner));

    expect(
        provider
            .forShopDay(DateTime(2026, 12, 16))
            .map((appointment) => appointment.id),
        ['barber-a-early', 'barber-a-late', 'barber-b', 'cancelled']);
  });
}

Appointment _appointment(String id, String barberName, DateTime start,
        {Status status = Status.confirmed}) =>
    Appointment(
      id: id,
      customerId: 'customer',
      customerName: 'Customer',
      barberId: 'barber-$barberName',
      barberName: barberName,
      serviceId: 'service',
      serviceName: 'Cut',
      start: start,
      minutes: 30,
      priceMillimes: 10000,
      status: status,
      shopId: 'shop',
    );

class _AppointmentRepository implements AppointmentRepository {
  _AppointmentRepository(this.appointments);

  final List<Appointment> appointments;
  Status? lastStatus;

  @override
  Future<List<Appointment>> allFor(AppUser user) async => appointments;

  @override
  Future<Appointment> book(Appointment draft) async => draft;

  @override
  Stream<int> checkedInAhead(Appointment appointment) => Stream.value(0);

  @override
  Future<List<DateTime>> reservedSlotStarts(
          Barber barber, DateTime day) async =>
      [];

  @override
  Future<void> setStatus(String id, Status status) async {
    lastStatus = status;
  }
}
