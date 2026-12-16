import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:playmus_backend/services/email_service.dart';
import 'package:test/test.dart';

void main() {
  group('EmailService', () {
    test('env configuration produces smtp server and sends message through injected sender', () async {
      Message? capturedMessage;
      SmtpServer? capturedServer;
      final service = EmailService(
        environment: {
          'PLAYMUS_SMTP_HOST': 'smtp.test',
          'PLAYMUS_SMTP_USER': 'mailer@test.dev',
          'PLAYMUS_SMTP_PASS': 'secret',
          'PLAYMUS_SMTP_PORT': '2525',
          'PLAYMUS_MAIL_FROM': 'no-reply@test.dev',
          'PLAYMUS_MAIL_NAME': 'PlayMus QA',
        },
        mailSender: (message, server) async {
          capturedMessage = message;
          capturedServer = server;
        },
      );

      await service.sendNewPassword(to: 'target@test.dev', password: 'Abc123!!');

      expect(capturedServer, isNotNull);
      expect(capturedServer!.host, 'smtp.test');
      expect(capturedServer!.port, 2525);
      expect(capturedMessage, isNotNull);
      expect(capturedMessage!.recipients.single, 'target@test.dev');
      expect(capturedMessage!.from.toString(), contains('PlayMus QA'));
      expect(capturedMessage!.text, contains('Abc123!!'));
    });

    test('falls back to stderr when smtp is not configured', () async {
      final service = EmailService(environment: const {});
      await expectLater(
        service.sendNewPassword(to: 'ghost@test.dev', password: 'Temp123!'),
        completes,
      );
    });

    test('bubble up mailer exceptions from the injected sender', () async {
      final service = EmailService(
        environment: {
          'PLAYMUS_SMTP_HOST': 'smtp.test',
          'PLAYMUS_SMTP_USER': 'mailer@test.dev',
          'PLAYMUS_SMTP_PASS': 'secret',
        },
        mailSender: (message, server) async {
          throw _FakeMailerException('smtp_failed');
        },
      );

      await expectLater(
        service.sendNewPassword(to: 'target@test.dev', password: 'Boom123!'),
        throwsA(isA<MailerException>()),
      );
    });
  });
}

class _FakeMailerException extends MailerException {
  _FakeMailerException(super.message);
}
