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
                Mock -CommandName Invoke-RestMethod -MockWith { [PSCustomObject]@{ tag_name = 'v3.1.0-preview.1' } }

                $result = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC'
                $result | Should -Be '3.1.0-preview.1'
            }
        }

        It 'Should return the versions of every page and authenticate each request' {
            InModuleScope -ScriptBlock {
                Mock -CommandName Invoke-RestMethod -ParameterFilter { $Uri -like '*page=1' } -MockWith {
                    Write-Output -NoEnumerate @(1..100 | ForEach-Object -Process { [PSCustomObject]@{ tag_name = "v3.1.$_" } })
                }
                Mock -CommandName Invoke-RestMethod -ParameterFilter { $Uri -like '*page=2' } -MockWith {
                    Write-Output -NoEnumerate @([PSCustomObject]@{ tag_name = 'v3.0.0' })
                }

                $token = ConvertTo-SecureString -String 'test' -AsPlainText -Force
                $result = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC' -Token $token

                $result | Should -HaveCount 101
                $result[-1] | Should -Be '3.0.0'
                Should -Invoke -CommandName Invoke-RestMethod -Times 2 -Exactly -ParameterFilter {
                    $Headers.Authorization -eq 'Bearer test'
                }
            }
        }

        It 'Should authenticate only when a token is given' {
            InModuleScope -ScriptBlock {
                Mock -CommandName Invoke-RestMethod -MockWith { [PSCustomObject]@{ tag_name = 'v3.1.0' } }
                $token = ConvertTo-SecureString -String 'test' -AsPlainText -Force

                $null = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC'
                Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter { $null -eq $Headers }

                $null = Get-GitHubReleaseVersion -Organization 'PowerShell' -Repository 'DSC' -Token $token
                Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    $Headers.Authorization -eq 'Bearer test'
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
