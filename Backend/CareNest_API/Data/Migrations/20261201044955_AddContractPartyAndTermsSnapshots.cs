using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CareNest_API.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddContractPartyAndTermsSnapshots : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<string>(
                name: "ContractContent",
                table: "Contracts",
                type: "nvarchar(max)",
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(4000)",
                oldMaxLength: 4000);

            migrationBuilder.AddColumn<decimal>(
                name: "AgreedRateSnapshot",
                table: "Contracts",
                type: "decimal(18,2)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "CaregiverNameSnapshot",
                table: "Contracts",
                type: "nvarchar(201)",
                maxLength: 201,
                nullable: true);

            migrationBuilder.AddColumn<DateOnly>(
                name: "EndDateSnapshot",
                table: "Contracts",
                type: "date",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "FamilyNameSnapshot",
                table: "Contracts",
                type: "nvarchar(201)",
                maxLength: 201,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "RateTypeSnapshot",
                table: "Contracts",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<DateOnly>(
                name: "StartDateSnapshot",
                table: "Contracts",
                type: "date",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "AgreedRateSnapshot",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "CaregiverNameSnapshot",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "EndDateSnapshot",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "FamilyNameSnapshot",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "RateTypeSnapshot",
                table: "Contracts");

            migrationBuilder.DropColumn(
                name: "StartDateSnapshot",
                table: "Contracts");

            migrationBuilder.Sql("IF EXISTS (SELECT 1 FROM [Contracts] WHERE LEN([ContractContent]) > 4000) THROW 50001, 'Cannot shrink ContractContent while contracts exceed 4000 characters.', 1;");

            migrationBuilder.AlterColumn<string>(
                name: "ContractContent",
                table: "Contracts",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: false,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)");
        }
    }
}
