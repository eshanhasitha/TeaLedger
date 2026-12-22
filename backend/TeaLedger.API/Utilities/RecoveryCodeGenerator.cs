using System.Security.Cryptography;
using System.Text;

namespace TeaLedger.API.Utilities;

public static class RecoveryCodeGenerator
{
    public static string Generate()
    {
        var bytes = RandomNumberGenerator.GetBytes(16);

        var value = Convert.ToHexString(bytes);

        return string.Join(
            "-",
            Enumerable.Range(0, 8)
                .Select(i => value.Substring(i * 4, 4)));
    }

    public static string Normalize(string code)
    {
        return new string(
            code.Where(c =>
                !char.IsWhiteSpace(c) && c != '-')
                .ToArray())
            .ToUpperInvariant();
    }

    public static bool IsValidFormat(string code)
    {
        var normalized = Normalize(code);

        return normalized.Length == 32 &&
            normalized.All(Uri.IsHexDigit);
    }

    public static string Hash(string code)
    {
        var normalized = Normalize(code);

        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(normalized)));
    }
}