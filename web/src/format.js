// Small UI helpers; covered by Jest.
function formatCurrency(n) {
  if (typeof n !== 'number' || Number.isNaN(n)) throw new TypeError('amount must be a number');
  return '$' + n.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}
function discountLabel(rate) {
  return rate > 0 ? `${Math.round(rate * 100)}% off` : 'No discount';
}
module.exports = { formatCurrency, discountLabel };
