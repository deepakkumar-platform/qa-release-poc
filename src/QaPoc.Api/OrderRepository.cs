using Microsoft.Data.SqlClient;
using System.Data;

namespace QaPoc.Api;

public record Order(int Id, string CustomerName, decimal Subtotal, decimal Total, DateTime CreatedAt);

public class OrderRepository(string connectionString)
{
    public async Task<bool> PingAsync()
    {
        try
        {
            await using var c = new SqlConnection(connectionString);
            await c.OpenAsync();
            await using var cmd = new SqlCommand("SELECT 1", c);
            await cmd.ExecuteScalarAsync();
            return true;
        }
        catch { return false; }
    }

    public async Task<Order> CreateAsync(string customerName, decimal subtotal)
    {
        await using var c = new SqlConnection(connectionString);
        await c.OpenAsync();
        await using var cmd = new SqlCommand("dbo.usp_CreateOrder", c) { CommandType = CommandType.StoredProcedure };
        cmd.Parameters.AddWithValue("@CustomerName", customerName);
        cmd.Parameters.AddWithValue("@Subtotal", subtotal);
        await using var r = await cmd.ExecuteReaderAsync();
        await r.ReadAsync();
        return Map(r);
    }

    public async Task<Order?> GetAsync(int id)
    {
        await using var c = new SqlConnection(connectionString);
        await c.OpenAsync();
        await using var cmd = new SqlCommand("SELECT Id, CustomerName, Subtotal, Total, CreatedAt FROM dbo.Orders WHERE Id=@Id", c);
        cmd.Parameters.AddWithValue("@Id", id);
        await using var r = await cmd.ExecuteReaderAsync();
        return await r.ReadAsync() ? Map(r) : null;
    }

    public async Task<List<Order>> ListAsync()
    {
        await using var c = new SqlConnection(connectionString);
        await c.OpenAsync();
        await using var cmd = new SqlCommand("SELECT TOP 100 Id, CustomerName, Subtotal, Total, CreatedAt FROM dbo.Orders ORDER BY Id DESC", c);
        await using var r = await cmd.ExecuteReaderAsync();
        var list = new List<Order>();
        while (await r.ReadAsync()) list.Add(Map(r));
        return list;
    }

    private static Order Map(SqlDataReader r) =>
        new(r.GetInt32(0), r.GetString(1), r.GetDecimal(2), r.GetDecimal(3), r.GetDateTime(4));
}
