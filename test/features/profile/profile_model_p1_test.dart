import 'package:finnet/features/profile/data/models/profile_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('year and events_attended: under profile or top level, out-of-range dropped', () {
    final a = UserProfileModel.fromJson({
      'id': 1,
      'profile': {'year': 3},
      'events_attended': 12,
    }).toEntity();
    expect(a.year, 3);
    expect(a.eventsAttended, 12);

    final b = UserProfileModel.fromJson({'id': 1, 'year': 0, 'events_attended': -1}).toEntity();
    expect(b.year, isNull);
    expect(b.eventsAttended, isNull);

    final c = UserProfileModel.fromJson({'id': 1}).toEntity();
    expect(c.year, isNull);
    expect(c.eventsAttended, isNull);
  });

  test('organisation city and point', () {
    final o = OrganizationModel.fromJson({'id': 2, 'name': 'CET', 'city': 'Trivandrum', 'lat': 8.54, 'lng': 76.9});
    expect(o.city, 'Trivandrum');
    expect(o.lat, 8.54);
    expect(o.lng, 76.9);
    final back = OrganizationModel.fromJson(o.toJson());
    expect(back.lat, 8.54);
  });
}
