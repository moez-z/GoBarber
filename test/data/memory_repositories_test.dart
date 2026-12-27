import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/errors/app_exception.dart';
import 'package:gobarber/data/memory/memory_repositories.dart';
import 'package:gobarber/models/appointment.dart';
import 'package:gobarber/models/user.dart';

void main() {
  late MemoryDb db;
  late MemoryCatalogRepository catalog;
  late MemoryAppointmentRepository appts;

  setUp(() {
    db = MemoryDb();
    catalog = MemoryCatalogRepository(db);
    appts = MemoryAppointmentRepository(db);
  });

  Future<void> expectCode(Future<void> Function() f, ErrorCode code) async {
    try {
      await f();
      fail('expected AppException($code)');
    } on AppException catch (e) {
      expect(e.code, code);
    }
  }

  final owner = const AppUser(
    id: 'owner',
    name: 'Owner',
    email: 'owner@example.com',
    role: Role.owner,
    shopId: 'shop',
  );

  Appointment draft(DateTime start, {String barberId = 'b1'}) => Appointment(
      id: '',
      customerId: 'u4',
      customerName: 'Alex',
      barberId: barberId,
      barberName: 'B',
      serviceId: 's1',
      serviceName: 'S',
      start: start,
      minutes: 40,
      priceMillimes: 35000);

  DateTime future() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + 3, 10);
  }

  group('booking', () {
    test('a second booking of the same slot is rejected', () async {
      await appts.book(draft(future()));
      await expectCode(() => appts.book(draft(future())), ErrorCode.slotTaken);
      await appts.book(draft(future(), barberId: 'b2')); // other barber is free
    });
    test('cancelled slot can be booked again', () async {
      final a = await appts.book(draft(future()));
      await appts.setStatus(a.id, Status.cancelled);
      await appts.book(draft(future()));
    });

    test(
        'checked-in queue counts only earlier appointments for the same barber',
        () async {
      final earlier = await appts.book(draft(future()));
      final target =
          await appts.book(draft(future().add(const Duration(hours: 2))));
      await appts.book(draft(future(), barberId: 'b2'));
      await appts.setStatus(earlier.id, Status.checkedIn);

      expect(await appts.checkedInAhead(target).first, 1);
      await appts.setStatus(earlier.id, Status.completed);
      expect(await appts.checkedInAhead(target).first, 0);
    });
  });

  test('completed appointments add ratings to the shop aggregate', () async {
    final appointment = Appointment(
      id: 'completed-1',
      customerId: 'u4',
      customerName: 'Alex',
      barberId: 'b1',
      barberName: 'Marcus Vance',
      serviceId: 's1',
      serviceName: 'Cut',
      start: DateTime.now().subtract(const Duration(days: 1)),
      minutes: 40,
      priceMillimes: 35000,
      status: Status.completed,
      shopId: 'demo-downtown',
    );
    db.appointments.add(appointment);

    await appts.rateShop(appointment, 4);
    final shop = await MemoryShopRepository(db).activeShop('demo-downtown');

    expect(appointment.shopRating, 4);
    expect(shop?.rating, 4);
    expect(shop?.reviews, 1);
    await expectCode(
        () => appts.rateShop(appointment, 5), ErrorCode.permissionDenied);
  });

  group('catalog', () {
    test('removing a barber keeps history and cancels upcoming appointments',
        () async {
      final a = await appts.book(draft(future()));
      final before = (await appts.allFor(owner)).length;
      await catalog.removeBarber('b1');
      final all = await appts.allFor(owner);
      expect(all.length, before);
      expect(all.firstWhere((x) => x.id == a.id).status, Status.cancelled);
      expect((await catalog.barbers()).any((b) => b.id == 'b1'), isFalse);
    });
    test('addService validates input', () async {
      await expectCode(
          () => catalog.addService(name: '', minutes: 30, priceMillimes: 1000),
          ErrorCode.invalidInput);
      await catalog.addService(name: 'Soin', minutes: 30, priceMillimes: 12500);
      expect((await catalog.services()).last.priceMillimes, 12500);
    });
  });
}
