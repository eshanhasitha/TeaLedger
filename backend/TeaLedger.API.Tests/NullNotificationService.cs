using TeaLedger.API.Interfaces;
using TeaLedger.API.Models;

namespace TeaLedger.API.Tests;

// Notification service for tests that do not check notifications.
internal sealed class NullNotificationService : INotificationService
{
    public Task NotifyAsync(
        Guid userId,
        string title,
        string message,
        string entityType,
        Guid? entityId,
        CancellationToken cancellationToken = default) =>
        Task.CompletedTask;

    public Task<IReadOnlyList<Notification>> GetForUserAsync(
        Guid userId,
        CancellationToken cancellationToken = default) =>
        Task.FromResult<IReadOnlyList<Notification>>([]);

    public Task<bool> MarkAsReadAsync(
        Guid userId,
        Guid notificationId,
        CancellationToken cancellationToken = default) =>
        Task.FromResult(false);

    public Task RegisterDeviceTokenAsync(
        Guid userId,
        string token,
        string platform,
        CancellationToken cancellationToken = default) =>
        Task.CompletedTask;

    public Task<bool> RemoveDeviceTokenAsync(
        Guid userId,
        string token,
        CancellationToken cancellationToken = default) =>
        Task.FromResult(false);
}
