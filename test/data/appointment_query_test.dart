import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/data/appointment_query.dart';
import 'package:gobarber/models/user.dart';

void main() {
  const customer = AppUser(
      id: 'customer-1',
      name: 'Customer',
      email: 'c@example.com',
      role: Role.customer);
  const employee = AppUser(
    id: 'employee-1',
    name: 'Employee',
    email: 'e@example.com',
    role: Role.employee,
    shopId: 'shop-a',
  );
  const owner = AppUser(
    id: 'owner-1',
    name: 'Owner',
    email: 'o@example.com',
    role: Role.owner,
    shopId: 'shop-a',
  );
  const admin = AppUser(
    id: 'admin-1',
    name: 'Admin',
    email: 'a@example.com',
    role: Role.platformAdmin,
  );

  test('customer appointments are scoped to their own uid', () {
    expect(appointmentQueryFiltersFor(customer), {'customerId': customer.id});
  });

  test(
      'employee appointments are scoped to shop and assigned employee, never customerId',
      () {
    final filters = appointmentQueryFiltersFor(employee);
    expect(filters, {'shopId': 'shop-a', 'employeeId': employee.id});
    expect(filters.containsKey('customerId'), isFalse);
  });

  test('owner appointments are scoped to their shop', () {
    expect(appointmentQueryFiltersFor(owner), {'shopId': 'shop-a'});
  });

  test(
      'platform admin query is available only as an empty scope for a separately verified admin',
      () {
    expect(appointmentQueryFiltersFor(admin), isEmpty);
  });
}
