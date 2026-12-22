import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokepay_sdk/pokepay_sdk.dart';
import 'package:pokepay_sdk/responses.dart';
import 'package:pokepay_sdk/veritrans_api/veritrans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void failWith(String code, String message) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: code, message: message);
    });
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> getVeritransToken() => VeritransAPI().getVeritransToken(
        cardNumber: 'dummy',
        cardExpiryDate: 'dummy',
        securityCode: 'dummy',
        tokenApiKey: 'dummy',
        cardholderName: 'dummy',
      );

  const rejectedCard = '{"status":"failure","code":"invalid_card_expire",'
      '"message":"Card expire is invalid."}';

  test('a rejected card throws VeritransRequestError with every field',
      () async {
    failWith('VeritransRequestError', rejectedCard);

    await expectLater(
      getVeritransToken(),
      throwsA(isA<VeritransRequestError>()
          .having((e) => e.status, 'status', 'failure')
          .having((e) => e.code, 'code', 'invalid_card_expire')
          .having((e) => e.message, 'message', 'Card expire is invalid.')
          .having((e) => e.toString(), 'toString()',
              contains('invalid_card_expire'))),
    );
  });

  test('apps that only catch ProcessingError still catch it', () async {
    failWith('VeritransRequestError', rejectedCard);

    String? caught;
    try {
      await getVeritransToken();
    } on ProcessingError catch (e) {
      caught = e.message;
    }

    expect(caught, 'Card expire is invalid.');
  });

  test('a plain ProcessingError is not a VeritransRequestError', () async {
    failWith('ProcessingError', '{"message":"offline"}');

    await expectLater(
      getVeritransToken(),
      throwsA(allOf(
        isA<ProcessingError>().having((e) => e.message, 'message', 'offline'),
        isNot(isA<VeritransRequestError>()),
      )),
    );
  });

  test('APIRequestError keeps its type and shape', () async {
    failWith(
      'APIRequestError',
      '{"status_code":422,"error":{"type":"invalid_parameters",'
          '"message":"Invalid parameters"}}',
    );

    await expectLater(
      invokeMethod<Object?>((j) => j, 'getTerminal', {}),
      throwsA(isA<APIRequestError>()
          .having((e) => e.statusCode, 'statusCode', 422)
          .having((e) => e.error.type, 'error.type', 'invalid_parameters')
          .having(
              (e) => e.error.message, 'error.message', 'Invalid parameters')),
    );
  });

  test('OAuthRequestError keeps its type and shape', () async {
    failWith(
      'OAuthRequestError',
      '{"status_code":400,"error":{"error":"invalid_grant"}}',
    );

    await expectLater(
      invokeMethod<Object?>((j) => j, 'exchangeAuthCode', {}),
      throwsA(isA<OAuthRequestError>()
          .having((e) => e.statusCode, 'statusCode', 400)
          .having((e) => e.error.error, 'error.error', 'invalid_grant')),
    );
  });
}
