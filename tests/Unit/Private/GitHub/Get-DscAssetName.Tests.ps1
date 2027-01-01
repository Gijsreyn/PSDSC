BeforeAll {
    $script:moduleName = 'PSDSC'

    # If the module is not found, run the build task 'noop'.
    if (-not (Get-Module -Name $script:moduleName -ListAvailable))
    {
        # Redirect all streams to $null, except the error stream (stream 2)
        & "$PSScriptRoot/../../../../build.ps1" -Tasks 'noop' 2>&1 4>&1 5>&1 6>&1 > $null
    }

    # Re-import the module using force to get any code changes between runs.
    Import-Module -Name $script:moduleName -Force -ErrorAction 'Stop'

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should:ModuleName'] = $script:moduleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should:ModuleName')

    Remove-Module -Name $script:moduleName -Force
}

Describe 'Get-DscAssetName' -Tag Private {
    It 'Should return <Expected> for <Platform> on <Architecture>' -ForEach @(
        @{ Platform = 'Windows'; Architecture = 'X64'; Expected = 'DSC-3.3.0-x86_64-pc-windows-msvc.zip' }
        @{ Platform = 'Windows'; Architecture = 'Arm64'; Expected = 'DSC-3.3.0-aarch64-pc-windows-msvc.zip' }
        @{ Platform = 'Linux'; Architecture = 'X64'; Expected = 'DSC-3.3.0-x86_64-linux.tar.gz' }
        @{ Platform = 'Linux'; Architecture = 'Arm64'; Expected = 'DSC-3.3.0-aarch64-linux.tar.gz' }
        @{ Platform = 'MacOS'; Architecture = 'X64'; Expected = 'DSC-3.3.0-x86_64-apple-darwin.tar.gz' }
        @{ Platform = 'MacOS'; Architecture = 'Arm64'; Expected = 'DSC-3.3.0-aarch64-apple-darwin.tar.gz' }
    ) {
        InModuleScope -Parameters $_ -ScriptBlock {
            Get-DscAssetName -Platform $Platform -Architecture $Architecture -Version '3.3.0' | Should -Be $Expected
        }
    }

    It 'Should use a wildcard when no version is given' {
        InModuleScope -ScriptBlock {
            Get-DscAssetName -Platform Linux -Architecture Arm64 | Should -Be 'DSC-*-aarch64-linux.tar.gz'
        }
    }

    It 'Should default to the architecture of the operating system' {
        InModuleScope -ScriptBlock {
            $architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture

            Get-DscAssetName -Platform Linux | Should -Be (Get-DscAssetName -Platform Linux -Architecture $architecture)
        }
    }

    It 'Should throw for an architecture without a DSC release' {
        InModuleScope -ScriptBlock {
            { Get-DscAssetName -Platform Linux -Architecture X86 } | Should -Throw "*architecture 'X86'*"
        }
    }
}
