function Get-DscVersion
{
    <#
    .SYNOPSIS
        Get DSC version available.

    .DESCRIPTION
        The function GetDscVersion gets the DSC version available locally or on GitHub.

    .PARAMETER UseGitHub
        Switch to search for using GitHub.

    .PARAMETER Token
        The GitHub token to use for authentication. Without it, the request is anonymous.

    .EXAMPLE
        PS C:\> Get-DscVersion -UseGitHub

    .NOTES
        For more details, go to module repository at: https://github.com/Gijsreyn/PSDSC.
    #>
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $UseGitHub,

        [Parameter()]
        [System.Security.SecureString]
        $Token
    )

    if ($UseGitHub.IsPresent)
    {
        # An empty list is a failed lookup, for example because of the rate limit. Try again.
        if (-not $script:availableDscVersions)
        {
            $parameters = @{
                Organization = 'PowerShell'
                Repository   = 'DSC'
                ErrorAction  = 'Stop'
            }

            if ($Token)
            {
                $parameters.Token = $Token
            }

            try
            {
                $script:availableDscVersions = Get-GithubReleaseVersion @parameters
            }
            catch
            {
                $script:availableDscVersions = @()
                Write-Verbose -Message "Failed to retrieve all available versions with error: $_"
            }
        }

        return $script:availableDscVersions
    }
}
