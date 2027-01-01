BeforeAll {
    # TODO: Find way how to install / uninstall yayaml or unload from current session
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

Describe 'Resolve-DscExe' -Tag Private, Unit {
    BeforeAll {
        # No path exists and dsc isn't in the PATH, unless a test says otherwise
        Mock -CommandName 'Test-Path' -MockWith { $false }
        Mock -CommandName 'Get-Command' -MockWith { }
    }

    BeforeEach {
        InModuleScope -ScriptBlock { $script:dscExePath = $null }
    }

    AfterAll {
        InModuleScope -ScriptBlock { $script:dscExePath = $null }
    }

    Context 'When $script:dscExePath is set' {
        BeforeEach {
            InModuleScope -ScriptBlock { $script:dscExePath = 'custom-dsc' }
        }

        It 'Should return the custom path before any other path' {
            Mock -CommandName 'Test-Path' -MockWith { $true }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be 'custom-dsc'
            }
        }

        It 'Should search further when the custom path does not exist' {
            Mock -CommandName 'Get-Command' -MockWith { [PSCustomObject]@{ Source = 'path-dsc' } }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be 'path-dsc'
            }
        }
    }

    Context 'When DSC is in a common installation path' {
        It 'Should prefer Program Files on Windows' -Skip:(-not $IsWindows) {
            Mock -CommandName 'Test-Path' -MockWith { $true }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be "$env:ProgramFiles\dsc\dsc.exe"
            }
        }

        It 'Should find the installation of the user on Windows' -Skip:(-not $IsWindows) {
            Mock -CommandName 'Test-Path' -MockWith { $true } -ParameterFilter { $Path -eq "$env:LOCALAPPDATA\dsc\dsc.exe" }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be "$env:LOCALAPPDATA\dsc\dsc.exe"
            }
        }

        It 'Should use the default path on Linux' -Skip:(-not $IsLinux) {
            Mock -CommandName 'Test-Path' -MockWith { $true }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be '/opt/microsoft/dsc/dsc'
            }
        }

        It 'Should use the default path on macOS' -Skip:(-not $IsMacOS) {
            Mock -CommandName 'Test-Path' -MockWith { $true }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be '/usr/local/microsoft/dsc/dsc'
            }
        }
    }

    Context 'When DSC is only in the PATH' {
        It 'Should return the path of the command' {
            Mock -CommandName 'Get-Command' -MockWith { [PSCustomObject]@{ Source = 'path-dsc' } }

            InModuleScope -ScriptBlock {
                Resolve-DscExe | Should -Be 'path-dsc'
            }
        }
    }

    Context 'When DSC is not installed' {
        It 'Should throw' {
            InModuleScope -ScriptBlock {
                { Resolve-DscExe } | Should -Throw "Could not locate 'dsc.exe'*"
            }
        }
    }
}
