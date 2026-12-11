// My certificates (T8 / T10): rows from the pages, a row opens its
// certificate, the sort sheet changes the order and the button's word, and
// with none the empty state sends you to explore.
import 'package:finnet/core/storage/secure_storage_service.dart';
import 'package:finnet/features/profile/data/datasources/certificate_remote_datasource.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/profile/domain/entities/certificate_style.dart';
import 'package:finnet/features/profile/domain/entities/certificate_verification.dart';
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_detail_page.dart';
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_page.dart' as page;
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/certificates_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';

class _Source implements CertificateRemoteDataSource {
  _Source(this.items);

  final List<Certificate> items;

  @override
  Future<CertificatePage> certificatesPage({String? cursor}) async => CertificatePage(items, null);

  @override
  Future<CertificatePage?> savedFirstCertificatesPage() async => null;

  @override
  Future<List<Certificate>> getMyCertificates() async => items;

  @override
  Future<List<Certificate>?> savedCertificates() async => null;

  @override
  Future<CertificateStyle> getStyle(String ticketId) => throw UnimplementedError();

  @override
  Future<CertificateVerification> verify(String code) => throw UnimplementedError();
}

Certificate _cert(String id, String name, DateTime on, {String? club, String? type}) => Certificate(
      ticketId: id,
      eventId: 1,
      eventName: name,
      issuedOn: on,
      clubName: club,
      eventType: type,
    );

Future<List<String>> _pump(WidgetTester tester, List<Certificate> items) async {
  tester.view
    ..physicalSize = const Size(1179, 2556)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final went = <String>[];
  Widget stub(GoRouterState s) {
    went.add(s.uri.path);
    return const Scaffold(body: Text('elsewhere'));
  }

  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const page.CertificatePage()),
    GoRoute(path: '/explore', builder: (_, s) => stub(s)),
    GoRoute(path: '/verify/certificates', builder: (_, s) => stub(s)),
    GoRoute(path: '/profile/certificates/:id', builder: (_, s) => stub(s)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      certificateRemoteDataSourceProvider.overrideWithValue(_Source(items)),
      certificatesKeptProvider.overrideWithValue(null),
      secureStorageServiceProvider.overrideWithValue(MemoryStorage()),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  return went;
}

void main() {
  final items = [
    _cert('MOA-1', 'Build with AI', DateTime(2026, 11, 14), club: 'GDG Cloud Trivandrum', type: 'Hackathon'),
    _cert('MOA-2', 'Blender 3D workshop', DateTime(2026, 10, 24), club: 'IEDC CET'),
  ];

  testWidgets('the rows, newest first, each opening its certificate', (tester) async {
    final went = await _pump(tester, items);

    expect(find.text('ALL CERTIFICATES'), findsOneWidget);
    expect(find.text('GDG Cloud Trivandrum · Hackathon'), findsOneWidget);
    expect(find.text('IEDC CET'), findsOneWidget);
    expect(find.text('14 Nov 2026'), findsOneWidget);
    expect(find.text('SORT · NEWEST'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Build with AI')).dy,
        lessThan(tester.getTopLeft(find.text('Blender 3D workshop')).dy));

    await tester.tap(find.text('Blender 3D workshop'));
    await tester.pumpAndSettle();
    expect(went, ['/profile/certificates/MOA-2']);
  });

  testWidgets('the sort sheet: oldest first, and the button says so', (tester) async {
    await _pump(tester, items);

    await tester.tap(find.byKey(CertificatesView.sortKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sort-oldest')));
    await tester.pumpAndSettle();

    expect(find.text('SORT · OLDEST'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Blender 3D workshop')).dy,
        lessThan(tester.getTopLeft(find.text('Build with AI')).dy));
  });

  testWidgets('typing filters the list', (tester) async {
    await _pump(tester, items);

    await tester.enterText(find.byType(TextField), 'blender');
    await tester.pump();

    expect(find.text('Blender 3D workshop'), findsOneWidget);
    expect(find.text('Build with AI'), findsNothing);
  });

  testWidgets('PINNED with none pinned says how to pin', (tester) async {
    await _pump(tester, items);

    await tester.tap(find.text('PINNED'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('NO PINNED CERTIFICATES'), findsOneWidget);
  });

  testWidgets('none at all: T10, and EXPLORE EVENTS', (tester) async {
    final went = await _pump(tester, const []);

    expect(find.text('NO CERTIFICATES YET'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(CertificatesView.sortKey), findsNothing);

    await tester.tap(find.byKey(const ValueKey('certificates-explore')));
    await tester.pumpAndSettle();
    expect(went, ['/explore']);
  });

  test("LINKEDIN fills in LinkedIn's add-a-certification form", () {
    final uri = CertificateDetailPage.linkedInAddUrl(Certificate(
      ticketId: 'MOA-9',
      eventId: 9,
      eventName: 'Oasis Hackathon 5.0 — Winner',
      issuedOn: DateTime(2026, 9, 12),
      clubName: 'Tinkerhub CET',
      number: 'MOA-CRT-8K21-0912',
      shareUrl: 'https://myotherapp.in/certificates/abc',
    ));
    expect(uri.host, 'www.linkedin.com');
    expect(uri.path, '/profile/add');
    expect(uri.queryParameters, {
      'startTask': 'CERTIFICATION_NAME',
      'name': 'Oasis Hackathon 5.0 — Winner',
      'organizationName': 'Tinkerhub CET',
      'issueYear': '2026',
      'issueMonth': '9',
      'certUrl': 'https://myotherapp.in/certificates/abc',
      'certId': 'MOA-CRT-8K21-0912',
    });
  });

  testWidgets('Verify a certificate sits in the bar (moved from Profile)', (tester) async {
    final went = await _pump(tester, items);
    await tester.tap(find.byKey(CertificatesView.verifyKey));
    await tester.pumpAndSettle();
    expect(went, ['/verify/certificates']);
  });
}
