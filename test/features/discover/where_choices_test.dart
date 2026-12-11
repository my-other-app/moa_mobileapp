import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/widgets/filter_widgets.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tvm = DiscoverWhere(
      city: 'Thiruvananthapuram', region: 'Kerala', lat: 8.5, lng: 76.9, source: WhereSource.ip);
  const cet = Organization(id: 9, name: 'College of Engineering Trivandrum (CET)');

  test("X9's order: college, three cities, everywhere in the region, online, the rest", () {
    final c = whereChoices(tvm, college: cet, offerOnline: true);
    expect(c.take(6).map((x) => x.title), [
      'Near CET · Thiruvananthapuram',
      'Kochi',
      'Kozhikode',
      'Thrissur',
      'Everywhere in Kerala',
      'Online only',
    ]);
    expect(c.first.detail, 'Your college');
    expect((c.first.pick as CityPick).city.slug, 'thiruvananthapuram');
    // The college's city is not listed twice; every city is still there.
    expect(c.where((x) => x.id == 'city-thiruvananthapuram'), isEmpty);
    expect(c.any((x) => x.id == 'city-bengaluru'), isTrue);
    expect(whereChosen(c, tvm, DiscoverPlace.near), 'college');
    expect(whereChosen(c, tvm, DiscoverPlace.everywhere), 'everywhere');
    expect(whereChosen(c, tvm, DiscoverPlace.everywhere, online: true), 'online');
  });

  test('a place that is not one of the cities gets its own row; no college, no online', () {
    const mumbai = DiscoverWhere(city: 'Shillong', region: 'Meghalaya', lat: 19, lng: 72.8, source: WhereSource.ip);
    final c = whereChoices(mumbai);
    expect(c.first.title, 'Near Shillong');
    expect(c.any((x) => x.id == 'online'), isFalse);
    expect(c.any((x) => x.title == 'Everywhere in Meghalaya'), isTrue);
    expect(whereChosen(c, mumbai, DiscoverPlace.near), 'near');
    // Kerala first when the region is not known.
    expect(whereChoices(DiscoverWhere.unknown)[3].title, 'Everywhere in Kerala');
  });

  test('a college whose city is not known gets no row', () {
    expect(collegeCity(const Organization(id: 1, name: 'Some College')), isNull);
    expect(collegeCity(const Organization(id: 2, name: 'Model Engineering College', address: 'Ernakulam'))?.slug,
        'kochi');
  });

  test('a college\'s own city or point wins over its name', () {
    expect(collegeCity(const Organization(id: 3, name: 'Some College', city: 'Cochin'))?.slug, 'kochi');
    expect(collegeCity(const Organization(id: 4, name: 'Kochi College', lat: 8.55, lng: 76.91))?.slug,
        isNot('kochi'));
  });
}
