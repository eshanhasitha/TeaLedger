using Microsoft.EntityFrameworkCore;
using TeaLedger.API.Data;
using TeaLedger.API.DTOs.Auth;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;
using TeaLedger.API.Services;

namespace TeaLedger.API.Tests;

public sealed class AuthServiceTests
{
    [Theory]
    [InlineData("0771234567", "+94 77 123 4567")]
    [InlineData("+94771234567", "0771234567")]
    public async Task LoginAsync_AcceptsEquivalentLocalAndInternationalNumbers(
        string storedPhoneNumber,
        string enteredPhoneNumber)
    {
        await using var db = CreateDatabase();
        var user = CreateUser(storedPhoneNumber);
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var service = CreateService(db);

        var response = await service.LoginAsync(new LoginRequest
        {
            PhoneNumber = enteredPhoneNumber,
            Password = "correct-password"
        });

        Assert.NotNull(response);
        Assert.Equal(user.Id, response.UserId);
    }

    [Fact]
    public async Task RegisterAsync_StoresInternationalNumberInLocalFormat()
    {
        await using var db = CreateDatabase();
        var service = CreateService(db);

        var response = await service.RegisterAsync(new RegisterRequest
        {
            FullName = "Test Farmer",
            PhoneNumber = "+94 77 123 4567",
            Password = "correct-password",
            ConfirmPassword = "correct-password"
        });

        Assert.Equal("0771234567", response.PhoneNumber);
        Assert.Equal("0771234567", (await db.Users.SingleAsync()).PhoneNumber);
    }

    [Fact]
    public async Task RegisterAsync_RejectsNumberAlreadyRegisteredInOtherFormat()
    {
        await using var db = CreateDatabase();
        db.Users.Add(CreateUser("0771234567"));
        await db.SaveChangesAsync();
        var service = CreateService(db);

        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.RegisterAsync(new RegisterRequest
            {
                FullName = "Test Farmer",
                PhoneNumber = "+94771234567",
                Password = "correct-password",
                ConfirmPassword = "correct-password"
            }));
    }

    private static ApplicationDbContext CreateDatabase()
    {
        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;

        return new ApplicationDbContext(options);
    }

    private static AuthService CreateService(ApplicationDbContext db)
    {
        return new AuthService(
            db,
            new TestPasswordService(),
            new TestJwtTokenService());
    }

    private static User CreateUser(string phoneNumber)
    {
        return new User
        {
            Id = Guid.NewGuid(),
            FullName = "Test User",
            PhoneNumber = phoneNumber,
            PasswordHash = "test-hash",
            Role = UserRole.Farmer,
            IsActive = true
        };
    }

    private sealed class TestPasswordService : IPasswordService
    {
        public bool IsValidPassword(string password) =>
            password == "correct-password";

        public string HashPassword(string password) => "test-hash";

        public bool VerifyPassword(string password, string passwordHash) =>
            password == "correct-password" && passwordHash == "test-hash";
    }

    private sealed class TestJwtTokenService : IJwtTokenService
    {
        public string GenerateToken(User user, DateTime expiresAt) => "test-token";

        public DateTime GetExpirationTime() => DateTime.UtcNow.AddHours(1);
    }
}
