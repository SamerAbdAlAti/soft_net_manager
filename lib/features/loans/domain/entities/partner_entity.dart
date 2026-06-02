class PartnerEntity {
  final int id;
  final String name;
  final String phone;
  final double sharePercentage; // 0–100
  final bool isActive;
  final bool isDeleted;

  const PartnerEntity({
    required this.id,
    required this.name,
    this.phone = '',
    this.sharePercentage = 0,
    this.isActive = true,
    this.isDeleted = false,
  });
}
