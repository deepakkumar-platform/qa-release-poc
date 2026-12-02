using QaPoc.Api;

var builder = WebApplication.CreateBuilder(args);
var cs = builder.Configuration.GetConnectionString("Default")
         ?? "Server=localhost,1433;Database=QaPoc;User Id=sa;Password=Your_strong_Passw0rd;TrustServerCertificate=True";
builder.Services.AddSingleton(new OrderRepository(cs));
var app = builder.Build();

app.MapGet("/", () => "QaPoc API is running (KAN-1)");

app.MapGet("/health", async (OrderRepository repo) =>
{
    var db = await repo.PingAsync();
    return db
        ? Results.Ok(new { status = "Healthy", db = "up" })
        : Results.Json(new { status = "Unhealthy", db = "down" }, statusCode: 503);
});

app.MapGet("/api/version", () => new
{
    version = Environment.GetEnvironmentVariable("APP_VERSION") ?? "dev",
    commit = Environment.GetEnvironmentVariable("APP_COMMIT") ?? "local"
});

app.MapGet("/api/quote", (decimal? subtotal) =>
{
    if (subtotal is null or < 0) return Results.BadRequest(new { error = "subtotal must be >= 0" });
    return Results.Ok(new { subtotal, discountRate = PricingCalculator.DiscountRate(subtotal.Value), total = PricingCalculator.Total(subtotal.Value) });
});

app.MapGet("/api/orders", async (OrderRepository repo) => await repo.ListAsync());

app.MapGet("/api/orders/{id:int}", async (int id, OrderRepository repo) =>
    await repo.GetAsync(id) is { } o ? Results.Ok(o) : Results.NotFound());

app.MapPost("/api/orders", async (CreateOrder body, OrderRepository repo) =>
{
    if (string.IsNullOrWhiteSpace(body.CustomerName) || body.Subtotal < 0)
        return Results.BadRequest(new { error = "customerName required and subtotal >= 0" });
    var o = await repo.CreateAsync(body.CustomerName, body.Subtotal);
    return Results.Created($"/api/orders/{o.Id}", o);
});

app.Run();

public record CreateOrder(string CustomerName, decimal Subtotal);

// Live demo change (KAN-1)
