function Get-GithubReleaseVersion
{
    <#
    .SYNOPSIS
        Get GitHub release version using API.

    .DESCRIPTION
        The function GetGithubReleaseVersion gets a GitHub release using the API.

    .PARAMETER Organization
        The organization name to look for.

    .PARAMETER Repository
        The repository name to look for in the organization.

    .PARAMETER Latest
        Switch to grab latest version if available.

    .PARAMETER Token
        The GitHub token to use for authentication. Without it, the request is anonymous.

    .EXAMPLE
        PS C:\> GetGitHubReleaseVersion -Organization PowerShell -Repository DSC

        Returns a list of available versions for DSC repository

    .NOTES
        For more details, go to module repository at: https://github.com/Gijsreyn/PSDSC.
    #>
    [CmdletBinding()]
    [OutputType([System.String])]
    param(
        [Parameter(Mandatory = $true)]
        [System.String]
        $Organization,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Repository,

        [System.Management.Automation.SwitchParameter]
        $Latest,

        [Parameter()]
        [System.Security.SecureString]
        $Token
    )
    $Url = 'https://api.github.com/repos/{0}/{1}/releases' -f $Organization, $Repository
    $parameters = @{
        ErrorAction = 'Stop'
    }

    if ($Token)
    {
        $plainTextToken = ConvertFrom-SecureString -SecureString $Token -AsPlainText
        $parameters.Headers = @{ Authorization = "Bearer $plainTextToken" }
    }

    try
    {
        if ($Latest.IsPresent)
        {
            $Versions = Invoke-RestMethod -Uri "$Url/latest" @parameters
        }
        else
        {
            # Request the pages one by one, FollowRelLink only authenticates the first page
            $pageSize = 100
            $page = 0
            $Versions = do
            {
                $page++
                $releases = @(Invoke-RestMethod -Uri "${Url}?per_page=$pageSize&page=$page" @parameters | ForEach-Object -Process { $_ })
                $releases
            } while ($releases.Count -eq $pageSize)
        }

        # TODO: when versions become version, change to system.version
        return ($versions.tag_name | Foreach-Object -Process { $_.TrimStart("v") -as [System.String] })
    }
    catch
    {
        Write-Error -Message "Could not get version of $Organization/$Repository from GitHub. $_" -Category ObjectNotFound
    }
}
