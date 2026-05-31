import 'package:equatable/equatable.dart';

class Company extends Equatable {
  final int id;
  final String name;
  final bool isActive;

  const Company({required this.id, required this.name, this.isActive = true});

  @override
  List<Object?> get props => [id, name, isActive];

  Company copyWith({int? id, String? name, bool? isActive}) => Company(
        id: id ?? this.id,
        name: name ?? this.name,
        isActive: isActive ?? this.isActive,
      );
}
