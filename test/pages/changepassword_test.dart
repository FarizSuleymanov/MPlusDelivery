import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/pages/changepassword.dart';

void main() {
  String? v(String o, String n, [String? r]) =>
      ChangePassword.validate(o, n, r ?? n);

  test('requires all three fields', () {
    expect(v('', 'Abcdefg1'), 'Köhnə şifrə daxil etməlisiniz!');
    expect(ChangePassword.validate('old12345', '', ''), 'Yeni şifrə daxil etməlisiz!');
    expect(ChangePassword.validate('old12345', 'Abcdefg1', ''),
        'Yeni şifrə(təkrar) daxil etməlisiz!');
  });

  test('repeat must match', () {
    expect(ChangePassword.validate('old12345', 'Abcdefg1', 'Abcdefg2'),
        'Yeni şifrə və təkrarı bir-birilə uyğun deyil!');
  });

  test('policy: 8+ chars, a letter and a digit (incl. Azerbaijani letters)', () {
    expect(v('old12345', 'abc1234'), isNotNull); // 7 chars
    expect(v('old12345', 'abcdefgh'), isNotNull); // no digit
    expect(v('old12345', '12345678'), isNotNull); // no letter
    expect(v('old12345', 'Abcdefg1'), isNull);
    expect(v('old12345', 'şifrə1234'), isNull);
  });

  test('new must differ from old', () {
    expect(v('Abcdefg1', 'Abcdefg1'), 'Yeni şifrə köhnə şifrədən fərqli olmalıdır!');
  });
}
