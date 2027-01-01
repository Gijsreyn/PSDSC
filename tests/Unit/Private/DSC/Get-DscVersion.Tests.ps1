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

Describe 'Get-DscVersion' -Tag Private, Unit {
    BeforeEach {
        InModuleScope -ScriptBlock { $script:availableDscVersions = $null }
    }

    AfterAll {
        InModuleScope -ScriptBlock { $script:availableDscVersions = $null }
    }

    Context 'When GitHub returns the versions' {
        BeforeAll {
            Mock -CommandName 'Get-GithubReleaseVersion' -MockWith { '3.1.0', '3.0.0' }
        }

        It 'Should return the versions of the DSC repository' {
            InModuleScope -ScriptBlock {
                Get-DscVersion -UseGitHub | Should -Be @('3.1.0', '3.0.0')
            }

            Should -Invoke -CommandName 'Get-GithubReleaseVersion' -Times 1 -Exactly -ParameterFilter {
                $Organization -eq 'PowerShell' -and $Repository -eq 'DSC' -and $null -eq $Token
            }
        }

        It 'Should look up the versions only once' {
            InModuleScope -ScriptBlock {
                $null = Get-DscVersion -UseGitHub
                Get-DscVersion -UseGitHub | Should -Be @('3.1.0', '3.0.0')
            }

            Should -Invoke -CommandName 'Get-GithubReleaseVersion' -Times 1 -Exactly
        }

        It 'Should pass the token along' {
            InModuleScope -ScriptBlock {
                $token = ConvertTo-SecureString -String 'test' -AsPlainText -Force
                $null = Get-DscVersion -UseGitHub -Token $token
            }

            Should -Invoke -CommandName 'Get-GithubReleaseVersion' -Times 1 -Exactly -ParameterFilter { $null -ne $Token }
        }

        It 'Should not call GitHub without -UseGitHub' {
            InModuleScope -ScriptBlock {
                Get-DscVersion | Should -BeNullOrEmpty
            }

            Should -Invoke -CommandName 'Get-GithubReleaseVersion' -Times 0 -Exactly
        }
    }

    Context 'When the lookup fails' {
        BeforeAll {
            Mock -CommandName 'Get-GithubReleaseVersion' -MockWith { throw 'rate limit' }
        }

        It 'Should return nothing and try again on the next call' {
            InModuleScope -ScriptBlock {
                Get-DscVersion -UseGitHub | Should -BeNullOrEmpty
                Get-DscVersion -UseGitHub | Should -BeNullOrEmpty
            }

            Should -Invoke -CommandName 'Get-GithubReleaseVersion' -Times 2 -Exactly
        }
    }
}
