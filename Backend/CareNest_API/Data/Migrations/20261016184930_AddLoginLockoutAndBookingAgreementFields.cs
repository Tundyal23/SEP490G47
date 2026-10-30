using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CareNest_API.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddLoginLockoutAndBookingAgreementFields : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "FailedLoginCount",
                table: "Users",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<DateTime>(
                name: "LockedUntilUtc",
                table: "Users",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "CaregiverSignedAt",
                table: "Contracts",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "FamilySignedAt",
                table: "Contracts",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "AgreedRate",
                table: "BookingRecords",
                type: "decimal(18,2)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "CaregiverDeclineReason",
                table: "BookingRecords",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "CaregiverDeclinedAt",
                table: "BookingRecords",
                type: "datetime2",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "FailedLoginCount",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "LockedUntilUtc",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "CaregiverSignedAt",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "FamilySignedAt",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "AgreedRate",
                table: "BookingRecords");

            migrationBuilder.DropColumn(
                name: "CaregiverDeclineReason",
                table: "BookingRecords");

            migrationBuilder.DropColumn(
                name: "CaregiverDeclinedAt",
                table: "BookingRecords");
        }
    }
}
