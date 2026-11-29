import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  const engine = FrequencyEngine();
  ExpenseSample item(
    int day, {
    int amount = 100,
    String code = 'UZS',
    String title = 'Internet',
  }) => ExpenseSample(title, code, amount, DateTime.utc(2026, 1, day));
  test('frequency requires three distinct recorded days', () {
    expect(engine.detect([item(1), item(8)]), isEmpty);
    expect(engine.detect([item(1), item(1), item(8)]), isEmpty);
    expect(engine.detect([item(1), item(8), item(15)]).single.intervalDays, 7);
  });
  test('unequal amounts or currencies never form a false recurring group', () {
    expect(engine.detect([item(1), item(8, amount: 200), item(15)]), isEmpty);
    expect(engine.detect([item(1), item(8, code: 'USD'), item(15)]), isEmpty);
  });
  test('irregular gaps do not qualify', () {
    expect(engine.detect([item(1), item(8), item(28)]), isEmpty);
  });
  test('monthly month-end variation is explained by the median interval', () {
    final result = engine.detect([
      ExpenseSample('Rent', 'USD', 10000, DateTime(2026, 1, 31)),
      ExpenseSample('Rent', 'USD', 10000, DateTime(2026, 2, 28)),
      ExpenseSample('Rent', 'USD', 10000, DateTime(2026, 3, 31)),
    ]);
    expect(result.single.count, 3);
    expect(result.single.intervalDays, 31);
  });
  test('currency precision and monetary bounds survive frequency analysis', () {
    final result = engine.detect([
      for (final day in [1, 8, 15])
        ExpenseSample(
          'Token',
          'TOK',
          1000,
          DateTime(2026, 1, day),
          decimals: 6,
        ),
    ]);
    expect(result.single.decimals, 6);
    expect(
      () => engine.detect([item(1, amount: maxMinor + 1)]),
      throwsRangeError,
    );
  });
}
