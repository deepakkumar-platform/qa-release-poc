using NUnit.Framework;
using QaPoc.Api;

namespace QaPoc.Api.Tests;

public class PricingCalculatorTests
{
    [TestCase(0, 0.00)]
    [TestCase(99.99, 0.00)]
    [TestCase(100, 0.05)]
    [TestCase(499.99, 0.05)]
    [TestCase(500, 0.10)]
    [TestCase(1000, 0.10)]
    public void DiscountRate_follows_tiers(double subtotal, double expected) =>
        Assert.That(PricingCalculator.DiscountRate((decimal)subtotal), Is.EqualTo((decimal)expected));

    [TestCase(50, 50.00)]
    [TestCase(100, 95.00)]
    [TestCase(600, 540.00)]
    public void Total_applies_discount(double subtotal, double expected) =>
        Assert.That(PricingCalculator.Total((decimal)subtotal), Is.EqualTo((decimal)expected));

    [Test]
    public void Negative_subtotal_is_rejected() =>
        Assert.Throws<ArgumentOutOfRangeException>(() => PricingCalculator.DiscountRate(-1));
}
