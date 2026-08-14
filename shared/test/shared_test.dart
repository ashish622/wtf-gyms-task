import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('UserModel props and roles test', () {
    const user = UserModel(
      id: 'usr_1',
      role: 'member',
      name: 'Test Member',
      email: 'test@example.com',
    );
    expect(user.isMember, isTrue);
    expect(user.isTrainer, isFalse);
  });
}
