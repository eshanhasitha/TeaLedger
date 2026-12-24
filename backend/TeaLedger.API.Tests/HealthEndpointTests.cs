
using System.Net;
using Xunit;

namespace TeaLedger.API.Tests;

public sealed class HealthEndpointTests
    : IClassFixture<TestApiFactory>
{
    private readonly HttpClient _client;

    public HealthEndpointTests(
        TestApiFactory factory)
    {
        _client = factory.CreateClient();
    }

    [Fact]
    public async Task HealthEndpoint_ReturnsSuccess()
    {
        var response = await _client.GetAsync("/api/health");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task FarmerProfile_WithoutToken_ReturnsUnauthorized()
    {
        var response =
            await _client.GetAsync("/api/farmer/profile");

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }
}
