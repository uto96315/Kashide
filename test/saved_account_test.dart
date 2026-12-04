import 'package:flutter_test/flutter_test.dart';
import 'package:str_gram_beta/auth/saved_account.dart';

void main() {
  test('SavedAccount round-trip json', () {
    const account = SavedAccount(
      uid: 'u1',
      email: 'a@b.c',
      password: 'secret',
      displayName: 'ゆうと',
      iconUrl: 'https://example.com/icon.png',
    );
    final restored = SavedAccount.fromJson(account.toJson());
    expect(restored, isNotNull);
    expect(restored!.uid, account.uid);
    expect(restored.label, 'ゆうと');
    expect(restored.canQuickSwitch, isTrue);
  });

  test('label falls back to email', () {
    const account = SavedAccount(uid: 'u1', email: 'a@b.c', password: 'x');
    expect(account.label, 'a@b.c');
  });

  test('legacy anonymous accounts cannot quick switch without a secret', () {
    const account = SavedAccount(
      uid: 'u1',
      email: 'anonymous+u1@accounts.kashide.app',
      password: '',
    );
    expect(account.canQuickSwitch, isFalse);
  });

  test(
    'anonymous switch secret survives serialization and enables quick switch',
    () {
      final account = SavedAccount(
        uid: 'u1',
        email: 'anonymous+u1@accounts.kashide.app',
        password: '',
        switchSecret: List.filled(43, 'a').join(),
      );
      final restored = SavedAccount.fromJson(account.toJson());
      expect(restored?.switchSecret, account.switchSecret);
      expect(restored?.canQuickSwitch, isTrue);
    },
  );
}
