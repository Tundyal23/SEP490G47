using CareNest_API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CareNest_API.Data.Migrations;

[DbContext(typeof(CareNestDbContext))]
[Migration("20261201090000_AllowOnlyOneActiveContractTemplate")]
public partial class AllowOnlyOneActiveContractTemplate : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        // Preserve the same default template that booking previously selected: newest first.
        migrationBuilder.Sql("""
            WITH Ranked AS (
                SELECT Id, ROW_NUMBER() OVER (ORDER BY CreatedAt DESC, Id DESC) AS RowNumber
                FROM dbo.ContractTemplates
                WHERE IsActive = 1 AND IsDeleted = 0
            )
            UPDATE template SET IsActive = 0
            FROM dbo.ContractTemplates AS template
            INNER JOIN Ranked AS ranked ON ranked.Id = template.Id
            WHERE ranked.RowNumber > 1;
            """);

        migrationBuilder.CreateIndex(
            name: "UQ_ContractTemplates_OneActive",
            table: "ContractTemplates",
            column: "IsActive",
            unique: true,
            filter: "([IsActive]=(1) AND [IsDeleted]=(0))");
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropIndex(
            name: "UQ_ContractTemplates_OneActive",
            table: "ContractTemplates");
    }
}
