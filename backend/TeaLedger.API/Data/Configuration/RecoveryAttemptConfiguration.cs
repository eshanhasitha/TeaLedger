using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using TeaLedger.API.Models;

namespace TeaLedger.API.Data.Configuration;

public sealed class RecoveryAttemptConfiguration
    : IEntityTypeConfiguration<RecoveryAttempt>
{
    public void Configure(
        EntityTypeBuilder<RecoveryAttempt> builder)
    {
        builder.ToTable("RecoveryAttempts");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.IdentifierHash)
            .HasMaxLength(64)
            .IsRequired();

        builder.HasIndex(x => new
        {
            x.IdentifierHash,
            x.AttemptedAt
        });

        builder.HasIndex(x => x.AttemptedAt);
    }
}