using CareNest_API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CareNest_API.Data.Migrations
{
    [DbContext(typeof(CareNestDbContext))]
    [Migration("20261102182842_EnforceSingleActiveRolePerUser")]
    public partial class EnforceSingleActiveRolePerUser : Migration
    {
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateIndex(
                name: "UQ_UserRoles_OneActiveRole",
                table: "UserRoles",
                column: "UserId",
                unique: true,
                filter: "([IsDeleted]=(0))");
        }

        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "UQ_UserRoles_OneActiveRole",
                table: "UserRoles");
        }
    }
}
