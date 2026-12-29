Feature: The command line

  Scenario: Asking for the version
    When I run "lazyjust --version"
    Then the exit code is 0
    And stdout contains "lazyjust "

  Scenario Outline: A mistake in the arguments is explained
    When I run "lazyjust <arguments>"
    Then the exit code is 2
    And stdout is empty
    And stderr contains "error: <message>"
    And stderr contains "try '--help'"

    Examples:
      | arguments          | message                                                       |
      | --bogus            | unexpected argument '--bogus'                                 |
      | --justfile         | a value is required for '--justfile'                          |
      | --list-mode some   | invalid value 'some' for '--list-mode': use active or all     |
      | config             | 'config' needs a command: path or init                        |

  Scenario: just is not installed
    Given just is not installed
    When I run "lazyjust"
    Then the exit code is 2
    And stderr contains "`just` binary not found on PATH"

  Scenario: The output is not a terminal
    When I run "lazyjust"
    Then the exit code is 1
    And stderr contains "lazyjust needs a terminal"
