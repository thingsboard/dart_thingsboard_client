// Copyright © 2021-2026 ThingsBoard, Inc.
//
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

export '_thingsboard_error_handler.dart'
    if (dart.library.io) '_thingsboard_error_handler_io.dart'
    if (dart.library.html) '_thingsboard_error_handler_html.dart';

enum ThingsBoardErrorCode {
  general(2),
  authentication(10),
  jwtTokenExpired(11),
  credentialsExpired(15),
  permissionDenied(20),
  invalidArguments(30),
  badRequestParams(31),
  itemNotFound(32),
  tooManyRequests(33),
  tooManyUpdates(34),
  versionConflict(35),
  subscriptionViolation(40),
  entitiesLimitExceeded(41),
  passwordViolation(45),
  database(46),
  setupIncomplete(47);

  const ThingsBoardErrorCode(this.value);
  final int value;
  static ThingsBoardErrorCode fromInt(int value) =>
      ThingsBoardErrorCode.values.firstWhere(
        (e) => e.value == value,
        orElse: () => ThingsBoardErrorCode.general,
      );
}

class ThingsboardError implements Exception {
  bool? refreshTokenPending;
  String? message;
  ThingsBoardErrorCode? errorCode;
  int? status;
  dynamic error;

  ThingsboardError({
    this.message,
    this.errorCode,
    this.status,
    this.refreshTokenPending,
    this.error,
  });

  ThingsboardError.fromJson(Map<String, dynamic> json)
    : message = ThingsboardError.parseMessage(json),
      status = json['status'],
      errorCode = json['errorCode'] != null
          ? ThingsBoardErrorCode.fromInt(json['errorCode'])
          : null;

  /// Whether the server rejected the request's credentials (HTTP 401).
  ///
  /// Also true for the error codes the server pairs with a 401, so an error
  /// that lost its status is still recognised.
  bool get isUnauthorized =>
      status == 401 ||
      errorCode == ThingsBoardErrorCode.authentication ||
      errorCode == ThingsBoardErrorCode.jwtTokenExpired;

  static String parseMessage(Map<String, dynamic> json) {
    String? message = json['message'];
    if (message == null) {
      if (json['error'] != null) {
        if (json['path'] != null) {
          message = "Path '${json['path']}': ${json['error']}";
        } else {
          message = json['error'];
        }
      } else {
        message = "Unknown error";
      }
    }
    return message!;
  }

  StackTrace? _stackTrace;

  set stackTrace(StackTrace? stack) => _stackTrace = stack;

  StackTrace? getStackTrace() => _stackTrace;

  @override
  String toString() {
    var msg =
        'ThingsboardError: message: [$message], errorCode: $errorCode, status: $status';
    if (_stackTrace != null) {
      msg += '\n$_stackTrace';
    }
    return msg;
  }
}

/// Thrown by [ThingsboardClient] when the user's session is loaded (login,
/// two-factor verification, `init()`, `setUserFromJwtToken(..., true)`) and
/// the server reports a version older than [minVersion], the oldest
/// ThingsBoard version this client supports.
class UnsupportedServerVersionError extends ThingsboardError {
  UnsupportedServerVersionError(this.serverVersion, this.minVersion)
    : super(
        message:
            'ThingsBoard server version $serverVersion is below the minimum '
            'supported version $minVersion.',
        errorCode: ThingsBoardErrorCode.general,
      );

  final String serverVersion;
  final String minVersion;
}

/// A request that got no answer from the server: the connection could not be
/// made or timed out while connecting, or the socket failed while the request
/// was under way. A receive or send timeout is not a [ConnectionFailedError].
///
/// Its [message] is `Unable to connect`, it has no [status], and [error] is
/// the failed `DioException`.
class ConnectionFailedError extends ThingsboardError {
  ConnectionFailedError({super.error})
    : super(
        message: 'Unable to connect',
        errorCode: ThingsBoardErrorCode.general,
      );
}

/// A request that needs the user's JWT token while the client has none and no
/// token refresh is under way, typically because no user is signed in. The
/// request is not sent.
///
/// Its [message] is `Unauthorized!` and it has no [status] or [errorCode], so
/// [isUnauthorized] is false: the server did not reject anything.
class MissingTokenError extends ThingsboardError {
  MissingTokenError() : super(message: 'Unauthorized!');
}
