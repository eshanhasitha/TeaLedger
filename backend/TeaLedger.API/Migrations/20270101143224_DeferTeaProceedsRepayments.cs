using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace TeaLedger.API.Migrations
{
    /// <inheritdoc />
    public partial class DeferTeaProceedsRepayments : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsAppliedToSettlement",
                table: "LoanRepayments",
                type: "boolean",
                nullable: false,
                defaultValue: true);

            migrationBuilder.Sql(
                "DELETE FROM \"FinancialLedgerEntries\" " +
                "WHERE \"LoanRepaymentId\" IN (" +
                "SELECT \"Id\" FROM \"LoanRepayments\" " +
                "WHERE \"PaymentMethod\" = 'TeaProceeds' " +
                "AND (\"Reference\" IS NULL " +
                "OR \"Reference\" NOT LIKE 'Settlement %')); " +
                "UPDATE \"LoanRepayments\" " +
                "SET \"IsAppliedToSettlement\" = FALSE " +
                "WHERE \"PaymentMethod\" = 'TeaProceeds' " +
                "AND (\"Reference\" IS NULL " +
                "OR \"Reference\" NOT LIKE 'Settlement %'); " +
                "UPDATE \"Loans\" l SET \"Status\" = 'Active' " +
                "WHERE l.\"Status\" = 'Closed' " +
                "AND EXISTS (SELECT 1 FROM \"LoanRepayments\" r " +
                "WHERE r.\"LoanId\" = l.\"Id\" " +
                "AND r.\"PaymentMethod\" = 'TeaProceeds' " +
                "AND NOT r.\"IsAppliedToSettlement\") " +
                "AND l.\"PrincipalAmount\" > COALESCE((" +
                "SELECT SUM(r.\"Amount\") FROM \"LoanRepayments\" r " +
                "WHERE r.\"LoanId\" = l.\"Id\" " +
                "AND r.\"IsAppliedToSettlement\"), 0);");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(
                "INSERT INTO \"FinancialLedgerEntries\" " +
                "(\"Id\", \"FarmerId\", \"LoanRepaymentId\", " +
                "\"TransactionType\", \"Direction\", \"Amount\", " +
                "\"Description\", \"Reference\", \"OccurredAt\", \"CreatedAt\") " +
                "SELECT r.\"Id\", l.\"FarmerId\", r.\"Id\", " +
                "'LoanRepayment', 'Debit', r.\"Amount\", " +
                "'Loan repayment recorded', r.\"Id\"::text, " +
                "r.\"PaidAt\", CURRENT_TIMESTAMP " +
                "FROM \"LoanRepayments\" r " +
                "JOIN \"Loans\" l ON l.\"Id\" = r.\"LoanId\" " +
                "WHERE NOT EXISTS (SELECT 1 FROM \"FinancialLedgerEntries\" e " +
                "WHERE e.\"LoanRepaymentId\" = r.\"Id\");");

            migrationBuilder.DropColumn(
                name: "IsAppliedToSettlement",
                table: "LoanRepayments");
        }
    }
}
