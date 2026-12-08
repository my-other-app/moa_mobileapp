import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/config/env/env.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/events/presentation/pages/event_form_page.dart';
import 'package:finnet/features/events/presentation/pages/individual_event_page.dart';
import 'package:finnet/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:finnet/features/payments/payment_confirmation.dart';
import 'package:finnet/features/payments/presentation/confirming_payment.dart';
import 'package:finnet/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../events/events_fakes.dart';
import 'package:finnet/features/payments/presentation/redesign/checkout_view.dart';
import 'package:finnet/features/payments/presentation/redesign/payment_failed_view.dart';

import 'razorpay_flow_fakes.dart';

Future<void> _settle(WidgetTester tester, [int times = 8]) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The app's payments over the fake API: the real repository and data
/// source, so the order, the checkout and the verification are the app's.
final _payments = [
  paymentRemoteDataSourceProvider.overrideWith(
      (ref) => PaymentRemoteDataSourceImpl(APIService.instance.dio)),
];

Future<void> _pumpEvent(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(800, 3000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ..._payments,
    ],
    child: const MaterialApp(home: IndividualEventPage(eventId: 7)),
  ));
  await _settle(tester, 6);
}

void main() {
  late RouteAdapter api;

  setUp(() => api = useFakeApi());

  group('Finish payment on the event page', () {
    testWidgets(
        "opens Razorpay with the club's key and the order, verifies the "
        'payment, and shows the ticket', (tester) async {
      final sheet = FakeRazorpaySheet(razorpayPaid)..install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: true))
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'status': 'paid'});
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester);

      final order = api.sent('POST', '/payments/orders').single;
      expect(order.queryParameters, {'checkout': checkoutVersion});
      expect(order.data, {
        'source': 'event_registration',
        'payload': {'event_id': 7, 'event_registration_id': 'reg-1'},
      });

      expect(sheet.opened, [
        {
          'key': 'rzp_live_club',
          'order_id': 'order_1',
          'amount': 25000,
          'currency': 'INR',
          'name': 'MyOtherApp',
          'prefill': {
            'name': 'Asha Menon',
            'email': 'asha@example.com',
            'contact': '9876543210',
          },
        },
      ]);

      final verify = api.sent('POST', '/payments/verify').single;
      expect(verify.data, {
        'razorpay_order_id': 'order_1',
        'razorpay_payment_id': 'pay_1',
      });
      expect(verify.extra['skipAuth'], isTrue);

      expect(find.text('Payment received. Your ticket is ready.'),
          findsOneWidget);
      expect(find.text('VIEW TICKET'), findsOneWidget);
      expect(find.text('FINISH PAYMENT'), findsNothing);
    });

    testWidgets(
        "an older server's order carries no key: the app's own key opens it",
        (tester) async {
      final sheet = FakeRazorpaySheet(razorpayPaid)..install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('POST', '/payments/orders', paymentOrderBody(keyId: null))
        ..on('POST', '/payments/verify', {'status': 'paid'});
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester);

      expect(sheet.opened.single['key'], Env.razorpayKeyId);
    });

    testWidgets(
        'closing the sheet without paying keeps the registration, says so, '
        'and verifies nothing', (tester) async {
      final sheet = FakeRazorpaySheet(razorpayCancelled)..install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('POST', '/payments/orders', paymentOrderBody());
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester);

      expect(sheet.opened, hasLength(1));
      expect(api.sent('POST', '/payments/verify'), isEmpty);
      expect(
          find.text('Payment not completed. Your registration is saved — '
              'tap Finish payment to try again.'),
          findsOneWidget);
      expect(find.text('FINISH PAYMENT'), findsOneWidget);
      expect(find.text('VIEW TICKET'), findsNothing);
    });

    testWidgets(
        'a payment the server refused to verify is not shown as paid, and '
        'not offered again: it is being confirmed', (tester) async {
      FakeRazorpaySheet(razorpayPaid).install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify',
            {'message': 'Signature mismatch', 'error_code': 'BAD_SIGNATURE'},
            status: 400);
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester, 300);

      // Not asked again: asking again won't change a refusal.
      expect(api.sent('POST', '/payments/verify'), hasLength(1));
      expect(find.text('Payment received. Your ticket is ready.'),
          findsNothing);
      await tester.tap(find.byKey(ConfirmingPaymentDialog.okKey));
      await _settle(tester);
      expect(find.byKey(IndividualEventPage.checkPaymentKey), findsOneWidget);
      expect(find.text('FINISH PAYMENT'), findsNothing);
    });

    testWidgets(
        'paid on Razorpay, the server down for a moment: verify is asked '
        'again, and the ticket shows', (tester) async {
      FakeRazorpaySheet(razorpayPaid).install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: true))
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'message': 'Bad gateway'},
            status: 502)
        ..on('POST', '/payments/verify', {'status': 'paid'});
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester);
      // Said while it is asked again.
      expect(find.text(ConfirmingPaymentDialog.title), findsOneWidget);
      await _settle(tester, 40);

      expect(api.sent('POST', '/payments/verify'), hasLength(2));
      expect(find.text('Payment received. Your ticket is ready.'),
          findsOneWidget);
      expect(find.text('VIEW TICKET'), findsOneWidget);
    });

    testWidgets(
        "paid on Razorpay and the server can't be reached at all: \"we're "
        'confirming your payment", Check payment instead of Finish payment, '
        'and the ticket once it is confirmed', (tester) async {
      final sheet = FakeRazorpaySheet(razorpayPaid)..install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'message': 'Unavailable'},
            status: 503);
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester, 600);

      // Asked four times (1 s, 3 s, 8 s apart), then the registration read.
      expect(api.sent('POST', '/payments/verify'), hasLength(4));
      expect(find.text(paymentConfirmingMessage), findsOneWidget);
      expect(find.textContaining('try again'), findsNothing);
      await tester.tap(find.byKey(ConfirmingPaymentDialog.okKey));
      await _settle(tester);

      expect(find.byKey(IndividualEventPage.confirmingPaymentKey),
          findsOneWidget);
      expect(find.text('FINISH PAYMENT'), findsNothing);

      // Not there yet: Check payment says so, and stays.
      api.on('GET', '/events/info/7', paidEventInfo(isPaid: true));
      await tester.tap(find.byKey(IndividualEventPage.checkPaymentKey));
      await _settle(tester);
      expect(find.byKey(IndividualEventPage.checkPaymentKey), findsOneWidget);
      expect(find.text(paymentConfirmingMessage), findsWidgets);
      // The note it showed goes.
      await _settle(tester, 120);

      // The webhook got there: Check payment shows the ticket.
      await tester.tap(find.byKey(IndividualEventPage.checkPaymentKey));
      await _settle(tester);
      expect(find.text('VIEW TICKET'), findsOneWidget);
      expect(find.byKey(IndividualEventPage.checkPaymentKey), findsNothing);
      expect(sheet.opened, hasLength(1), reason: 'never paid twice');
    });

    testWidgets(
        'a registration removed before the payment went through says it is '
        'being refunded (409 REGISTRATION_REMOVED)', (tester) async {
      FakeRazorpaySheet(razorpayPaid).install(tester);
      api
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false))
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on(
            'POST',
            '/payments/verify',
            {
              'message': 'This registration was cancelled before the payment '
                  'went through. The payment is being refunded in full.',
              'error_code': 'REGISTRATION_REMOVED',
            },
            status: 409);
      await _pumpEvent(tester);

      await tester.tap(find.text('FINISH PAYMENT'));
      await _settle(tester);

      expect(api.sent('POST', '/payments/verify'), hasLength(1));
      expect(find.textContaining('refunded in full'), findsOneWidget);
      expect(find.text('Payment received. Your ticket is ready.'),
          findsNothing);
    });
  });

  group('registering for a paid event', () {
    Future<List<String>> pumpForm(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(800, 3200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final went = <String>[];
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const EventFormPage(
            eventId: 7,
            additionalDetails: [],
            hasFee: true,
            isOnline: false,
          ),
        ),
        GoRoute(
          path: '/events/registration-success',
          builder: (_, state) {
            went.add(state.uri.path);
            return const Scaffold(body: Text('Registered!'));
          },
        ),
        GoRoute(
          path: '/events/:id',
          builder: (_, state) {
            went.add(state.uri.path);
            return const Scaffold(body: Text('The event'));
          },
        ),
      ]);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          isAuthenticatedProvider.overrideWithValue(true),
          ..._payments,
        ],
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
      return went;
    }

    void registersOwing250() =>
        api.on('POST', '/events/registration/7/register', {
          'event_id': 7,
          'event_name': 'Hack Night',
          'event_registration_id': 'reg-1',
          'pay_amount': 250,
          'ticket_id': 'T-1',
          'event_datetime': '2030-12-01T10:00:00Z',
          'full_name': 'Asha Menon',
        });

    testWidgets(
        'the form registers, Razorpay takes the fee, and the success screen '
        'follows', (tester) async {
      final sheet = FakeRazorpaySheet(razorpayPaid)..install(tester);
      registersOwing250();
      api
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'status': 'paid'});
      final went = await pumpForm(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      // The app's checkout (Figma E5), then Razorpay's sheet.
      await tester.tap(find.byKey(CheckoutView.payKey));
      await tester.pumpAndSettle();

      expect(api.sent('POST', '/events/registration/7/register'),
          hasLength(1));
      expect(
          (api.sent('POST', '/payments/orders').single.data as Map)['payload'],
          {'event_id': 7, 'event_registration_id': 'reg-1'});
      expect(sheet.opened.single['amount'], 25000);
      // Opened at the way chosen on the checkout: any UPI app first.
      expect((sheet.opened.single['prefill'] as Map)['method'], 'upi');
      expect(api.sent('POST', '/payments/verify'), hasLength(1));
      expect(went, ['/events/registration-success']);
    });

    testWidgets(
        'closing the sheet holds the place and stays on the form, with no '
        'success screen', (tester) async {
      FakeRazorpaySheet(razorpayCancelled).install(tester);
      registersOwing250();
      api.on('POST', '/payments/orders', paymentOrderBody());
      final went = await pumpForm(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CheckoutView.payKey));
      await tester.pumpAndSettle();
      // The checkout stays, to try again or another way; back, the form.
      expect(
          find.text('Payment not completed. Your place is held — try again '
              'or pick another way.'),
          findsOneWidget);
      Navigator.of(tester.element(find.byKey(CheckoutView.payKey))).pop();
      await tester.pumpAndSettle();

      expect(
          find.text('Payment not completed. Your place is held — tap '
              'Continue to pay.'),
          findsOneWidget);
      expect(api.sent('POST', '/payments/verify'), isEmpty);
      expect(went, isEmpty);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets(
        'refused by the bank: "didn\'t go through" with the reason; Pay '
        'another way goes back to the ways to pay', (tester) async {
      FakeRazorpaySheet(const {
        'type': 1,
        'data': {
          'code': 0,
          'message': 'Payment failed',
          'responseBody': {
            'error': {'description': 'Declined by bank'},
          },
        },
      }).install(tester);
      registersOwing250();
      api.on('POST', '/payments/orders', paymentOrderBody());
      final went = await pumpForm(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CheckoutView.payKey));
      await tester.pumpAndSettle();

      expect(find.text('Payment didn’t go through'), findsOneWidget);
      expect(find.text('Declined by bank'), findsOneWidget);
      expect(find.text('Any UPI app'), findsOneWidget);
      expect(went, isEmpty);

      await tester.tap(find.byKey(PaymentFailedView.otherWayKey));
      await tester.pumpAndSettle();
      expect(find.byKey(CheckoutView.payKey), findsOneWidget);
    });

    testWidgets(
        "paid on Razorpay and never confirmed: the form is left for the "
        'event, never Continue to pay again', (tester) async {
      final sheet = FakeRazorpaySheet(razorpayPaid)..install(tester);
      registersOwing250();
      api
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'message': 'Unavailable'},
            status: 503)
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: false));
      final went = await pumpForm(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CheckoutView.payKey));
      // Timed pumps: the form's button spins until the dialog is read.
      await _settle(tester, 600);

      expect(find.text(paymentConfirmingMessage), findsOneWidget);
      await tester.tap(find.byKey(ConfirmingPaymentDialog.okKey));
      await tester.pumpAndSettle();

      expect(find.text('Payment not completed. Your place is held — tap '
          'Continue to pay.'), findsNothing);
      expect(went, ['/events/7']);
      expect(find.text('The event'), findsOneWidget);
      expect(sheet.opened, hasLength(1));
    });

    testWidgets(
        'paid on Razorpay, verify failed, the webhook already in: the '
        'success screen', (tester) async {
      FakeRazorpaySheet(razorpayPaid).install(tester);
      registersOwing250();
      api
        ..on('POST', '/payments/orders', paymentOrderBody())
        ..on('POST', '/payments/verify', {'message': 'Unavailable'},
            status: 503)
        ..on('GET', '/events/info/7', paidEventInfo(isPaid: true));
      final went = await pumpForm(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(CheckoutView.payKey));
      await tester.pumpAndSettle();

      expect(went, ['/events/registration-success']);
    });
  });
}
