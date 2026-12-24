using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using TeaLedger.API.Data.Seeds;
using TeaLedger.API.Services;

namespace TeaLedger.API.Tests;

// Starts the API for endpoint tests without a database, a .env file
// or real secrets, so the tests also run in CI.
public class TestApiFactory : WebApplicationFactory<Program>
{
    static TestApiFactory()
    {
        // Program.cs reads these before the test host can change its
        // configuration, so they are given as environment variables.
        // Values that are already set (for example from .env) are kept.
        SetIfMissing(
            "JWT__Key",
            "tealedger-integration-tests-only-signing-key");
        SetIfMissing(
            "Cors__AllowedOrigins__0",
            "http://localhost");
    }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        // Anything other than Development skips the automatic migrations.
        builder.UseEnvironment("Testing");
        builder.ConfigureTestServices(services =>
        {
            RemoveHostedService<DatabaseSeedHostedService>(services);
            RemoveHostedService<RecoveryCleanupService>(services);
        });
    }

    private static void RemoveHostedService<TService>(
        IServiceCollection services)
    {
        var descriptor = services.SingleOrDefault(service =>
            service.ServiceType == typeof(IHostedService) &&
            service.ImplementationType == typeof(TService));

        if (descriptor is not null)
            services.Remove(descriptor);
    }

    private static void SetIfMissing(string name, string value)
    {
        if (string.IsNullOrWhiteSpace(
                Environment.GetEnvironmentVariable(name)))
        {
            Environment.SetEnvironmentVariable(name, value);
        }
    }
}
