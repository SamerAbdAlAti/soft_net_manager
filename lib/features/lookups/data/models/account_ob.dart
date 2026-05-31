import 'package:objectbox/objectbox.dart';

@Entity()
class AccountOb {
  @Id()
  int id;
  String name;
  bool isActive;

  AccountOb({
    this.id = 0,
    required this.name,
    this.isActive = true,
  });
}
