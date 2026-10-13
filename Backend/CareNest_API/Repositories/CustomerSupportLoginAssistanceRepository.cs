using CareNest_API.Data;
using CareNest_API.Helpers;
using CareNest_API.Models;
using CareNest_API.Repositories.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace CareNest_API.Repositories;

public sealed class CustomerSupportLoginAssistanceRepository(CareNestDbContext db)
    : ICustomerSupportLoginAssistanceRepository
{
    public Task<User?> GetCustomerWithRolesAsync(Guid customerUserId) =>
        db.Users.AsNoTracking()
            .Include(user => user.UserRoles.Where(userRole => !userRole.IsDeleted))
                .ThenInclude(userRole => userRole.Role)
            .FirstOrDefaultAsync(user => user.Id == customerUserId && !user.IsDeleted);

    public Task<DateTime?> GetLatestOtpCreatedAtAsync(Guid customerUserId, OtpPurpose purpose) =>
        db.OtpCodes.AsNoTracking()
            .Where(otp => otp.UserId == customerUserId &&
                          otp.Purpose == (int)purpose &&
                          !otp.IsDeleted)
            .OrderByDescending(otp => otp.CreatedAt)
            .Select(otp => (DateTime?)otp.CreatedAt)
            .FirstOrDefaultAsync();

    public Task<bool> CustomerSupportRequestBelongsToCustomerAsync(Guid requestId, Guid customerUserId) =>
        db.CustomerSupportRequests.AsNoTracking()
            .AnyAsync(request => request.Id == requestId &&
                                 request.RequesterUserId == customerUserId &&
                                 !request.IsDeleted);

    public Task SaveChangesAsync() => db.SaveChangesAsync();
}
