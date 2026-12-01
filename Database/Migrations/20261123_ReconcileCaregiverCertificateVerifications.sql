/*
    Remove legacy certificate approval/pending flags that have no matching
    verification request and evidence. Affected certificates remain in the
    caregiver's profile so they can be submitted through the new flow.
*/
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.CaregiverCertificates', N'U') IS NOT NULL
   AND OBJECT_ID(N'dbo.VerificationRequests', N'U') IS NOT NULL
   AND OBJECT_ID(N'dbo.VerificationDocuments', N'U') IS NOT NULL
BEGIN
    UPDATE certificate
    SET VerificationStatus = 0,
        CertificateUrl = CASE
            WHEN certificate.CertificateUrl LIKE N'https://example.com/%' THEN NULL
            ELSE certificate.CertificateUrl
        END,
        UpdatedAt = SYSUTCDATETIME()
    FROM dbo.CaregiverCertificates AS certificate
    WHERE certificate.IsDeleted = 0
      AND (
          (certificate.VerificationStatus = 1 AND NOT EXISTS (
              SELECT 1 FROM dbo.VerificationRequests AS request
              WHERE request.CaregiverCertificateId = certificate.Id
                AND request.RequestType = 2 AND request.Status = 1
                AND request.IsDeleted = 0))
          OR
          (certificate.VerificationStatus = 2 AND NOT EXISTS (
              SELECT 1 FROM dbo.VerificationRequests AS request
              JOIN dbo.VerificationDocuments AS document
                ON document.VerificationRequestId = request.Id
              WHERE request.CaregiverCertificateId = certificate.Id
                AND request.RequestType = 2 AND request.Status = 2
                AND request.IsDeleted = 0
                AND document.DocumentType = 4 AND document.IsDeleted = 0
                AND document.DocumentUrl LIKE N'blob://verification-documents/%'))
      );
END;

COMMIT TRANSACTION;
