using CareNest_API.Data;
using CareNest_API.Repositories;
using CareNest_API.Repositories.Interfaces;
using CareNest_API.Services;
using CareNest_API.Services.Interfaces;
using CareNest_API.Validations;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Microsoft.AspNetCore.RateLimiting;
using Azure.Storage.Blobs;
using CareNest_API.Options;
using System.Text;
using System.Data.Common;
using QuestPDF.Infrastructure;

var builder = WebApplication.CreateBuilder(args);
QuestPDF.Settings.License = LicenseType.Community;

// Add services to the container.

builder.Services.AddControllers();
builder.Services.AddMemoryCache();
builder.Services.AddSingleton<SessionConnectionRegistry>();
builder.Services.AddSingleton<ISystemConfigurationProvider, SystemConfigurationProvider>();
builder.Services.Configure<AzureBlobOptions>(builder.Configuration.GetSection(AzureBlobOptions.SectionName));
builder.Services.Configure<AzureOpenAIOptions>(builder.Configuration.GetSection(AzureOpenAIOptions.SectionName));
var azureBlobConnectionString = builder.Configuration["AzureBlob:ConnectionString"];
var useLocalAvatarStorage = builder.Environment.IsDevelopment() && string.IsNullOrWhiteSpace(azureBlobConnectionString);
if (string.IsNullOrWhiteSpace(azureBlobConnectionString) && !builder.Environment.IsDevelopment())
    throw new InvalidOperationException("AzureBlob:ConnectionString is not configured.");
builder.Services.AddSingleton(_ => string.IsNullOrWhiteSpace(azureBlobConnectionString)
    ? throw new InvalidOperationException("AzureBlob:ConnectionString is not configured.")
    : new BlobServiceClient(azureBlobConnectionString));
builder.Services.AddHttpClient("Nominatim", client =>
{
    client.BaseAddress = new Uri("https://nominatim.openstreetmap.org/");
    client.Timeout = TimeSpan.FromSeconds(4);
});
builder.Services.Configure<CassoOptions>(builder.Configuration.GetSection("Casso"));
builder.Services.Configure<PayOsOptions>(builder.Configuration.GetSection("PayOs"));
builder.Services.AddHttpClient("Casso", client =>
{
    client.BaseAddress = new Uri(builder.Configuration["Casso:BaseUrl"] ?? "https://oauth.casso.vn/v2/");
});
builder.Services.AddHttpClient("PayOs", client =>
{
    client.BaseAddress = new Uri(builder.Configuration["PayOs:BaseUrl"] ?? "https://api-merchant.payos.vn/");
});
builder.Services.AddHttpClient<IEmbeddingService, AzureOpenAIEmbeddingService>(client =>
{
    client.Timeout = TimeSpan.FromSeconds(20);
});
builder.Services.AddSignalR(options =>
{
    options.EnableDetailedErrors = builder.Environment.IsDevelopment();
});
builder.Services.AddRateLimiter(options =>
{
    options.AddPolicy("send-message", context =>
    {
        var userId = context.User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value
            ?? context.User.FindFirst("sub")?.Value
            ?? "anonymous";

        return System.Threading.RateLimiting.RateLimitPartition.GetFixedWindowLimiter(
            userId,
            _ => new System.Threading.RateLimiting.FixedWindowRateLimiterOptions
            {
                PermitLimit = 30,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                QueueProcessingOrder = System.Threading.RateLimiting.QueueProcessingOrder.OldestFirst
            });
    });

    options.OnRejected = async (context, cancellationToken) =>
    {
        context.HttpContext.Response.StatusCode = StatusCodes.Status429TooManyRequests;
        context.HttpContext.Response.Headers.RetryAfter = "60";
        await context.HttpContext.Response.WriteAsJsonAsync(new
        {
            success = false,
            code = "RATE_LIMIT_EXCEEDED",
            message = "Bạn gửi tin nhắn quá nhanh. Vui lòng thử lại sau 1 phút."
        }, cancellationToken);
    };
});
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Nhập JWT access token"
    });

    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

var connectionString = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection is not configured.");
var connectionStringBuilder = new DbConnectionStringBuilder { ConnectionString = connectionString };
var databaseServer = connectionStringBuilder.TryGetValue("Server", out var server)
    ? server
    : connectionStringBuilder["Data Source"];
var databaseName = connectionStringBuilder.TryGetValue("Initial Catalog", out var catalog)
    ? catalog
    : connectionStringBuilder["Database"];
Console.WriteLine($"CareNest API environment: {builder.Environment.EnvironmentName}; database target: {databaseServer}/{databaseName}");

builder.Services.AddDbContext<CareNestDbContext>(options =>
    options.UseSqlServer(connectionString));

// Repositories
builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IRefreshTokenRepository, RefreshTokenRepository>();
builder.Services.AddScoped<IOtpRepository, OtpRepository>();
builder.Services.AddScoped<IAccountRepository, AccountRepository>();
builder.Services.AddScoped<IFamilyRepository, FamilyRepository>();
builder.Services.AddScoped<IElderRepository, ElderRepository>();
builder.Services.AddScoped<ICaregiverProfileRepository, CaregiverProfileRepository>();
builder.Services.AddScoped<ICaregiverSkillRepository, CaregiverSkillRepository>();
builder.Services.AddScoped<ICaregiverCertificateRepository, CaregiverCertificateRepository>();
builder.Services.AddScoped<IVerificationRepository, VerificationRepository>();
builder.Services.AddScoped<ICaregiverAvailabilityRepository, CaregiverAvailabilityRepository>();
builder.Services.AddScoped<ICareRepository, CareRepository>();
builder.Services.AddScoped<IFavoriteRepository, FavoriteRepository>();
builder.Services.AddScoped<ISubscriptionRepository, SubscriptionRepository>();
builder.Services.AddScoped<ICommunicationRepository, CommunicationRepository>();
builder.Services.AddScoped<IReportRepository, ReportRepository>();
builder.Services.AddScoped<ICareApplicationRepository, CareApplicationRepository>();
builder.Services.AddScoped<IContactRequestRepository, ContactRequestRepository>();
builder.Services.AddScoped<IReviewRepository, ReviewRepository>();
builder.Services.AddScoped<IBookingRepository, BookingRepository>();
builder.Services.AddScoped<IAdminMasterDataRepository, AdminMasterDataRepository>();
builder.Services.AddScoped<ISystemSettingRepository, SystemSettingRepository>();
builder.Services.AddScoped<IManagerSubscriptionPlanRepository, ManagerSubscriptionPlanRepository>();
builder.Services.AddScoped<IManagerBusinessReportRepository, ManagerBusinessReportRepository>();
builder.Services.AddScoped<IManagerApplicationBookingRepository, ManagerApplicationBookingRepository>();
builder.Services.AddScoped<IManagerContractRepository, ManagerContractRepository>();
builder.Services.AddScoped<IFinanceReportRepository, FinanceReportRepository>();
builder.Services.AddScoped<IExportRepository, ExportRepository>();
builder.Services.AddScoped<ICareTaskRepository, CareTaskRepository>();
builder.Services.AddScoped<ICaregiverDashboardRepository, CaregiverDashboardRepository>();
builder.Services.AddScoped<IAuditLogRepository, AuditLogRepository>();
builder.Services.AddScoped<IBlogRepository, BlogRepository>();
builder.Services.AddScoped<IBlogCategoryRepository, BlogCategoryRepository>();
builder.Services.AddScoped<IFaqRepository, FaqRepository>();
builder.Services.AddScoped<IDashboardRepository, DashboardRepository>();
builder.Services.AddScoped<IRecommendationRepository, RecommendationRepository>();

// Services
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IJwtService, JwtService>();
builder.Services.AddScoped<IOtpService, OtpService>();
builder.Services.AddScoped<IEmailService, EmailService>();
builder.Services.AddScoped<IAccountService, AccountService>();
builder.Services.AddScoped<IManagerAccountService, ManagerAccountService>();
builder.Services.AddScoped<IModeratorAccountStatusService, ModeratorAccountStatusService>();
builder.Services.AddScoped<IUserService, UserService>();
builder.Services.AddScoped<IProfileService, ProfileService>();
builder.Services.AddScoped<IOnboardingService, OnboardingService>();
builder.Services.AddScoped<ICaregiverService, CaregiverService>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<ICommunicationService, CommunicationService>();
builder.Services.AddScoped<IReportService, ReportService>();
builder.Services.AddScoped<ISubscriptionService, SubscriptionService>();
builder.Services.AddScoped<ICareApplicationService, CareApplicationService>();
builder.Services.AddScoped<IContactRequestService, ContactRequestService>();
builder.Services.AddScoped<IReviewService, ReviewService>();
builder.Services.AddScoped<IBookingService, BookingService>();
builder.Services.AddSingleton<IContractPdfRenderer, ContractPdfRenderer>();
builder.Services.AddScoped<IAdminMasterDataService, AdminMasterDataService>();
builder.Services.AddScoped<IAdminAuditLogService, AdminAuditLogService>();
builder.Services.AddScoped<IAdminSystemAnnouncementService, AdminSystemAnnouncementService>();
builder.Services.AddScoped<IManagerSubscriptionPlanService, ManagerSubscriptionPlanService>();
builder.Services.AddScoped<IManagerBusinessReportService, ManagerBusinessReportService>();
builder.Services.AddScoped<IManagerApplicationBookingService, ManagerApplicationBookingService>();
builder.Services.AddScoped<IManagerContractService, ManagerContractService>();
builder.Services.AddScoped<IFinanceReportService, FinanceReportService>();
builder.Services.AddScoped<ICassoService, CassoService>();
builder.Services.AddScoped<IPayOsService, PayOsService>();
builder.Services.AddScoped<ILocationService, LocationService>();
builder.Services.AddScoped<IGeocodingService, GeocodingService>();
builder.Services.AddScoped<ICareRequestAdminService, CareRequestAdminService>();
builder.Services.AddScoped<ICareRequestService, CareRequestService>();
builder.Services.AddScoped<ICaregiverCareRequestDiscoveryService, CaregiverCareRequestDiscoveryService>();
builder.Services.AddScoped<ICaregiverFavoriteCareRequestService, CaregiverFavoriteCareRequestService>();
builder.Services.AddScoped<IExportService, ExportService>();
builder.Services.AddHttpContextAccessor();
if (useLocalAvatarStorage)
    builder.Services.AddScoped<IAzureBlobStorageService, DevelopmentAvatarStorageService>();
else
    builder.Services.AddScoped<IAzureBlobStorageService, AzureBlobStorageService>();
if (useLocalAvatarStorage)
    builder.Services.AddScoped<IBlogMediaStorageService, DevelopmentBlogMediaStorageService>();
else
    builder.Services.AddScoped<IBlogMediaStorageService, BlogMediaStorageService>();
builder.Services.AddScoped<IAvatarUrlResolver, AvatarUrlResolver>();
builder.Services.AddScoped<IVerificationDocumentStorageService, VerificationDocumentStorageService>();
builder.Services.AddScoped<ICaregiverVerificationService, CaregiverVerificationService>();
builder.Services.AddScoped<IModeratorVerificationService, ModeratorVerificationService>();
builder.Services.AddScoped<ICareTaskEvidenceStorageService, CareTaskEvidenceStorageService>();
builder.Services.AddScoped<IReportMediaStorageService, ReportMediaStorageService>();
builder.Services.AddScoped<ICareTaskService, CareTaskService>();
builder.Services.AddScoped<ICaregiverDashboardService, CaregiverDashboardService>();
builder.Services.AddScoped<IAuditLogService, AuditLogService>();
builder.Services.AddScoped<IModerationHistoryService, ModerationHistoryService>();
builder.Services.AddScoped<IBlogService, BlogService>();
builder.Services.AddScoped<IBlogCategoryService, BlogCategoryService>();
builder.Services.AddScoped<IFaqService, FaqService>();
builder.Services.AddScoped<IDashboardService, DashboardService>();
builder.Services.AddScoped<IRecommendationService, RecommendationService>();
builder.Services.AddScoped<IPushDeviceService, PushDeviceService>();
builder.Services.AddScoped<IPushNotificationService, FirebasePushNotificationService>();
builder.Services.AddScoped<PasswordValidator>();


// Background service nếu bạn đã dùng dọn OTP
builder.Services.AddHostedService<OtpCleanupService>();
builder.Services.AddHostedService<SubscriptionReminderService>();
builder.Services.AddHostedService<CareTaskNotificationService>();
builder.Services.AddHostedService<CareTaskStatusUpdateService>();

// JWT Authentication
var jwtKey = builder.Configuration["Jwt:Key"]!;
var jwtIssuer = builder.Configuration["Jwt:Issuer"]!;
var jwtAudience = builder.Configuration["Jwt:Audience"]!;
var key = Encoding.UTF8.GetBytes(jwtKey);

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new Microsoft.IdentityModel.Tokens.TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateIssuerSigningKey = true,
            ValidateLifetime = true,
            ValidIssuer = jwtIssuer,
            ValidAudience = jwtAudience,
            IssuerSigningKey = new SymmetricSecurityKey(key),
            ClockSkew = TimeSpan.FromSeconds(30)
        };

        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var accessToken = context.Request.Query["access_token"];
                if (!string.IsNullOrEmpty(accessToken) && context.HttpContext.Request.Path.StartsWithSegments("/hubs"))
                    context.Token = accessToken;
                return Task.CompletedTask;
            },
            OnTokenValidated = async context =>
            {
                var userIdValue = context.Principal?.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value
                    ?? context.Principal?.FindFirst("sub")?.Value;
                if (!Guid.TryParse(userIdValue, out var userId))
                {
                    context.Fail("Token không chứa người dùng hợp lệ.");
                    return;
                }

                var db = context.HttpContext.RequestServices.GetRequiredService<CareNestDbContext>();
                var isActive = await db.Users.AsNoTracking().AnyAsync(user =>
                    user.Id == userId &&
                    !user.IsDeleted &&
                    user.Status == 1 &&
                    (!user.LockedUntilUtc.HasValue || user.LockedUntilUtc <= DateTime.UtcNow));
                if (!isActive)
                {
                    context.Fail("Tài khoản không còn hoạt động.");
                    return;
                }

                var jwtId = context.Principal?.FindFirst(System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Jti)?.Value
                    ?? context.Principal?.FindFirst(System.Security.Claims.ClaimTypes.SerialNumber)?.Value;
                if (string.IsNullOrWhiteSpace(jwtId))
                {
                    context.Fail("Token không chứa phiên đăng nhập hợp lệ.");
                    return;
                }

                var isSessionActive = await db.RefreshTokens.AsNoTracking().AnyAsync(token =>
                    token.UserId == userId &&
                    token.JwtId == jwtId &&
                    !token.IsDeleted &&
                    !token.IsRevoked &&
                    !token.IsUsed &&
                    token.ExpiresAt >= DateTime.UtcNow);
                if (!isSessionActive)
                    context.Fail("Phiên đăng nhập không còn hiệu lực.");
            }
        };
    });

builder.Services.AddAuthorization();

var frontendOrigins = builder.Configuration.GetSection("FrontendOrigins").Get<string[]>()
    ?? ["http://localhost:3000", "http://localhost:5173", "http://localhost:5200"];
builder.Services.AddCors(options =>
{
    options.AddPolicy("RestApi", policy => policy
        .AllowAnyOrigin()
        .AllowAnyMethod()
        .AllowAnyHeader()
        .WithExposedHeaders("Content-Disposition"));
    options.AddPolicy("SignalR", policy => policy
        .SetIsOriginAllowed(origin =>
        {
            if (frontendOrigins.Contains(origin, StringComparer.OrdinalIgnoreCase))
                return true;

            if (!builder.Environment.IsDevelopment() || !Uri.TryCreate(origin, UriKind.Absolute, out var uri))
                return false;

            return uri.Host is "localhost" or "127.0.0.1";
        })
        .AllowAnyMethod()
        .AllowAnyHeader()
        .AllowCredentials());
});

if (useLocalAvatarStorage)
{
    var localWebRoot = builder.Environment.WebRootPath
        ?? Path.Combine(builder.Environment.ContentRootPath, "wwwroot");
    Directory.CreateDirectory(localWebRoot);
    builder.Environment.WebRootFileProvider = new Microsoft.Extensions.FileProviders.PhysicalFileProvider(localWebRoot);
}

var app = builder.Build();
await app.Services.GetRequiredService<ISystemConfigurationProvider>().RefreshAsync();

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    // Cấu hình sinh file JSON nguyên bản, không cần ép phiên bản
    app.UseSwagger();

    // Cấu hình hiển thị giao diện UI
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/swagger/v1/swagger.json", "CareNest_API v1");
    });
}

// Keep HTTPS enforced outside Development. Android emulators access the host
// through 10.0.2.2 and cannot trust the localhost development certificate.
if (!app.Environment.IsDevelopment())
{
    app.UseHttpsRedirection();
}
app.UseStaticFiles();
app.UseCors("RestApi");
app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();

app.MapControllers();
app.MapHub<CareNest_API.Hubs.ChatHub>("/hubs/chat").RequireCors("SignalR");
app.MapHub<CareNest_API.Hubs.NotificationHub>("/hubs/notifications").RequireCors("SignalR");

app.MapGet("/health/db", async (CareNestDbContext dbContext) =>
{
    var canConnect = await dbContext.Database.CanConnectAsync();

    return canConnect
        ? Results.Ok(new { status = "Database connection successful" })
        : Results.Problem("Database connection failed");
})
.WithName("DatabaseHealthCheck");

var summaries = new[]
{
    "Freezing", "Bracing", "Chilly", "Cool", "Mild", "Warm", "Balmy", "Hot", "Sweltering", "Scorching"
};

app.MapGet("/weatherforecast", () =>
{
    var forecast = Enumerable.Range(1, 5).Select(index =>
        new WeatherForecast
        (
            DateOnly.FromDateTime(DateTime.Now.AddDays(index)),
            Random.Shared.Next(-20, 55),
            summaries[Random.Shared.Next(summaries.Length)]
        ))
        .ToArray();
    return forecast;
})
.WithName("GetWeatherForecast");

app.Run();

record WeatherForecast(DateOnly Date, int TemperatureC, string? Summary)
{
    public int TemperatureF => 32 + (int)(TemperatureC / 0.5556);
}
