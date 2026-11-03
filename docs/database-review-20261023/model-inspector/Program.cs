using CareNest_API.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Metadata;
using System.Text.Json;

// Build metadata only. No connection is opened and no application services run.
using var db = new CareNestDbContext(new DbContextOptionsBuilder<CareNestDbContext>()
    .UseSqlServer("Server=metadata-only.invalid;Database=MetadataOnly;Integrated Security=True").Options);
var model = db.GetService<IDesignTimeModel>().Model;
var tables = model.GetRelationalModel().Tables.Select(t => new {
    t.Name, t.Schema,
    Columns = t.Columns.Select(c => new { c.Name, c.StoreType, c.IsNullable,
        DefaultSql = c.DefaultValueSql, Default = c.DefaultValue?.ToString() }),
    Keys = t.UniqueConstraints.Select(k => new { k.Name, Columns = k.Columns.Select(c => c.Name), Primary = k == t.PrimaryKey }),
    Indexes = t.Indexes.Select(i => new { i.Name, i.IsUnique, i.Filter, Columns = i.Columns.Select(c => c.Name), i.IsDescending }),
    ForeignKeys = t.ForeignKeyConstraints.Select(f => new { f.Name, Columns = f.Columns.Select(c => c.Name), PrincipalTable = f.PrincipalTable.Name, PrincipalColumns = f.PrincipalColumns.Select(c => c.Name), DeleteAction = f.OnDeleteAction.ToString() })
});
File.WriteAllText(args[0], JsonSerializer.Serialize(tables, new JsonSerializerOptions { WriteIndented = true }));
File.WriteAllText(args[1], db.Database.GenerateCreateScript());
Console.WriteLine("Metadata exported without connecting to SQL Server.");
