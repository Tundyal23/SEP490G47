/*
  CareNest - System Configuration and Login Protection
  Safe to run once on local SQL Server and Azure SQL Database.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

BEGIN TRY
    BEGIN TRANSACTION;

    IF COL_LENGTH(N'dbo.Users', N'FailedLoginCount') IS NULL
        ALTER TABLE dbo.Users ADD FailedLoginCount int NOT NULL
            CONSTRAINT DF_Users_FailedLoginCount DEFAULT 0;

    IF COL_LENGTH(N'dbo.Users', N'LockedUntilUtc') IS NULL
        ALTER TABLE dbo.Users ADD LockedUntilUtc datetime2(7) NULL;

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE name = N'IX_Users_LockedUntilUtc' AND object_id = OBJECT_ID(N'dbo.Users'))
    BEGIN
        -- Dynamic SQL avoids compile-time errors when this migration also adds
        -- LockedUntilUtc in the current batch.
        EXEC(N'CREATE INDEX IX_Users_LockedUntilUtc
              ON dbo.Users (LockedUntilUtc)
              WHERE IsDeleted = 0 AND LockedUntilUtc IS NOT NULL;');
    END;

    INSERT INTO dbo.SystemSettings
        (Id, [Key], [Value], Description, DataType, CreatedAt, IsDeleted)
    SELECT NEWID(), source.[Key], source.[Value], source.Description, source.DataType,
           SYSUTCDATETIME(), 0
    FROM (VALUES
        (N'Jwt.AccessTokenMinutes', N'30', N'Thời hạn access token (phút).', N'Integer'),
        (N'Auth.RefreshTokenDays', N'7', N'Thời hạn refresh token (ngày).', N'Integer'),
        (N'Auth.OtpExpirationMinutes', N'10', N'Thời hạn hiệu lực của OTP (phút).', N'Integer'),
        (N'Auth.MaxOtpAttempts', N'5', N'Số lần tối đa có thể nhập sai OTP.', N'Integer'),
        (N'Auth.SupportOtpResendCooldownSeconds', N'60', N'Thời gian chờ Customer Support gửi lại OTP (giây).', N'Integer'),
        (N'PasswordPolicy.MinLength', N'8', N'Độ dài mật khẩu tối thiểu.', N'Integer'),
        (N'PasswordPolicy.RequireDigit', N'true', N'Yêu cầu mật khẩu chứa chữ số.', N'Boolean'),
        (N'PasswordPolicy.RequireUppercase', N'true', N'Yêu cầu mật khẩu chứa chữ hoa.', N'Boolean'),
        (N'PasswordPolicy.RequireLowercase', N'true', N'Yêu cầu mật khẩu chứa chữ thường.', N'Boolean'),
        (N'PasswordPolicy.RequireSpecialChar', N'true', N'Yêu cầu mật khẩu chứa ký tự đặc biệt.', N'Boolean'),
        (N'Login.MaxFailedAttempts', N'5', N'Số lần đăng nhập sai trước khi khóa tạm thời.', N'Integer'),
        (N'Login.LockoutMinutes', N'15', N'Thời gian khóa tạm thời sau khi đăng nhập sai (phút).', N'Integer'),
        (N'Email.FromName', N'CareNest', N'Tên người gửi hiển thị trong email.', N'String'),
        (N'Email.FromEmail', N'noreply@carenest.com', N'Địa chỉ người gửi hiển thị trong email.', N'Email')
    ) source([Key], [Value], Description, DataType)
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.SystemSettings setting
        WHERE setting.[Key] = source.[Key] AND setting.IsDeleted = 0);

    COMMIT TRANSACTION;
    SELECT N'System configuration and login protection migration completed.' AS Result;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
