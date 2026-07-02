import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Doctor parses nested today slots', () {
    final doctor = Doctor.fromJson({
      'id': 'doctor-1',
      'name': 'Иван Иванов',
      'specialty': 'specialty-1',
      'rating': 4.8,
      'reviewCount': 12,
      'experience': 7,
      'price': 2500,
      'avatar': 'https://example.com/avatar.jpg',
      'education': 'Medical University',
      'description': 'Experienced doctor',
      'achievements': ['Высшая категория'],
      'todaySlots': [
        {
          'id': 'slot-1',
          'startTime': '2026-07-01T07:00:00.000Z',
          'endTime': '2026-07-01T07:30:00.000Z',
        },
      ],
    });

    expect(doctor.id, 'doctor-1');
    expect(doctor.rating, 4.8);
    expect(doctor.achievements, ['Высшая категория']);
    expect(doctor.todaySlots.single.id, 'slot-1');
  });
}
