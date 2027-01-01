using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace TeaLedger.API.Migrations
{
    /// <inheritdoc />
    public partial class StoreOfflineCollectionPayload : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "BagWeight",
                table: "OfflineCollectionSyncs",
                type: "numeric(12,3)",
                precision: 12,
                scale: 3,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<decimal>(
                name: "GrossWeight",
                table: "OfflineCollectionSyncs",
                type: "numeric(12,3)",
                precision: 12,
                scale: 3,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<decimal>(
                name: "OtherReduction",
                table: "OfflineCollectionSyncs",
                type: "numeric(12,3)",
                precision: 12,
                scale: 3,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<bool>(
                name: "PayloadCaptured",
                table: "OfflineCollectionSyncs",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<decimal>(
                name: "WaterReduction",
                table: "OfflineCollectionSyncs",
                type: "numeric(12,3)",
                precision: 12,
                scale: 3,
                nullable: false,
                defaultValue: 0m);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "BagWeight",
                table: "OfflineCollectionSyncs");

            migrationBuilder.DropColumn(
                name: "GrossWeight",
                table: "OfflineCollectionSyncs");

            migrationBuilder.DropColumn(
                name: "OtherReduction",
                table: "OfflineCollectionSyncs");

            migrationBuilder.DropColumn(
                name: "PayloadCaptured",
                table: "OfflineCollectionSyncs");

            migrationBuilder.DropColumn(
                name: "WaterReduction",
                table: "OfflineCollectionSyncs");
        }
    }
}
