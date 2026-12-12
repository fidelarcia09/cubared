import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cubared/cuba_config.dart';

void main() {
  test('CubaRed palette matches the website identity', () {
    expect(cubaBlue, const Color(0xFF123B70));
    expect(cubaRed, const Color(0xFFD62839));
    expect(cubaPaper, const Color(0xFFF5F7FA));
  });
}
