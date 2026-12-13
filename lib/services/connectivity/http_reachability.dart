import 'dart:async';
import 'dart:io';

import 'package:snap_circuit/services/connectivity/internet_reachability.dart';

/// Checks reachability with the standard "204 No Content" probes that
/// operating systems use (D-067). The request carries no identifiers,
/// cookies or user agent, and any answer other than 204 (for example a
/// captive-portal page) counts as no internet. Endpoints are tried in
/// order until one answers.
final class HttpReachability implements InternetReachability {
  HttpReachability({List<Uri>? endpoints})
    : endpoints = endpoints ?? defaultEndpoints;

  static final List<Uri> defaultEndpoints = [
    Uri.https('www.gstatic.com', '/generate_204'),
    Uri.https('cp.cloudflare.com', '/generate_204'),
  ];

  final List<Uri> endpoints;

  @override
  Future<bool> isReachable(Duration timeout) async {
    for (final uri in endpoints) {
      if (await _probe(uri, timeout)) return true;
    }
    return false;
  }

  Future<bool> _probe(Uri uri, Duration timeout) async {
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = null;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      request
        ..followRedirects = false
        ..persistentConnection = false;
      final response = await request.close().timeout(timeout);
      await response.drain<void>().timeout(timeout);
      return response.statusCode == HttpStatus.noContent;
    } on SocketException {
      return false;
    } on HttpException {
      return false;
    } on TimeoutException {
      return false;
    } on HandshakeException {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
