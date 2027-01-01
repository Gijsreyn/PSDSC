BeforeAll {
    $script:moduleName = 'PSDSC'

    if (-not (Get-Module -Name $script:moduleName -ListAvailable))
    {
        & "$PSScriptRoot/../../../../build.ps1" -Tasks 'noop' 2>&1 4>&1 5>&1 6>&1 > $null
    }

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

Describe 'Get-CurrentDscExeVersion' -Tag Private, Unit {
    Context 'When DSC is installed' {
        BeforeAll {
            Mock -CommandName 'Test-DscExe' -MockWith { $true }
        }

        It 'Should return only the version from the output of dsc' {
            InModuleScope -ScriptBlock {
                # Stands in for the executable, which doesn't have to be installed
                function dsc
                {
                    if ("$args" -eq '--version')
                    {
                        'dsc 3.1.0-preview.1'
                    }
                }

                Get-CurrentDscExeVersion | Should -Be '3.1.0-preview.1'
            }
        }
    }

    Context 'When DSC is not installed' {
        BeforeAll {
            Mock -CommandName 'Test-DscExe' -MockWith { $false }
        }

        It 'Should return null without running dsc' {
            InModuleScope -ScriptBlock {
                function dsc
                {
                    throw 'dsc should not run'
                }

                Get-CurrentDscExeVersion | Should -BeNullOrEmpty
            }
        }
    }
}
