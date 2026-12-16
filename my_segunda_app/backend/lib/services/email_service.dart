import 'dart:io';

import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

typedef MailSender = Future<void> Function(Message message, SmtpServer server);

class EmailService {
  final SmtpServer? _server;
  final String? _fromAddress;
  final String _fromName;
  final MailSender _mailSender;

  EmailService({
    Map<String, String>? environment,
    MailSender? mailSender,
  }) : this._(environment ?? Platform.environment, mailSender ?? send);

  EmailService._(Map<String, String> env, MailSender sender)
      : _mailSender = sender,
        _fromAddress = env['PLAYMUS_MAIL_FROM'] ?? env['PLAYMUS_SMTP_USER'],
        _fromName = env['PLAYMUS_MAIL_NAME'] ?? 'PlayMus',
        _server = _buildServer(env);

  static SmtpServer? _buildServer(Map<String, String> env) {
    final host = env['PLAYMUS_SMTP_HOST'];
    final user = env['PLAYMUS_SMTP_USER'];
    final pass = env['PLAYMUS_SMTP_PASS'];
    if (host == null || user == null || pass == null) {
      return null;
    }
    final port = int.tryParse(env['PLAYMUS_SMTP_PORT'] ?? '');
    final useSsl = (env['PLAYMUS_SMTP_SSL'] ?? 'false').toLowerCase() == 'true';
    final allowBadCerts =
        (env['PLAYMUS_SMTP_ALLOW_BAD_CERTS'] ?? 'false').toLowerCase() ==
            'true';
    return SmtpServer(
      host,
      port: port ?? (useSsl ? 465 : 587),
      username: user,
      password: pass,
      ssl: useSsl,
      ignoreBadCertificate: allowBadCerts,
    );
  }

  Future<void> sendNewPassword(
      {required String to, required String password}) async {
    if (_server == null || _fromAddress == null) {
      stderr.writeln(
          'EmailService: SMTP no configurado. Nueva contrasena para $to: $password');
      return;
    }
    final buffer = StringBuffer()
      ..writeln('Hola,')
      ..writeln()
      ..writeln(
          'Hemos generado una nueva contrasena para tu cuenta PlayMus, tal y como solicitaste.')
      ..writeln()
      ..writeln('Contrasena nueva:')
      ..writeln(password)
      ..writeln()
      ..writeln('Confirmacion:')
      ..writeln(password)
      ..writeln()
      ..writeln(
          'Te recomendamos iniciar sesion y cambiarla desde la aplicacion en cuanto sea posible.')
      ..writeln()
      ..writeln('Equipo PlayMus');

    final message = Message()
      ..from = Address(_fromAddress!, _fromName)
      ..recipients.add(to)
      ..subject = 'PlayMus - Nueva contrasena'
      ..text = buffer.toString();
    try {
      await _mailSender(message, _server!);
    } on MailerException catch (e) {
      stderr.writeln('EmailService: error enviando correo a $to -> $e');
      rethrow;
    }
  }
}
