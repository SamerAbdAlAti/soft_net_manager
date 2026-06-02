import 'package:objectbox/objectbox.dart';

@Entity()
class DistributionOb {
  @Id()
  int id;

  @Property(type: PropertyType.date)
  DateTime fromDate;

  @Property(type: PropertyType.date)
  DateTime toDate;

  double totalNetProfit;
  String note;

  @Property(type: PropertyType.date)
  DateTime createdAt;

  bool isDeleted;

  DistributionOb({
    this.id = 0,
    required this.fromDate,
    required this.toDate,
    required this.totalNetProfit,
    this.note = '',
    required this.createdAt,
    this.isDeleted = false,
  });
}
