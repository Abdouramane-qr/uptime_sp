class JobItem {
  final String id;
  final String userId;
  final String status;
  final String? serviceType;
  final String? vehicleType;
  final String? breakdownDetails;
  final double? pickupLat;
  final double? pickupLng;
  final double? destinationLat;
  final double? destinationLng;
  final String? assignedProviderId;
  final double? estimatedPrice;
  final DateTime createdAt;

  const JobItem({
    required this.id,
    required this.userId,
    required this.status,
    required this.createdAt,
    this.serviceType,
    this.vehicleType,
    this.breakdownDetails,
    this.pickupLat,
    this.pickupLng,
    this.destinationLat,
    this.destinationLng,
    this.assignedProviderId,
    this.estimatedPrice,
  });

  factory JobItem.fromMap(Map<String, dynamic> map) {
    return JobItem(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      status: (map['status'] as String?) ?? 'pending',
      serviceType: map['service_type'] as String?,
      vehicleType: map['vehicle_type'] as String?,
      breakdownDetails: map['breakdown_details'] as String?,
      pickupLat: (map['pickup_lat'] as num?)?.toDouble(),
      pickupLng: (map['pickup_lng'] as num?)?.toDouble(),
      destinationLat: (map['destination_lat'] as num?)?.toDouble(),
      destinationLng: (map['destination_lng'] as num?)?.toDouble(),
      assignedProviderId: map['assigned_provider_id'] as String?,
      estimatedPrice: (map['estimated_price'] as num?)?.toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
