import 'package:flutter_test/flutter_test.dart';
import 'package:cubared/main.dart';

void main() {
  test('CubaRed brand palette stays aligned with the website', () {
    expect(cubaBlue, const Color(0xFF123B70));
    expect(cubaRed, const Color(0xFFD62839));
    expect(cubaPaper, const Color(0xFFF5F7FA));
  });
}
