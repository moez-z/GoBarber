enum Status { pending, confirmed, checkedIn, completed, cancelled, rejected }

extension StatusX on Status {
  /// Cancelled and rejected bookings no longer occupy the barber's time.
  bool get releasesSlot => this == Status.cancelled || this == Status.rejected;

  bool get customerCanCancel =>
      this == Status.pending || this == Status.confirmed;
}

class Appointment {
  Appointment({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.barberId,
    required this.barberName,
    required this.serviceId,
    required this.serviceName,
    required this.start,
    required this.minutes,
    required this.priceMillimes,
    this.status = Status.confirmed,
    this.shopId = '',
    this.employeeId = '',
    this.shopRating,
    List<String>? serviceIds,
    List<String>? serviceNames,
  })  : serviceIds = serviceIds ?? (serviceId.isEmpty ? const [] : [serviceId]),
        serviceNames =
            serviceNames ?? (serviceName.isEmpty ? const [] : [serviceName]);
  final String id,
      customerId,
      customerName,
      barberId,
      barberName,
      serviceId,
      serviceName;

  /// Tenant id and assigned employee id used by Firestore rules. Empty only for legacy demo data.
  final String shopId, employeeId;
  int? shopRating;
  final List<String> serviceIds, serviceNames;
  final DateTime start;
  final int minutes, priceMillimes;
  Status status;

  String get displayServiceName =>
      serviceNames.isEmpty ? serviceName : serviceNames.join(' + ');

  DateTime get end => start.add(Duration(minutes: minutes));

  Appointment copyWithId(String newId) => Appointment(
        id: newId,
        customerId: customerId,
        customerName: customerName,
        barberId: barberId,
        barberName: barberName,
        serviceId: serviceId,
        serviceName: serviceName,
        start: start,
        minutes: minutes,
        priceMillimes: priceMillimes,
        status: status,
        shopId: shopId,
        employeeId: employeeId,
        shopRating: shopRating,
        serviceIds: serviceIds,
        serviceNames: serviceNames,
      );
}
