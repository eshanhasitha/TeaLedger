using System.IdentityModel.Tokens.Jwt;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TeaLedger.API.DTOs.Recovery;
using TeaLedger.API.Interfaces;

namespace TeaLedger.API.Controllers;

[ApiController]
[Route("api/recovery")]
[Authorize(Roles = "Farmer,Collector")]
[ResponseCache(
    NoStore = true,
    Location = ResponseCacheLocation.None)]
public sealed class RecoveryController : ControllerBase
{
    private readonly IRecoveryService _recoveryService;

    public RecoveryController(
        IRecoveryService recoveryService)
    {
        _recoveryService = recoveryService;
    }

    private bool TryGetUserId(out Guid userId)
    {
        return Guid.TryParse(
            User.FindFirst(JwtRegisteredClaimNames.Sub)?.Value,
            out userId);
    }

    [HttpGet("status")]
    public async Task<IActionResult> GetStatus(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _recoveryService.GetStatusAsync(
            userId,
            cancellationToken);

        return Ok(result);
    }

    [HttpPost("generate")]
    public async Task<IActionResult> Generate(
        [FromBody] GenerateRecoveryCodesRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _recoveryService.GenerateAsync(
            userId,
            request,
            cancellationToken);

        if (result is null)
        {
            return BadRequest(new
            {
                message = "Unable to generate recovery codes. " +
                          "Check your current password."
            });
        }

        return Ok(result);
    }

    [AllowAnonymous]
    [HttpPost("reset")]
    public async Task<IActionResult> Reset(
        [FromBody] RecoveryResetRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _recoveryService.ResetAsync(
            request,
            cancellationToken);

        return result switch
        {
            RecoveryResetResult.Success => Ok(new
            {
                message = "Password reset successfully."
            }),

            RecoveryResetResult.RateLimited =>
                StatusCode(429, new
                {
                    message = "Too many attempts. Try again later."
                }),

            RecoveryResetResult.InvalidPassword =>
                BadRequest(new
                {
                    message = "The new password is invalid."
                }),

            _ => BadRequest(new
            {
                message = "Invalid phone number or recovery code."
            })
        };
    }
}