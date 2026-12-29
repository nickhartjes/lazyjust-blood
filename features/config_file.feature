Feature: The config file

  Scenario: Creating it
    When I run "lazyjust config init"
    Then the exit code is 0
    And stdout contains "lazyjust/config.toml"
    And the config file contains "[ui]"

  Scenario: Asking where it is does not create it
    When I run "lazyjust config path"
    Then the exit code is 0
    And stdout contains "lazyjust/config.toml"
    And there is no config file

  Scenario: An existing one is never overwritten
    Given the config file:
      """
      [ui]
      theme = "nord"
      """
    When I run "lazyjust config init"
    Then the exit code is 1
    And stderr contains "refusing to overwrite"
    And the config file is:
      """
      [ui]
      theme = "nord"
      """
