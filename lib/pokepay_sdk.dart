import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'bank_api/private_money.dart';
import 'parameters/transaction_strategy.dart';
import 'parameters/request_id.dart';

import 'bank_api/bill.dart';
import 'bank_api/check.dart';
import 'bank_api/cpm_token.dart';
import 'bank_api/terminal.dart';
import 'bank_api/transaction.dart';
import 'o_auth_api/o_auth.dart';
import 'parameters/product.dart';
import 'responses.dart';

enum APIEnv {
  PRODUCTION,
  SANDBOX,
  QA,
  DEVELOPMENT,
  TOPIC1,
  TOPIC2,
  TOPIC3,
  LOADTEST,
}

// In Android and iOS SDK plugin, flutterEnvToSDKEnv
// case 0: return Env.PRODUCTION;
// case 1: return Env.SANDBOX;
// case 2: return Env.QA;
// case 3: return Env.DEVELOPMENT;
// default: return Env.DEVELOPMENT;
int envToInt(APIEnv apiEnv) {
  switch (apiEnv) {
    case APIEnv.PRODUCTION:
      return 0;
    case APIEnv.SANDBOX:
      return 1;
    case APIEnv.QA:
      return 2;
    case APIEnv.DEVELOPMENT:
      return 3;
    case APIEnv.TOPIC1:
      return 4;
    case APIEnv.TOPIC2:
      return 5;
    case APIEnv.TOPIC3:
      return 6;
    case APIEnv.LOADTEST:
      return 7;
    default:
      return 3;
  }
}

enum LogLevel {
  verbose,
  debug,
  info,
  warning,
  error,
  wtf,
}

var logger = (() {
  Logger.level = Level.warning;
  Logger rt = new Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      // number of method calls to be displayed
      errorMethodCount: 8,
      // number of method calls if stacktrace is provided
      lineLength: 120,
      // width of the output
      colors: true,
      // Colorful log messages
      printEmojis: false,
      // Print an emoji for each log message
      printTime: true, // Should each log print contain a timestamp
    ),
  );
  return rt;
})();

void setLogLevel(LogLevel lev) {
  Level l;
  switch (lev) {
    case LogLevel.verbose:
      l = Level.verbose;
      break;
    case LogLevel.debug:
      l = Level.debug;
      break;
    case LogLevel.info:
      l = Level.info;
      break;
    case LogLevel.warning:
      l = Level.warning;
      break;
    case LogLevel.error:
      l = Level.error;
      break;
    case LogLevel.wtf:
      l = Level.wtf;
      break;
  }
  Logger.level = l;
  logger = new Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      // number of method calls to be displayed
      errorMethodCount: 8,
      // number of method calls if stacktrace is provided
      lineLength: 120,
      // width of the output
      colors: true,
      // Colorful log messages
      printEmojis: false,
      // Print an emoji for each log message
      printTime: true, // Should each log print contain a timestamp
    ),
  );
}

const MethodChannel channel = const MethodChannel('jp.pokepay/pokepay_sdk');

Future<T> invokeMethod<T>(T factory(dynamic data), String methodName,
    Map<String, dynamic> args) async {
  try {
    logger.d("methodName: " + methodName + " args: " + args.toString());
    final String json = await channel.invokeMethod(methodName, args);
    logger.d("json: " + json);
    if (T == String) return factory(json);
    return factory(jsonDecode(json));
  } on PlatformException catch (e) {
    final String code = e.code;
    final String message = e.message ?? '';
    if (code == "APIRequestError") {
      final APIRequestError err = APIRequestError.fromJson(jsonDecode(message));
      throw err;
    } else if (code == "OAuthRequestError") {
      final OAuthRequestError err =
          OAuthRequestError.fromJson(jsonDecode(message));
      throw err;
    } else if (code == "VeritransRequestError") {
      final VeritransRequestError err =
          VeritransRequestError.fromJson(jsonDecode(message));
      throw err;
    } else {
      final ProcessingError err = ProcessingError.fromJson(jsonDecode(message));
      throw err;
    }
  }
}

const Map<APIEnv, String> envNameMap = {
  APIEnv.PRODUCTION: "",
  APIEnv.SANDBOX: "sandbox",
  APIEnv.QA: "qa",
  APIEnv.DEVELOPMENT: "dev",
  APIEnv.TOPIC1: "topic1",
  APIEnv.TOPIC2: "topic2",
  APIEnv.TOPIC3: "topic3",
  APIEnv.LOADTEST: "loadtest",
};

String getAPIBaseURL(APIEnv env) {
  String name = envNameMap[env]!;
  String suffix = ((name.length > 0) ? ("-" + name) : "");
  return "https://api" + suffix + ".pokepay.jp";
}

class PokepayAPI {
  final APIEnv env;
  final String accessToken;

  PokepayAPI({
    required this.accessToken,
    required this.env,
  });
}

String parseAsPokeregiToken(String token) {
  // * {25 ALNUM} - (Pokeregi_V1 OfflineMode QR)
  final V1_QR_REG = RegExp(r'^([0-9A-Z]{25})$');
  // * https://www.pokepay.jp/pd?={25 ALNUM} - (Pokeregi_V1 OfflineMode NFC)
  // * https://www.pokepay.jp/pd/{25 ALNUM}  - (Pokeregi_V2 OfflineMode QR & NFC)
  final RegExp V1_NFC_V2_QR_NFC_REG = RegExp(
      r'^https://www(?:-dev|-sandbox|-qa|)\.pokepay\.jp/pd(?:/|\\?d=)([0-9A-Z]{25})$');
  // matching
  final v1 = V1_QR_REG.allMatches(token);
  if (V1_QR_REG.hasMatch(token)) {
    return v1.elementAt(0).group(1) ?? "";
  }
  final v2 = V1_NFC_V2_QR_NFC_REG.allMatches(token);
  if (V1_NFC_V2_QR_NFC_REG.hasMatch(token)) {
    return v2.elementAt(0).group(1) ?? "";
  }
  return "";
}

class PokepayClient {
  PokepayAPI api;
  String privateMoneyId;

  PokepayClient({
    required String accessToken,
    APIEnv env = APIEnv.PRODUCTION,
    required String privateMoneyId,
  })  : this.api = PokepayAPI(
          accessToken: accessToken,
          env: env,
        ),
        this.privateMoneyId = privateMoneyId;

  Future<Terminal> getTerminalInfo() async {
    return this.api.getTerminal();
  }

  String getDefaultWebBaseURL(APIEnv env) {
    String name = envNameMap[env]!;
    String suffix = ((name.length > 0) ? ("-" + name) : "");
    return "https://www" + suffix + ".pokepay.jp";
  }

  Future<String> getWebBaseURL(APIEnv env) async {
    return (await this.api.getPrivateMoney(privateMoneyId: this.privateMoneyId))
            .customDomainName ??
        getDefaultWebBaseURL(env);
  }

  Future<TokenInfo> getTokenInfo(String token, APIEnv env) async {
    final webBaseURL = await getWebBaseURL(env);
    final prefixURL =
        token.startsWith(webBaseURL) ? webBaseURL : getDefaultWebBaseURL(env);
    if (token.startsWith(prefixURL + "/cashtrays/")) {
      return TokenInfo(type: TokenType.CASHTRAY, token: "");
    } else if (token.startsWith(prefixURL + "/bills/")) {
      final String uuid = token.substring((prefixURL + "/bills/").length);
      final bill = await api.getBill(id: uuid);
      return TokenInfo(type: TokenType.BILL, token: bill);
    } else if (token.startsWith(prefixURL + "/checks/")) {
      final String uuid = token.substring((prefixURL + "/checks/").length);
      final check = await api.getCheck(id: uuid);
      return TokenInfo(type: TokenType.CHECK, token: check);
    } else if (RegExp(r'^([0-9A-Z]{25})$').hasMatch(token)) {
      final cpmToken = await api.getCpmToken(cpmToken: token);
      return TokenInfo(type: TokenType.CPM, token: cpmToken);
    } else {
      String key = parseAsPokeregiToken(token);
      if (key.length > 0) {
        return TokenInfo(type: TokenType.PAYREGI, token: "");
      } else {
        return TokenInfo(type: TokenType.UNKNOWN, token: "");
      }
    }
  }

  Future<UserTransaction> pay({
    required Bill bill,
    double? amount,
  }) async {
    if (bill.amount != null && bill.amount != 0) {
      if (amount != 0) {
        logger.w(
          "You set amount on having price bill. The amount will be ignored.",
        );
      }
      amount = null;
    }
    return await this.api.createUserTransactionWithBill(
          billId: bill.token,
          amount: amount,
        );
  }

  Future<UserTransaction> topup(
      {required Check check, String? accountId}) async {
    return await this.api.createUserTransactionWithCheck(
        checkId: check.id, accountId: accountId);
  }

  Future<UserTransaction> invokeToken({
    required String token,
  }) async {
    String json = await channel.invokeMethod('scanToken', {
      'env': envToInt(this.api.env),
      'accessToken': this.api.accessToken,
      'token': token,
    });
    return UserTransaction.fromJson(jsonDecode(json));
  }

  Future<String> createToken({
    required bool isMerchant,
    double? amount,
    required String description,
    int? expiresIn,
    String? accountId,
    List<Product>? products,
  }) async {
    String json = await channel.invokeMethod('createToken', {
      'env': envToInt(this.api.env),
      'accessToken': this.api.accessToken,
      'isMerchant': isMerchant,
      'amount': amount,
      'description': description,
      'expiresIn': expiresIn,
      'accountId': accountId,
      'products': products,
      'privateMoneyId': this.privateMoneyId
    });

    return json;
  }

  Future<UserTransaction> scanToken({
    required String scanToken,
    double? amount,
    String? accountId,
    List<Product>? products,
    String? couponId,
    TransactionStrategy strategy = TransactionStrategy.POINT_PREFERRED,
    String? requestId,
  }) async {
    String json = await channel.invokeMethod('scanToken', {
      'env': envToInt(this.api.env),
      'accessToken': this.api.accessToken,
      'scanToken': scanToken,
      'amount': amount,
      'accountId': accountId,
      'products': products,
      'couponId': couponId,
      'tx_strategy': strategy.value,
      'privateMoneyId': this.privateMoneyId,
      'requestId': validateRequestId(requestId),
    });

    return UserTransaction.fromJson(jsonDecode(json));
  }
}

class PokepayOAuthClient {
  final String clientId;
  final String clientSecret;
  final APIEnv env;

  PokepayOAuthClient({
    this.env = APIEnv.PRODUCTION,
    required this.clientId,
    required this.clientSecret,
  });

  String getWebBaseURL(APIEnv env) {
    String name = envNameMap[env]!;
    String suffix = ((name.length > 0) ? ("-" + name) : "");
    return "https://www" + suffix + ".pokepay.jp";
  }

  String getAuthorizationUrl({String contact = ""}) {
    String base = getWebBaseURL(this.env) +
        "/oauth/authorize?client_id=" +
        this.clientId +
        "&response_type=code";
    if (contact.length > 0) {
      return base + "&contact=" + Uri.encodeFull(contact);
    } else {
      return base;
    }
  }

  Future<AccessToken> getAccessToken(String code) async {
    final api = PokepayOAuthAPI(env: this.env);
    return await api.exchangeAuthCode(
        code: code, clientId: this.clientId, clientSecret: this.clientSecret);
  }

  Future<AccessToken> exchangeDelegationCode(String code) async {
    final api = PokepayOAuthAPI(env: this.env);
    return await api.exchangeDelegationCode(
        code: code, clientId: this.clientId, clientSecret: this.clientSecret);
  }

  Future<ExchangedToken> exchangeToken({
    required String subjectToken,
    required String subjectTokenType,
    String? resource,
    String? audience,
    String? requestedTokenType,
    List<String>? scopes,
    String? actorTokenType,
    String? actorToken,
  }) async {
    final api = PokepayOAuthAPI(env: this.env);
    return await api.exchangeToken(
      clientId: this.clientId,
      clientSecret: this.clientSecret,
      subjectToken: subjectToken,
      subjectTokenType: subjectTokenType,
      resource: resource,
      audience: audience,
      requestedTokenType: requestedTokenType,
      scopes: scopes,
      actorTokenType: actorTokenType,
      actorToken: actorToken,
    );
  }
}
