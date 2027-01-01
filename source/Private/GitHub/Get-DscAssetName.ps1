function Get-DscAssetName
{
    <#
    .SYNOPSIS
        Get the name of the DSC release asset for a platform and architecture.

    .DESCRIPTION
        The function Get-DscAssetName returns the file name of the archive that the PowerShell/DSC
        repository publishes for the platform, matching the architecture of the operating system.

    .PARAMETER Platform
        The platform to get the asset name for.

    .PARAMETER Version
        The version of DSC. Defaults to a wildcard, to match the asset of any version.

    .PARAMETER Architecture
        The processor architecture. Defaults to the architecture of the operating system.

    .EXAMPLE
        PS C:\> Get-DscAssetName -Platform Linux -Version 3.3.0

        Returns 'DSC-3.3.0-aarch64-linux.tar.gz' on an ARM64 machine.

    .NOTES
        For more details, go to module repository at: https://github.com/Gijsreyn/PSDSC.
    #>
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Windows', 'Linux', 'MacOS')]
        [System.String]
        $Platform,

        [Parameter()]
        [System.String]
        $Version = '*',

        [Parameter()]
        [System.Runtime.InteropServices.Architecture]
        $Architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    )

    $architectureName = switch ($Architecture)
    {
        'X64' { 'x86_64' }
        'Arm64' { 'aarch64' }
        default { throw "DSC is not available for the architecture '$Architecture'." }
    }

    $suffix = switch ($Platform)
    {
        'Windows' { 'pc-windows-msvc.zip' }
        'Linux' { 'linux.tar.gz' }
        'MacOS' { 'apple-darwin.tar.gz' }
    }

    return 'DSC-{0}-{1}-{2}' -f $Version, $architectureName, $suffix
}
