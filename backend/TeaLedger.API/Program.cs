using System.Globalization;
using System.IdentityModel.Tokens.Jwt;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.OpenApi;
using System.IdentityModel.Tokens.Jwt;
using TeaLedger.API.Authorization;
using TeaLedger.API.Configuration;
using TeaLedger.API.Data;
using TeaLedger.API.Data.Seeds;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Services;
using Serilog;
using TeaLedger.API.Middleware;
using TeaLedger.API.Repositories;
ApplicationConfiguration.LoadEnvironmentFile();
var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSerilog((services, loggerConfiguration) =>
    loggerConfiguration
        .ReadFrom.Configuration(builder.Configuration)
        .ReadFrom.Services(services)
        .Enrich.FromLogContext());

var jwtSecret =
    Environment.GetEnvironmentVariable("JWT__Secret") ??
    Environment.GetEnvironmentVariable("JWT__Key");
if (!string.IsNullOrWhiteSpace(jwtSecret))
{
    builder.Configuration["Jwt:Key"] = jwtSecret;
}

builder.Configuration["Jwt:Issuer"] ??= "TeaLedger.API";
builder.Configuration["Jwt:Audience"] ??= "TeaLedger.Client";
builder.Configuration["Jwt:ExpiresInMinutes"] ??= "60";

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();

builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc(
        "v1",
        new OpenApiInfo
        {
            Title = "TeaLedger API",
            Version = "v1"
        });

    options.AddSecurityDefinition(
        "Bearer",
        new OpenApiSecurityScheme
        {
            Name = "Authorization",
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT",
            In = ParameterLocation.Header,
            Description =
                "Paste the access token returned by the login endpoint. Do not include the 'Bearer ' prefix."
        });

    options.AddSecurityRequirement(
        _ => new OpenApiSecurityRequirement
        {
            {
                    new OpenApiSecuritySchemeReference(
                        "Bearer",
                        null),
                new List<string>()
            }
        });
});

builder.Services.AddDbContext<ApplicationDbContext>(
    options =>
        options.UseNpgsql(
            builder.Configuration.GetConnectionString(
                "DefaultConnection")));

var jwtSettings = ApplicationConfiguration.BindJwtSettings(builder.Configuration);
builder.Services.AddSingleton(jwtSettings);
builder.Services
    .AddAuthentication(
        options =>
        {
            options.DefaultAuthenticateScheme =
                JwtBearerDefaults.AuthenticationScheme;

            options.DefaultChallengeScheme =
                JwtBearerDefaults.AuthenticationScheme;
        })
    .AddJwtBearer(
        options =>
        {
            options.MapInboundClaims = false;

            options.SaveToken = false;

            options.RequireHttpsMetadata =
                !builder.Environment.IsDevelopment();

            options.TokenValidationParameters =
                ApplicationConfiguration.CreateTokenValidationParameters(
                    jwtSettings);
            options.Events = new JwtBearerEvents
            {
                OnTokenValidated = async context =>
                {
                    var principal = context.Principal;

                    var subject = principal?
                        .FindFirst(JwtRegisteredClaimNames.Sub)?
                        .Value;

                    var stamp = principal?
                        .FindFirst("security_stamp")?
                        .Value;

                    if (!Guid.TryParse(subject, out var userId) ||
                        !Guid.TryParse(stamp, out var securityStamp))
                    {
                        context.Fail("Invalid authentication session.");
                        return;
                    }

                    var db = context.HttpContext.RequestServices
                        .GetRequiredService<ApplicationDbContext>();

                    var valid = await db.Users
                        .AsNoTracking()
                        .AnyAsync(
                            x => x.Id == userId &&
                                x.IsActive &&
                                x.SecurityStamp == securityStamp,
                            context.HttpContext.RequestAborted);

                    if (!valid)
                    {
                        context.Fail("Authentication session expired.");
                    }
                }
            };

        });

builder.Services.AddAuthorization(AuthorizationPolicies.Configure);

var authenticatedPermitLimit =
    builder.Configuration.GetValue("RateLimiting:AuthenticatedRequestsPerMinute", 120);
var anonymousPermitLimit =
    builder.Configuration.GetValue("RateLimiting:AnonymousRequestsPerMinute", 30);
var concurrentPermitLimit =
    builder.Configuration.GetValue("RateLimiting:MaxConcurrentRequests", 64);

if (authenticatedPermitLimit <= 0 || anonymousPermitLimit <= 0 || concurrentPermitLimit <= 0)
{
    throw new InvalidOperationException("Rate limiting settings must be positive.");
}

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.GlobalLimiter = PartitionedRateLimiter.CreateChained(
        PartitionedRateLimiter.Create<HttpContext, string>(_ =>
            RateLimitPartition.GetConcurrencyLimiter("api", _ =>
                new ConcurrencyLimiterOptions
                {
                    PermitLimit = concurrentPermitLimit,
                    QueueLimit = 0
                })),
        PartitionedRateLimiter.Create<HttpContext, string>(context =>
        {
            var userId = context.User.Identity?.IsAuthenticated == true
                ? context.User.FindFirst(JwtRegisteredClaimNames.Sub)?.Value
                : null;
            var hasUserId = !string.IsNullOrWhiteSpace(userId);
            var partition = hasUserId
                ? $"user:{userId}"
                : $"ip:{context.Connection.RemoteIpAddress}";

            return RateLimitPartition.GetSlidingWindowLimiter(partition, _ =>
                new SlidingWindowRateLimiterOptions
                {
                    PermitLimit = hasUserId ? authenticatedPermitLimit : anonymousPermitLimit,
                    Window = TimeSpan.FromMinutes(1),
                    SegmentsPerWindow = 6,
                    QueueLimit = 0
                });
        }));
    options.OnRejected = async (context, cancellationToken) =>
    {
        var response = context.HttpContext.Response;
        if (context.Lease.TryGetMetadata(MetadataName.RetryAfter, out var retryAfter))
        {
            response.Headers.RetryAfter = Math.Max(1, Math.Ceiling(retryAfter.TotalSeconds))
                .ToString(CultureInfo.InvariantCulture);
        }

        await response.WriteAsJsonAsync(
            new { message = "Too many requests. Please try again later." },
            cancellationToken);
    };
});

builder.Services.AddScoped<
    IPasswordService,
    PasswordService>();

builder.Services.AddScoped<
    IJwtTokenService,
    JwtService>();

builder.Services.AddScoped<
    IAuthService,
    AuthService>();
builder.Services.AddHostedService<DatabaseSeedHostedService>();

builder.Services.AddScoped<
    IUserManagementService,
    UserManagementService>();

builder.Services.AddScoped<IFarmerService, FarmerService>();

builder.Services.AddScoped<
    IFarmerRepository,
    FarmerRepository>();

builder.Services.AddScoped<
    IFarmerService,
    FarmerService>();

builder.Services.AddScoped<
    ICollectorService,
    CollectorService>();
builder.Services.AddScoped<
    ICollectorRepository,
    CollectorRepository>();

builder.Services.AddScoped<
    ICollectorService,
    CollectorService>();

builder.Services.AddScoped<
    IActivityLogService,
    ActivityLogService>();

builder.Services.AddSingleton<
    IPushNotificationSender,
    FirebasePushNotificationSender>();

builder.Services.AddScoped<
    INotificationService,
    NotificationService>();

builder.Services.AddScoped<CollectionRequestService>();
builder.Services.AddScoped<ICollectionService, CollectionService>();
builder.Services.AddScoped<DashboardService>();
builder.Services.AddScoped<ReportService>();
builder.Services.AddScoped<OfflineCollectionSyncService>();

builder.Services.AddScoped<
    CollectionService>();

builder.Services.AddScoped<
    WeightVerificationService>();

builder.Services.AddScoped<
    ITeaPriceService,
    TeaPriceService>();

builder.Services.AddScoped<
    IEarningsService,
    EarningsService>();

builder.Services.AddScoped<
    ILoanService, LoanService>();

builder.Services.AddScoped<
    IDeductionService,
    DeductionService>();

builder.Services.AddScoped<
    ISettlementService,
    SettlementService>();

builder.Services.AddScoped<
    IRecoveryService,
    RecoveryService>();

builder.Services.AddHostedService<
    RecoveryCleanupService>();

var corsAllowedOrigins = builder.Configuration
    .GetSection("Cors:AllowedOrigins")
    .Get<string[]>() ?? [];

if (corsAllowedOrigins.Length == 0)
{
    throw new InvalidOperationException(
        "Configure at least one allowed CORS origin.");
}

builder.Services.AddCors(
    options =>
    {
        options.AddPolicy(
            "TeaLedgerPolicy",
            policy =>
            {
                policy
                    .WithOrigins(corsAllowedOrigins)
                    .AllowAnyHeader()
                    .AllowAnyMethod();
            });
    });

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}


if (app.Environment.IsDevelopment())
{
    await using var scope = app.Services.CreateAsyncScope();

    var db = scope.ServiceProvider
        .GetRequiredService<ApplicationDbContext>();

    var logger = scope.ServiceProvider
        .GetRequiredService<ILoggerFactory>()
        .CreateLogger("DevelopmentDatabaseInitializer");

    await DevelopmentDatabaseInitializer.InitializeAsync(db, logger);
}


app.UseHttpsRedirection();
app.UseSerilogRequestLogging();
app.UseCors("TeaLedgerPolicy");
app.UseMiddleware<ApiExceptionMiddleware>();
app.UseAuthentication();
app.UseRateLimiter();
app.UseAuthorization();
app.MapControllers();
app.Run();

public partial class Program { }
