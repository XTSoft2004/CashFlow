import 'dart:convert';
import 'dart:io';

import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const corpus = 'test/fixtures/pay_personal';
  final notices = (jsonDecode(
    File('$corpus/bank-notices.json').readAsStringSync(),
  ) as List<dynamic>).cast<Map<String, dynamic>>();
  group('Pay Personal pinned notification corpus', () {
    for (final (index, notice) in notices.indexed) {
      final sender = notice['sender'] as String;
      test('$index $sender', () {
        final result = BankNotificationParser.parse(
          packageOrSource: sender,
          title: notice['subject'] as String? ?? '',
          body: notice['text'] as String,
        );
        final expected = notice['expected'] as Map<String, dynamic>;
        if (expected['is_transaction'] == false ||
            index == notices.length - 1) {
          expect(result, isNull);
        } else {
          expect(result?.amount, expected['amount']);
          expect(
            result?.type,
            expected['transaction_type'] == 'credit'
                ? CashEntryType.income
                : CashEntryType.expense,
          );
        }
      });
    }
  });

  group('Pay Personal published EML corpus', () {
    for (final (name, amount, balance, reference) in [
      ('acb', 10000, 50000, '6259TESTREF00001'),
      ('cake', 5000, null, '490700001'),
    ]) {
      test(name, () {
        final mail = ImapEmailSyncService.parseRawMimeMessage(
          '1',
          File('$corpus/$name.eml').readAsStringSync(),
        );
        final transaction = BankEmailParser.parse(mail);
        expect(transaction?.amount, amount);
        expect(transaction?.type, CashEntryType.income);
        expect(transaction?.reference, reference);
        expect(transaction?.balance, balance);
        expect(mail.senderVerified, isFalse);
      });
    }
  });

  group('Independent public Vietnamese formats', () {
    const cases = [
      // https://apibox.io.vn/docs/vn-bank-notify/
      (
        'com.mbmobile',
        'TK 07xxx123|GD: +350,000VND 10/11/26 09:15 |SD: 2,350,000VND|ND: DH777 chuyen khoan',
        350000,
        CashEntryType.income,
      ),
      // https://github.com/sinhsac/auto-payment/blob/67e394a7b261e316834e3147845d84c127b3f9b4/tests/auto-payment.test.ts
      (
        'com.VCB',
        'SD TK xxxx6789 +150,000VND luc 27/11/2026. ND: chuyen khoan AP849201',
        150000,
        CashEntryType.income,
      ),
      (
        'com.mbmobile',
        'TK 888888 | GD: +1.290.000 VND | ND: AP555111 thanh toan',
        1290000,
        CashEntryType.income,
      ),
      (
        'com.VCB',
        'SD TK xxxx6789 -150,000VND luc 27/11/2026. ND: AP849201',
        150000,
        CashEntryType.expense,
      ),
      // Format adapted from https://thu4n.dev/posts/ensure/ (CC BY 4.0).
      (
        'com.mbmobile',
        '22/09/26;19:55\nTK: xxxx1234\nPS: -65.000VND\nSD: 800.000VND\nSD KHA DUNG: 800.000VND\nND: CUA HANG DEMO\nSO GD: 123x',
        65000,
        CashEntryType.expense,
      ),
    ];
    for (final (index, sample) in cases.indexed) {
      final (pkg, text, amount, type) = sample;
      test('$index $pkg $type', () {
        final transaction = BankNotificationParser.parse(
          packageOrSource: pkg,
          title: '',
          body: text,
          requireKnownPackage: true,
        );
        expect(transaction?.amount, amount);
        expect(transaction?.type, type);
        if (index == 0) {
          expect(
            transaction?.transactionTime,
            DateTime.parse('2026-11-10T09:15:00+07:00').toLocal(),
          );
        }
        if (index == 4) {
          expect(
            transaction?.transactionTime,
            DateTime.parse('2026-09-22T19:55:00+07:00').toLocal(),
          );
        }
      });
    }
  });

  group('Bank-specific Pay Personal parser examples', () {
    // Adapted from test/parser.test.ts at the pinned revision in fixtures/pay_personal.
    const examples = [
      (
        'com.vnpay.Agribank3g',
        'Agribank: 21:00 26/11/2026 Tài khoản xxxxxx6789: -20,000VND. Nội dung giao dịch: chuyen tien. Số dư cuối: 56,056VND',
        20000,
        CashEntryType.expense,
        56056,
      ),
      (
        'com.tpb.mb.gprsandroid',
        '(TPBank): 26/11/26;21:00TK: xxxx4567890PS:+20.000VNDSD: 83.049VNDSD KHA DUNG: 83.049VNDND: chuyen tienSO GD: 667ITC1260000011',
        20000,
        CashEntryType.income,
        83049,
      ),
      (
        'com.vietinbank.ipay',
        'Tin biến động số dư\nThời gian: 01/12/2026 09:00\nTài khoản: xxxx3456\nGiao dịch: +100,000 VND\nSố dư hiện tại: 1,500,000 VND',
        100000,
        CashEntryType.income,
        1500000,
      ),
      (
        'com.VCB',
        'Số dư TK VCB xxxx3456 +150,000 VND lu\u0301c 01-12-2026 09:05:00. Sô\u0301 dư 2,500,000 VND. Ref 9900VCBDEMO01',
        150000,
        CashEntryType.income,
        2500000,
      ),
      (
        'com.mservice.momotransfer',
        'Bạn vừa nhận được 284.416đ từ NGUYEN VAN A. Lời nhắn: thanh toan hoa don thang nay',
        284416,
        CashEntryType.income,
        null,
      ),
      (
        'com.mservice.momotransfer',
        'Thanh toán thành công 284.416đ cho Hóa đơn điện',
        284416,
        CashEntryType.expense,
        null,
      ),
      (
        'xyz.be.cake',
        'Bạn vừa nhận được 75.000 ₫. Nội dung: thanh toan',
        75000,
        CashEntryType.income,
        null,
      ),
      (
        'xyz.be.cake',
        'Số dư tài khoản Quỹ chi tiêu vừa giảm 20.000 . Nội dung: chuyển tiền tới VPBank.',
        20000,
        CashEntryType.expense,
        null,
      ),
      (
        'mobile.acb.com.vn',
        'ACB: TK 10203040(VND) - 150,000 luc 09:15 03/12/2026. So du 15,100,000. GD: CHUYEN KHOAN +999,000 VND',
        150000,
        CashEntryType.expense,
        15100000,
      ),
      (
        'io.timo.vn',
        'Tài khoản Spend Account vừa tăng 125.000 VND vào 17/09/2026 07:30. Số dư hiện tại: 525.000 VND.',
        125000,
        CashEntryType.income,
        525000,
      ),
    ];
    for (final (index, example) in examples.indexed) {
      final (pkg, message, amount, direction, balance) = example;
      test('$index $pkg', () {
        final result = BankNotificationParser.parse(
          packageOrSource: pkg,
          title: '',
          body: message,
          requireKnownPackage: true,
        );
        expect(result?.amount, amount);
        expect(result?.type, direction);
        expect(result?.balance, balance);
        if (index == 3) {
          expect(
            result?.transactionTime,
            DateTime.parse('2026-12-01T09:05:00+07:00').toLocal(),
          );
        }
      });
    }
    final reminders = [
      'Hóa đơn đã đến kỳ thanh toán. Hóa đơn tháng này là 284.416đ.',
      'Hoa don dien thang 12 cua ban la 350.000d. Han thanh toan 15/12/2026',
      'NGUYEN VAN A gửi yêu cầu chuyển tiền 150.000đ cho bạn',
      'MoMo: Tặng bạn thẻ quà 50.000đ khi thanh toán hóa đơn điện',
      'MoMo: Giao dịch thanh toán 284.416đ thất bại do không đủ số dư',
    ];
    for (final (index, reminder) in reminders.indexed) {
      test('ignores MoMo reminder $index', () {
        expect(
          BankNotificationParser.parse(
            packageOrSource: 'com.mservice.momotransfer',
            title: '',
            body: reminder,
          ),
          isNull,
        );
      });
    }
  });

  group('Additional documented Vietnamese alert layouts', () {
    test('BIDV transaction amount is distinct from its available balance', () {
      // Public illustration: https://pakn.dcs.vn/upload/2006974/20261123/LOI_5a123.pdf#page=1
      // Layout adapted with synthetic amounts and no account or counterparty data.
      final transaction = BankNotificationParser.parse(
        packageOrSource: 'com.vnpay.bidv',
        title: 'Thông báo biến động số dư',
        body: 'Số tiền GD: -230,000 VND\nSố dư khả dụng: 450,000 VND',
        requireKnownPackage: true,
      );
      expect(transaction?.amount, 230000);
      expect(transaction?.type, CashEntryType.expense);
      expect(transaction?.balance, 450000);
    });

    test('recognizes both current Techcombank Android packages', () {
      // Package IDs confirmed against the retail and business Google Play listings.
      // The signed Business layout is adapted from https://mwm.ai/apps/techcombank-business/1587324285.
      for (final (pkg, body) in [
        ('vn.com.techcombank.bb.app', 'TK +15.000đ'),
        ('vn.com.techcombank.bb.corp.app', 'Account +15,000 VND'),
      ]) {
        final transaction = BankNotificationParser.parse(
          packageOrSource: pkg,
          title: 'Techcombank',
          body: body,
          requireKnownPackage: true,
        );
        expect(transaction?.bankName, 'Techcombank');
        expect(transaction?.amount, 15000);
        expect(transaction?.type, CashEntryType.income);
      }
    });

    test('detects a balance-change hint without inventing a ledger entry', () {
      const title = 'Techcombank Business';
      const body = 'Có thay đổi số dư trên TK';
      expect(
        BankNotificationParser.isAmountlessBalanceAlert(title, body),
        isTrue,
      );
      expect(
        BankNotificationParser.parse(
          packageOrSource: 'vn.com.techcombank.bb.app',
          title: title,
          body: body,
          requireKnownPackage: true,
        ),
        isNull,
      );
      expect(
        BankNotificationParser.isAmountlessBalanceAlert(
          'Thông báo',
          'Mã OTP để xem biến động số dư',
        ),
        isFalse,
      );
    });

    test(
      'decodes a large HTML bank email before parsing its transaction',
      () async {
        final htmlComment = List.filled(70 * 1024, 'x').join();
        final bytes = utf8.encode(
          'From: test@bidv.com.vn\r\nSubject: Biến động số dư\r\n'
          'Content-Type: text/html; charset=utf-8\r\n\r\n'
          '<!--$htmlComment--><p>Số tiền GD: +17.000 VND</p>',
        );
        final mail = await ImapEmailSyncService.decodeIncomingMime(
          '3:412',
          bytes,
        );
        expect(mail.isPlainText, isTrue);
        expect(BankEmailParser.parse(mail)?.amount, 17000);
      },
    );
  });

  group('Local regression scenarios', () {
    test('chooses the deposit over the earlier balance, fee and narrative', () {
      final result = BankNotificationParser.parse(
        packageOrSource: 'com.VCB',
        title: 'Biến động',
        body: 'Số dư 1.250.000 VND. Ghi có +100.000 VND. Phí 0 VND. ND: thanh toán đơn hàng',
      );
      expect(result?.amount, 100000);
      expect(result?.type, CashEntryType.income);
      expect(result?.balance, 1250000);
    });

    test('rejects balance-only alerts and ambiguous double amounts', () {
      for (final text in [
        'Số dư khả dụng 1.250.000 VND',
        'TK ghi có +125.000 VND và +8.000 VND',
        'TK ghi có +12.34 VND',
      ]) {
        expect(
          BankNotificationParser.parse(
            packageOrSource: 'com.VCB',
            title: '',
            body: text,
          ),
          isNull,
        );
      }
    });

    test('uses aligned domain, decodes single-part base64, and preserves mailbox receipt time', () {
      final receivedAt = DateTime(2026, 12, 12);
      final encoded = base64.encode(utf8.encode('TK ghi có +80.000 VNĐ'));
      final mail = ImapEmailSyncService.parseRawMimeMessage(
        '32:12',
        'From: Timo <notice@timo.vn>\r\nSubject: Biến động\r\n'
            'Authentication-Results: mx.google.com; dmarc=pass header.from=timo.vn\r\n'
            'Date: Wed, 16 Sep 2026 20:50:34 +0700\r\n'
            'Content-Type: text/plain; charset=utf-8\r\n'
            'Content-Transfer-Encoding: base64\r\n\r\n$encoded',
        fallbackReceivedAt: receivedAt,
        gmailMailbox: true,
      );
      expect(mail.senderVerified, isTrue);
      expect(mail.receivedAt, receivedAt);
      expect(BankEmailParser.parse(mail)?.amount, 80000);
      expect(
        BankEmailParser.bankForSender('Timo <notice@timo.vn.example.org>'),
        isNull,
      );
      expect(
        BankEmailParser.bankForSender('Timo <notice@example.org>'),
        isNull,
      );
    });

    test('reads a nested multipart message with quoted printable content', () {
      final mail = ImapEmailSyncService.parseRawMimeMessage(
        '32:13',
        'From: MoMo <notice@momo.vn>\r\nSubject: Thông báo\r\n'
            'Content-Type: multipart/mixed;\r\n boundary="outer"\r\n\r\n'
            '--outer\r\nContent-Type: multipart/alternative; boundary=inner\r\n\r\n'
            '--inner\r\nContent-Type: text/plain; charset=utf-8\r\n'
            'Content-Transfer-Encoding: quoted-printable\r\n\r\n'
            'TK ghi c=C3=B3 +80.000 VN=C4=90\r\n--inner--\r\n--outer--\r\n',
      );
      expect(BankEmailParser.parse(mail)?.amount, 80000);
    });
  });
}
