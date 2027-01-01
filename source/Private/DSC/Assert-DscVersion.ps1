function Assert-DscVersion
{
    <#
    .SYNOPSIS
        Assert that the required DSC version is available on GitHub

    .DESCRIPTION
        The function `Assert-DscVersion` checks if the required DSC version is available on GitHub.
        It uses the function `Get-DscVersion` to retrieve all available versions and compares them
        against the specified required version. If the required version is not found, it throws an error.

    .PARAMETER Version
        The version of DSC that is required. This should be a string representing the version number.

    .PARAMETER Token
        The GitHub token to use for authentication. Without it, the request is anonymous.

    .EXAMPLE
        This example checks if the required DSC version '1.0.0' is available:
        ```powershell
        Assert-DscVersion -Version '1.0.0'
        ```

    .NOTES
        For more details, go to module repository at: https://github.com/Gijsreyn/PSDSC.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter()]
        [System.Security.SecureString]
        $Token
    )

    $parameters = @{ UseGitHub = $true }

    if ($Token)
    {
        $parameters.Token = $Token
    }

    $versionText = Get-DscVersion @parameters

    if (-not $versionText)
    {
        throw "Could not retrieve the available DSC versions from GitHub. Check the connection, the token and the GitHub API rate limit."
    }

    if ($versionText -notcontains $Version)
    {
        throw "The required DSC version '$Version' is not available. Available versions are: $($versionText -join ', ')"
    }
}
