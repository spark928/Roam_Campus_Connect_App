import 'package:vmap/vmap.dart';

class CampusPlace {
  final String id;
  final String name;
  final LatLng position;

  const CampusPlace({
    required this.id,
    required this.name,
    required this.position,
  });
}

const List<CampusPlace> departmentLocations = [
  CampusPlace(
    id: 'cse',
    name: 'Computer Science & Engineering',
    position: LatLng(11.321697, 75.934250),
  ),
  CampusPlace(
    id: 'architecture',
    name: 'Architecture & Planning',
    position: LatLng(11.3226875, 75.9369375),
  ),
  CampusPlace(
    id: 'chemical',
    name: 'Chemical Engineering',
    position: LatLng(11.3235625, 75.9376875),
  ),
  CampusPlace(
    id: 'chemistry',
    name: 'Chemistry',
    position: LatLng(11.3236875, 75.9388125),
  ),
  CampusPlace(
    id: 'bioscience',
    name: 'Bioscience & Engineering',
    position: LatLng(11.3236875, 75.9379375),
  ),
  CampusPlace(
    id: 'electrical',
    name: 'Electrical Engineering',
    position: LatLng(11.3226875, 75.9346875),
  ),
  CampusPlace(
    id: 'materials',
    name: 'Materials Science & Engineering',
    position: LatLng(11.3223125, 75.9363125),
  ),
  CampusPlace(
    id: 'mechanical',
    name: 'Mechanical Engineering',
    position: LatLng(11.3220625, 75.9351875),
  ),
];

class DepartmentOption {
  final String id;
  final String name;

  const DepartmentOption({
    required this.id,
    required this.name,
  });
}

const List<DepartmentOption> departmentOptions = [
  DepartmentOption(id: 'architecture', name: 'Architecture & Planning'),
  DepartmentOption(id: 'bioscience', name: 'Bioscience & Engineering'),
  DepartmentOption(id: 'chemical', name: 'Chemical Engineering'),
  DepartmentOption(id: 'chemistry', name: 'Chemistry'),
  DepartmentOption(id: 'civil', name: 'Civil Engineering'),
  DepartmentOption(id: 'cse', name: 'Computer Science & Engineering'),
  DepartmentOption(id: 'education', name: 'Department of Education'),
  DepartmentOption(id: 'earth_space', name: 'Earth and Space Sciences'),
  DepartmentOption(id: 'electrical', name: 'Electrical Engineering'),
  DepartmentOption(
    id: 'electronics_communication',
    name: 'Electronics & Communication Engineering',
  ),
  DepartmentOption(
    id: 'humanities',
    name: 'Humanities, Arts and Social Sciences',
  ),
  DepartmentOption(id: 'management', name: 'Management Studies'),
  DepartmentOption(
    id: 'materials',
    name: 'Materials Science and Engineering',
  ),
  DepartmentOption(id: 'mathematics', name: 'Mathematics'),
  DepartmentOption(id: 'mechanical', name: 'Mechanical Engineering'),
  DepartmentOption(id: 'physics', name: 'Physics'),
];
