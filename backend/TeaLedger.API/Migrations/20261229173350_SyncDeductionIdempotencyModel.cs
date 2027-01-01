using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace TeaLedger.API.Migrations
{
    /// <inheritdoc />
    public partial class SyncDeductionIdempotencyModel : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<Guid>(
                name: "IdempotencyKey",
                table: "Deductions",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "RequestHash",
                table: "Deductions",
                type: "character varying(64)",
                maxLength: 64,
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Deductions_CollectorId_IdempotencyKey",
                table: "Deductions",
                columns: new[] { "CollectorId", "IdempotencyKey" },
                unique: true,
                filter: "\"IdempotencyKey\" IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Deductions_CollectorId_IdempotencyKey",
                table: "Deductions");

            migrationBuilder.DropColumn(
                name: "IdempotencyKey",
                table: "Deductions");

            migrationBuilder.DropColumn(
                name: "RequestHash",
                table: "Deductions");
        }
    }
}
