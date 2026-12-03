import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';

/// Ephemeral TLS identity for one `startHost` call.
///
/// A fresh EC P-256 key and self-signed certificate are generated every time,
/// kept in memory only, and never written to disk. Trust is not established by
/// a CA: clients pin [fingerprint] (SHA-256 of the certificate DER), which the
/// host hands to them in the invite QR code. See ADR-0004.
class TlsIdentity {
  TlsIdentity._(this.securityContext, this.fingerprint);

  final SecurityContext securityContext;

  /// Lowercase hex SHA-256 of the DER-encoded certificate (64 chars).
  final String fingerprint;

  /// Validity is only a hint: clients pin by fingerprint and ignore the
  /// chain, so the window just keeps the certificate plausible.
  static const int _validityDays = 1;

  static TlsIdentity generate() {
    final pair = CryptoUtils.generateEcKeyPair(curve: 'prime256v1');
    final privateKey = pair.privateKey as ECPrivateKey;
    final publicKey = pair.publicKey as ECPublicKey;

    final csr = X509Utils.generateEccCsrPem(
      {'CN': 'partyplay-host'},
      privateKey,
      publicKey,
      san: const ['localhost'],
    );
    final certPem = X509Utils.generateSelfSignedCertificate(
      privateKey,
      csr,
      _validityDays,
      sans: const ['localhost'],
      serialNumber: (Random.secure().nextInt(1 << 30) + 1).toString(),
    );
    final keyPem = CryptoUtils.encodeEcPrivateKeyToPem(privateKey);

    final context = SecurityContext(withTrustedRoots: false)
      ..useCertificateChainBytes(utf8.encode(certPem))
      ..usePrivateKeyBytes(utf8.encode(keyPem));

    final der = _derFromPem(certPem);
    return TlsIdentity._(context, fingerprintOfDer(der));
  }

  /// Lowercase hex SHA-256 of certificate DER bytes.
  static String fingerprintOfDer(List<int> der) => sha256.convert(der).toString();

  /// Strips PEM armour and line endings (the generator emits CRLF) and decodes.
  static List<int> _derFromPem(String pem) {
    final body = pem
        .replaceAll(RegExp(r'-----[^-]+-----'), '')
        .replaceAll(RegExp(r'\s'), '');
    return base64.decode(body);
  }
}
