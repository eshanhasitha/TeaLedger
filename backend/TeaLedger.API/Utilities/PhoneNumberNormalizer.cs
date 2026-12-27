namespace TeaLedger.API.Utilities;

public static class PhoneNumberNormalizer
{
    public static string Normalize(string phoneNumber)
    {
        var normalized = new string(
            phoneNumber
                .Where(character =>
                    !char.IsWhiteSpace(character) &&
                    character != '-')
                .ToArray());

        return normalized.StartsWith("+94", StringComparison.Ordinal)
            ? $"0{normalized[3..]}"
            : normalized;
    }

    public static string[] GetEquivalentNumbers(string phoneNumber)
    {
        var normalized = Normalize(phoneNumber);

        if (normalized.StartsWith('0'))
        {
            return
            [
                normalized,
                $"+94{normalized[1..]}"
            ];
        }

        return [normalized];
    }
}
