import 'package:objectbox/objectbox.dart';

@Entity()
class CategoryOb {
  @Id()
  int id;
  String name;
  bool isActive;

  CategoryOb({
    this.id = 0,
    required this.name,
    this.isActive = true,
  });
}
