import 'package:objectbox/objectbox.dart';

@Entity()
class CompanyOb {
  @Id()
  int id;
  String name;
  bool isActive;

  CompanyOb({
    this.id = 0,
    required this.name,
    this.isActive = true,
  });
}
