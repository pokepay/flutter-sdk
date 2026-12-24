import 'package:json_annotation/json_annotation.dart';

import '../responses.dart';

part 'error.g.dart';

@JsonSerializable()
class Error extends Response {
  final String type;
  final String message;

  Error({
    required this.type,
    required this.message,
  });

  factory Error.fromJson(Map<String, dynamic> json) => _$ErrorFromJson(json);

  Map<String, dynamic> toJson() => _$ErrorToJson(this);
}

@JsonSerializable()
class OAuthError extends Response {
  final String error;

  OAuthError({
    required this.error,
  });

  factory OAuthError.fromJson(Map<String, dynamic> json) => _$OAuthErrorFromJson(json);

  Map<String, dynamic> toJson() => _$OAuthErrorToJson(this);
}

@JsonSerializable()
class APIRequestError extends Response {
  final int statusCode;
  final Error error;

  APIRequestError({
    required this.statusCode,
    required this.error,
  });

  factory APIRequestError.fromJson(Map<String, dynamic> json) => _$APIRequestErrorFromJson(json);

  Map<String, dynamic> toJson() => _$APIRequestErrorToJson(this);
}

@JsonSerializable()
class ProcessingError extends Response {
  final String message;

  ProcessingError({
    required this.message,
  });

  factory ProcessingError.fromJson(Map<String, dynamic> json) => _$ProcessingErrorFromJson(json);

  Map<String, dynamic> toJson() => _$ProcessingErrorToJson(this);
}

/// Extends [ProcessingError] so that apps written before this type existed,
/// which catch [ProcessingError], keep catching rejected cards.
@JsonSerializable()
class VeritransRequestError extends ProcessingError {
  final String status;
  final String code;

  VeritransRequestError({
    required this.status,
    required this.code,
    required String message,
  }) : super(message: message);

  factory VeritransRequestError.fromJson(Map<String, dynamic> json) => _$VeritransRequestErrorFromJson(json);

  Map<String, dynamic> toJson() => _$VeritransRequestErrorToJson(this);

  @override
  String toString() => this.toJson().toString();
}

@JsonSerializable()
class OAuthRequestError extends Response {
  final int statusCode;
  final OAuthError error;

  OAuthRequestError({
    required this.statusCode,
    required this.error,
  });

  factory OAuthRequestError.fromJson(Map<String, dynamic> json) => _$OAuthRequestErrorFromJson(json);

  Map<String, dynamic> toJson() => _$OAuthRequestErrorToJson(this);

  @override
  String toString() => this.toJson().toString();
}
