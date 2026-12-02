const { formatCurrency, discountLabel } = require('../src/format');
describe('formatCurrency', () => {
  test('formats with 2 decimals', () => expect(formatCurrency(5)).toBe('$5.00'));
  test('adds thousands separators', () => expect(formatCurrency(1234567.5)).toBe('$1,234,567.50'));
  test('rejects non numbers', () => expect(() => formatCurrency('x')).toThrow(TypeError));
});
describe('discountLabel', () => {
  test('no discount', () => expect(discountLabel(0)).toBe('No discount'));
  test('percent label', () => expect(discountLabel(0.05)).toBe('5% off'));
});
