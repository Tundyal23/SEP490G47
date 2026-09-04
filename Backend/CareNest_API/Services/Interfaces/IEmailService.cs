using System;
using System.Threading.Tasks;
using MailKit.Net.Smtp;
using MimeKit;

namespace CareNest_API.Services.Interfaces
{
    public interface IEmailService
    {
        Task SendOtpEmailAsync(string toEmail, string otpCode, string purpose);
    }
}
