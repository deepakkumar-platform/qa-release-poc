namespace QaPoc.Api;

/// <summary>
/// Order discount rules. These mirror dbo.fn_DiscountRate in the database project,
/// so the same rule is covered by NUnit (here) and by tSQLt (in SQL Server).
/// </summary>
public static class PricingCalculator
{
    public static decimal DiscountRate(decimal subtotal)
    {
        if (subtotal < 0) throw new ArgumentOutOfRangeException(nameof(subtotal), "Subtotal cannot be negative.");
        if (subtotal >= 500m) return 0.10m;
        if (subtotal >= 100m) return 0.05m;
        return 0m;
    }

    public static decimal Total(decimal subtotal) =>
        Math.Round(subtotal * (1 - DiscountRate(subtotal)), 2, MidpointRounding.AwayFromZero);
}
