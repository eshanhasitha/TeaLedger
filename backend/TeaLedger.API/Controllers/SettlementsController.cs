
using System.IdentityModel.Tokens.Jwt;
using Microsoft.AspNetCore.Authorization;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Mvc;
using TeaLedger.API.Authorization;
using TeaLedger.API.DTOs.Settlements;
using TeaLedger.API.Interfaces;
using TeaLedger.API.Utilities;

namespace TeaLedger.API.Controllers;

[ApiController]
[Route("api/settlements")]
[Authorize]
public sealed class SettlementsController : ControllerBase
{
    private readonly ISettlementService _service;

    public SettlementsController(ISettlementService service)
    {
        _service = service;
    }

    private Guid GetCurrentUserId()
    {
        var subject = User.FindFirst(
            JwtRegisteredClaimNames.Sub)?.Value;

        if (!Guid.TryParse(subject, out var userId))
            throw new UnauthorizedAccessException(
                "Invalid JWT subject claim.");

        return userId;
    }

    [HttpPost]
    [Authorize(Policy = AuthorizationPolicies.AdminOnly)]
    public async Task<IActionResult> Create(
        [FromBody] CreateSettlementDto input,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.CreateAsync(
                GetCurrentUserId(), input, ct);

            return CreatedAtAction(
                nameof(AdminList),
                new { id = result.Id },
                result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (DbUpdateException ex)
            when (DatabaseErrorHelper.IsUniqueViolation(ex))
        {
            return Conflict(new
            {
                message =
                    "A settlement already exists for this farmer and month."
            });
        }
        catch (Exception ex)
            when (DatabaseErrorHelper.IsUniqueViolation(ex))
        {
            return Conflict(new
            {
                message =
                    "A settlement already exists for this farmer and month."
            });
        }
        catch (Exception ex)
            when (
                DatabaseErrorHelper.IsSerializationFailure(ex) ||
                DatabaseErrorHelper.IsDeadlock(ex))
        {
            return ConcurrentFinancialTransactionConflict();
        }
    }

    [HttpGet("admin")]
    [Authorize(Policy = AuthorizationPolicies.AdminOnly)]
    public async Task<IActionResult> AdminList(
        [FromQuery] int? year,
        [FromQuery] int? month,
        [FromQuery] string? status,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.GetAdminSettlementsAsync(
                year, month, status, ct);

            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("{settlementId:guid}/pay")]
    [Authorize(Policy = AuthorizationPolicies.AdminOnly)]
    public async Task<IActionResult> MarkPaid(
        Guid settlementId,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.MarkPaidAsync(
                GetCurrentUserId(), settlementId, ct);

            return Ok(result);
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (DbUpdateException ex)
            when (DatabaseErrorHelper.IsUniqueViolation(ex))
        {
            return Conflict(new
            {
                message =
                    "A payment already exists for this settlement."
            });
        }
        catch (Exception ex)
            when (DatabaseErrorHelper.IsUniqueViolation(ex))
        {
            return Conflict(new
            {
                message =
                    "A payment already exists for this settlement."
            });
        }
        catch (Exception ex)
            when (
                DatabaseErrorHelper.IsSerializationFailure(ex) ||
                DatabaseErrorHelper.IsDeadlock(ex))
        {
            return ConcurrentFinancialTransactionConflict();
        }
    }

    private IActionResult ConcurrentFinancialTransactionConflict()
    {
        return Conflict(new
        {
            message =
                "The settlement could not be completed because of a concurrent financial transaction. Please retry."
        });
    }

    [HttpGet("farmer")]
    [Authorize(Policy = AuthorizationPolicies.FarmerOnly)]
    public async Task<IActionResult> FarmerList(
        CancellationToken ct)
    {
        try
        {
            var result = await _service.GetFarmerSettlementsAsync(
                GetCurrentUserId(), ct);

            return Ok(result);
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
    }

    [HttpGet("farmer/{settlementId:guid}")]
    [Authorize(Policy = AuthorizationPolicies.FarmerOnly)]
    public async Task<IActionResult> FarmerDetails(
        Guid settlementId,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.GetFarmerSettlementAsync(
                GetCurrentUserId(), settlementId, ct);

            return Ok(result);
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (KeyNotFoundException)
        {
            return NotFound();
        }
    }

    [HttpGet("collector")]
    [Authorize(Policy = AuthorizationPolicies.CollectorOnly)]
    public async Task<IActionResult> CollectorList(
        [FromQuery] int? year,
        [FromQuery] int? month,
        CancellationToken ct)
    {
        try
        {
            if (year.HasValue != month.HasValue)
            {
                return BadRequest(new
                {
                    message =
                        "Year and month must be supplied together."
                });
            }

            if (year.HasValue && month.HasValue)
            {
                var monthlyResult =
                    await _service.GetCollectorMonthlySettlementsAsync(
                        GetCurrentUserId(),
                        year.Value,
                        month.Value,
                        ct);

                return Ok(monthlyResult);
            }

            var result =
                await _service.GetCollectorSettlementsAsync(
                    GetCurrentUserId(), ct);

            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
    }

    [HttpGet("collector/{settlementId:guid}")]
    [Authorize(Policy = AuthorizationPolicies.CollectorOnly)]
    public async Task<IActionResult> CollectorDetails(
        Guid settlementId,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.GetCollectorSettlementAsync(
                GetCurrentUserId(), settlementId, ct);

            return Ok(result);
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
        catch (KeyNotFoundException)
        {
            return NotFound(new { message = "Settlement not found." });
        }
    }

    [HttpPost("collector/generate")]
    [Authorize(Policy = AuthorizationPolicies.CollectorOnly)]
    public async Task<IActionResult> GenerateCollectorSettlements(
        [FromBody] GenerateCollectorSettlementsDto input,
        CancellationToken ct)
    {
        try
        {
            var result = await _service.GenerateCollectorSettlementsAsync(
                GetCurrentUserId(), input, ct);

            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
        catch (UnauthorizedAccessException)
        {
            return Forbid();
        }
    }
}
