using CareNest_API.Data;
using CareNest_API.Models;
using CareNest_API.Services.Interfaces;
using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Services;

/// <summary>
/// Delivers remote notifications through Firebase Admin. A missing local secret
/// deliberately disables delivery while leaving in-app notifications intact.
/// </summary>
public sealed class FirebasePushNotificationService : IPushNotificationService
{
    private const string FirebaseAppName = "CareNestPush";
    private readonly CareNestDbContext _dbContext;
    private readonly IConfiguration _configuration;
    private readonly ILogger<FirebasePushNotificationService> _logger;
    private static readonly object AppLock = new();
    private FirebaseApp? _firebaseApp;
    private bool _configurationChecked;
    private bool _isConfigured;

    public FirebasePushNotificationService(
        CareNestDbContext dbContext,
        IConfiguration configuration,
        ILogger<FirebasePushNotificationService> logger)
    {
        _dbContext = dbContext;
        _configuration = configuration;
        _logger = logger;
    }

    public async Task SendToUserAsync(
        Guid userId,
        PushNotificationMessage notification,
        CancellationToken cancellationToken = default)
    {
        var app = GetFirebaseApp();
        if (app is null)
            return;

        var devices = await _dbContext.UserPushDevices
            .Where(device => device.UserId == userId && device.IsActive && !device.IsDeleted)
            .ToListAsync(cancellationToken);

        if (devices.Count == 0)
        {
            _logger.LogWarning("No active FCM device is registered for user {UserId}.", userId);
            return;
        }

        foreach (var device in devices)
        {
            try
            {
                var message = new FirebaseAdmin.Messaging.Message
                {
                    Token = device.Token,
                    Notification = new FirebaseAdmin.Messaging.Notification
                    {
                        Title = notification.Title,
                        Body = notification.Body
                    },
                    Data = notification.Data?.ToDictionary(pair => pair.Key, pair => pair.Value),
                    Android = new AndroidConfig
                    {
                        Priority = Priority.High,
                        Notification = new AndroidNotification { ChannelId = "care_task_reminders" }
                    }
                };

                await FirebaseMessaging.GetMessaging(app).SendAsync(message, cancellationToken);
                _logger.LogInformation("FCM notification sent to a device for user {UserId}.", userId);
            }
            catch (FirebaseMessagingException exception) when (exception.MessagingErrorCode == MessagingErrorCode.Unregistered)
            {
                device.IsActive = false;
                device.DeactivatedAt = DateTime.UtcNow;
                _logger.LogInformation("Deactivated an unregistered FCM token for user {UserId}.", userId);
            }
            catch (FirebaseMessagingException exception)
            {
                _logger.LogWarning(exception, "Unable to send FCM notification to user {UserId}.", userId);
            }
        }

        if (devices.Any(device => !device.IsActive))
            await _dbContext.SaveChangesAsync(cancellationToken);
    }

    private FirebaseApp? GetFirebaseApp()
    {
        lock (AppLock)
        {
            if (_firebaseApp is not null)
                return _firebaseApp;

            if (_configurationChecked && !_isConfigured)
                return null;

            _configurationChecked = true;
            var serviceAccountPath = _configuration["Firebase:ServiceAccountPath"];
            if (string.IsNullOrWhiteSpace(serviceAccountPath) || !File.Exists(serviceAccountPath))
            {
                _isConfigured = false;
                _logger.LogWarning(
                    "Firebase push delivery is disabled because Firebase:ServiceAccountPath is not configured or cannot be read.");
                return null;
            }

            _firebaseApp = FirebaseApp.GetInstance(FirebaseAppName);
            if (_firebaseApp is null)
            {
                _firebaseApp = FirebaseApp.Create(new AppOptions
                {
                    Credential = CredentialFactory
                        .FromFile<ServiceAccountCredential>(serviceAccountPath)
                        .ToGoogleCredential()
                }, FirebaseAppName);
                _logger.LogInformation("Firebase app {AppName} initialized for push delivery.", FirebaseAppName);
            }
            _isConfigured = true;
            return _firebaseApp;
        }
    }
}
