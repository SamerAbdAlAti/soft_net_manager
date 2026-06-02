import 'package:objectbox/objectbox.dart';

@Entity()
class PartnerOb {
  @Id()
  int id;
  String name;
  String phone;
  double sharePercentage;
  bool isActive;
  bool isDeleted;

  PartnerOb({
    this.id = 0,
    required this.name,
    this.phone = '',
    this.sharePercentage = 0,
    this.isActive = true,
    this.isDeleted = false,
  });
}
