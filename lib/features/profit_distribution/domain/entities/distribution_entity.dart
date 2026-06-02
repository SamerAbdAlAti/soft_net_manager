class DistributionEntity {
  final int id;
  final DateTime fromDate;
  final DateTime toDate;
  final double totalNetProfit;
  final String note;
  final DateTime createdAt;
  final bool isDeleted;

  const DistributionEntity({
    required this.id,
    required this.fromDate,
    required this.toDate,
    required this.totalNetProfit,
    this.note = '',
    required this.createdAt,
    this.isDeleted = false,
  });
}
