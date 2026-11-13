using CareNest_API.Services.Interfaces;

namespace CareNest_API.Validations;

public class PasswordValidator(ISystemConfigurationProvider configurationProvider)
{
    public (bool IsValid, List<string> Errors) Validate(string password)
    {
        var errors = new List<string>();
        var minLength = configurationProvider.GetInt("PasswordPolicy.MinLength", 8);
        var requireDigit = configurationProvider.GetBool("PasswordPolicy.RequireDigit", true);
        var requireUppercase = configurationProvider.GetBool("PasswordPolicy.RequireUppercase", true);
        var requireLowercase = configurationProvider.GetBool("PasswordPolicy.RequireLowercase", true);
        var requireSpecialChar = configurationProvider.GetBool("PasswordPolicy.RequireSpecialChar", true);

        if (string.IsNullOrWhiteSpace(password) || password.Length < minLength)
            errors.Add($"Mật khẩu phải có ít nhất {minLength} ký tự.");
        if (requireDigit && !password.Any(char.IsDigit))
            errors.Add("Mật khẩu phải chứa ít nhất 1 chữ số.");
        if (requireUppercase && !password.Any(char.IsUpper))
            errors.Add("Mật khẩu phải chứa ít nhất 1 chữ hoa.");
        if (requireLowercase && !password.Any(char.IsLower))
            errors.Add("Mật khẩu phải chứa ít nhất 1 chữ thường.");
        if (requireSpecialChar && password.All(char.IsLetterOrDigit))
            errors.Add("Mật khẩu phải chứa ít nhất 1 ký tự đặc biệt.");

        return (errors.Count == 0, errors);
    }
}
