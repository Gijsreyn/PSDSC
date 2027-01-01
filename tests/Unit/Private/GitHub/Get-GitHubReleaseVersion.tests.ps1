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

Describe 'Get-GitHubReleaseVersion' -Tag Private, Unit {
    Context 'Check if GitHub release version is retrieved' {
        It 'Should return a valid version string' {
            InModuleScope -ScriptBlock {
                $result = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC'
                $result | Should -Not -BeNullOrEmpty
            }
        }

        It 'Should return the versions of every page' {
            InModuleScope -ScriptBlock {
                Mock -CommandName Invoke-RestMethod -MockWith {
                    Write-Output -NoEnumerate @([PSCustomObject]@{ tag_name = 'v3.1.0' }, [PSCustomObject]@{ tag_name = 'v3.0.1' })
                    Write-Output -NoEnumerate @([PSCustomObject]@{ tag_name = 'v3.0.0' })
                }

                $result = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC'

                $result | Should -Be @('3.1.0', '3.0.1', '3.0.0')
                Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    $FollowRelLink -and $Uri -like '*/releases?per_page=100'
                }
            }
        }

        It 'Should return one version with -Latest' {
            InModuleScope -ScriptBlock {
                Mock -CommandName Invoke-RestMethod -MockWith { [PSCustomObject]@{ tag_name = 'v3.1.0' } }

                Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC' -Latest | Should -Be '3.1.0'
                Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    $Uri -like '*/releases/latest'
                }
            }
        }
    }
}
