# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

# These tests are dedicated to test the required USER functionality of TypeDB drivers. The files in this package
# can be used to test any client application which aims to support all the operations presented in this file for the
# complete user experience. The following steps are suitable and strongly recommended for both CORE and CLOUD drivers.
# NOTE: for complete guarantees, all the drivers are also expected to cover the `connection` package.

#noinspection CucumberUndefinedStep
Feature: Driver User

  Scenario: Users can be created and deleted, connection is only available for existing users
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    Then connection has 1 user
    Then get all users contains: admin
    Then get all users does not contain: user
    When create user with username 'user', password 'password'
    When create user with username 'user2', password 'password2'
    When create user with username 'user3', password 'password3'
    Then get all users contains: user
    Then get all users contains: user2
    Then get all users contains: user3
    When delete user: user2
    Then get all users contains: user
    Then get all users does not contain: user2
    Then get all users contains: user3
    Then connection has 3 user
    Then get all users:
      | admin |
      | user  |
      | user3 |
    When connection closes
    Then connection opens with username 'user2', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user2', password 'password2'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user2', password 'password3'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'password2'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'password3'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'password'
    When connection closes
    Then connection opens with username 'user3', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user3', password 'password3'
    When connection closes
    Then connection opens with username 'admin', password 'password2'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'admin', password 'password3'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'admin', password 'password'
    When delete user: user
    Then get all users does not contain: user


  Scenario Outline: User names can contain valid identifier characters, the validation is case-sensitive (<name>)
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username '<name>', password 'password'
    Then get user(<name>) get name: <name>
    Then get all users contains: <name>
    Then get all users does not contain: <wrong-name>
    Then get all users:
      | admin  |
      | <name> |
    Then get user(<name>) get name: <name>
    When connection closes

    Then connection opens with username '<wrong-name>', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username '<name>', password 'password'
    Examples:
      | name                                                                  | wrong-name |
      | bob                                                                   | BoB        |
      | BoB                                                                   | Bob        |
      | Bob                                                                   | bob        |
      | cAn-be_Like-that_WITH-a_pretty-looooooooooooong_name-and·even‿a·smile | c          |
      | 資料庫                                                                | 資料       |


  Scenario Outline: Cannot create user with an emoji in its name (<name>)
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username '<name>', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then get all users does not contain: <name>
    When connection closes
    Then connection opens with username '<name>', password 'password'; fails with a message containing: "Invalid credential supplied"
    Examples:
      | name           |
      # TODO: TS can't parse quotes in string
      # | ??(!@(**('"'£" |
      | ·‿·            |
      | 😎       |
      | my😎user |


  Scenario Outline: User passwords can contain any UTF symbols, the validation is case-sensitive (<pass>)
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password '<pass>'
    When connection closes

    Then connection opens with username 'user', password '<wrong-pass>'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password '<pass>'
    Examples:
      | pass                                                                  | wrong-pass      |
      | bob                                                                   | BoB             |
      | BoB                                                                   | Bob             |
      | Bob                                                                   | bob             |
      | cAn-be_Like-that_WITH-a_pretty-looooooooooooong_name-and·even‿a·smile | c               |
      # TODO: TS can't parse quotes in string
      # | ?(!@(**('"'£"                                                         | ?(!@(**('\"'£\" |
      | 資料庫                                                                | 資料            |
      | ·‿·                                                                   | =)              |
      | 😎                                                                    | B)              |


  Scenario: User cannot be created multiple times
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    Then create user with username 'user', password 'password'; fails with a message containing: "User already exists"
    Then create user with username 'user', password 'new-password'; fails with a message containing: "User already exists"
    Then create user with username 'admin', password 'password'; fails with a message containing: "User already exists"
    Then create user with username 'admin', password 'new-password'; fails with a message containing: "User already exists"


  Scenario: User can be created after deletion
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    When delete user: user
    When connection closes
    Then connection opens with username 'user', password 'password'; fails with a message containing: "Invalid credential supplied"

    Given connection opens with username 'admin', password 'password'
    Then create user with username 'user', password 'password'
    When delete user: user
    Then create user with username 'user', password 'new-password'
    When connection closes

    Then connection opens with username 'user', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'new-password'


  Scenario: Admin user cannot be deleted
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    Then delete user: admin; fails with a message containing: "Default user cannot be deleted"
    When create user with username 'user', password 'password'
    Then delete user: admin; fails with a message containing: "Default user cannot be deleted"
    Then delete user: user
    When create user with username 'user2', password 'password'
    When connection closes

    When connection opens with username 'user2', password 'password'
    Then delete user: admin; fails with a message containing: "The user 'user2' does not have the required permission"


  Scenario: User cannot be deleted multiple times
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    When delete user: user
    Then delete user: user; fails with a message containing: "User not found"
    Then delete user: user2; fails with a message containing: "User not found"
    Then delete user: surely-non-existing-user; fails with a message containing: "User not found"


  Scenario: Updating the password of a non-existent user fails
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    Then get user(surely-non-existing-user) update password to 'anything'; fails with a message containing: "User not found"


    # TODO: Not sure if it's correct, may be implemented differently
  Scenario: User's name is retrievable only by admin
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    When create user with username 'user2', password 'password'
    Then get user(user) get name: user
    Then get user(user2) get name: user2
    Then get user(admin) get name: admin
    When connection closes

    When connection opens with username 'user', password 'password'
    Then get user(user) get name: user
    Then get user: user2; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user: admin; fails with a message containing: "The user 'user' does not have the required permission"


  Scenario: All users are retrievable only by admin
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    When create user with username 'user2', password 'password'
    Then get all users:
      | admin |
      | user  |
      | user2 |
    When connection closes

    When connection opens with username 'user', password 'password'
    Then get all users; fails with a message containing: "The user 'user' does not have the required permission"


  Scenario: Users can be created only by admin
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    Then create user with username 'user', password 'password'
    Then create user with username 'user2', password 'password'
    When connection closes

    When connection opens with username 'user', password 'password'
    Then create user with username 'user3', password 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then create user with username 'user2', password 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then create user with username 'user', password 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    When connection closes

    When connection opens with username 'admin', password 'password'
    Then create user with username 'user3', password 'password'
    Then get all users:
      | admin |
      | user  |
      | user2 |
      | user3 |


  Scenario: Users can be deleted only by admin
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    When create user with username 'user2', password 'password'
    When create user with username 'user3', password 'password'
    When create user with username 'user4', password 'password'
    When create user with username 'user5', password 'password'
    Then delete user: user4
    When connection closes

    When connection opens with username 'user', password 'password'
    Then delete user: user5; fails with a message containing: "The user 'user' does not have the required permission"
    Then delete user: user4; fails with a message containing: "The user 'user' does not have the required permission"
    When connection closes

    When connection opens with username 'admin', password 'password'
    Then delete user: user5

  # TODO: Describe what happens to already connected users. Use 'in background' for testing (maybe for driver.feature)
  Scenario: User's password can be changed through user only by admin or by this user
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'user', password 'password'
    Given create user with username 'user2', password 'password2'

    When get user(user) update password to 'password'
    When connection closes
    Then connection opens with username 'user', password 'password'
    When connection closes

    When connection opens with username 'admin', password 'password'
    When get user(user) update password to 'new-password'
    When connection closes
    Then connection opens with username 'admin', password 'new-password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'password'; fails with a message containing: "Invalid credential supplied"

    Then connection opens with username 'user', password 'new-password'
    Then get user(admin) update password to 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user(admin) update password to 'new-password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user(admin) update password to 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user(user2) update password to 'new-password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user(user2) update password to 'password'; fails with a message containing: "The user 'user' does not have the required permission"
    Then get user(user) update password to 'password'
    Then connection closes

    Then connection opens with username 'admin', password 'new-password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user2', password 'new-password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'new-password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'user', password 'password'
    Then connection closes

    When connection opens with username 'admin', password 'password'
    Then get user(admin) update password to 'new-password'
    Then connection closes
    Then connection opens with username 'admin', password 'password'; fails with a message containing: "Invalid credential supplied"
    Then connection opens with username 'admin', password 'new-password'
    Then connection opens with username 'admin', password 'new-password'
    Then get user(admin) update password to 'password'


  Scenario: Connected username is retrievable
    Given typedb starts
    Given connection opens with username 'admin', password 'password'
    When create user with username 'user', password 'password'
    Then get current username: admin
    When connection closes
    When connection opens with username 'user', password 'password'
    Then get current username: user


  ###############
  # PERMISSIONS #
  ###############
  Scenario: A user must have the "manage-users" permission to create or delete a user
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'user-enf-mu', password 'password'
    Given create user with username 'user-enf-mu-deleteme', password 'password'
    Given connection closes

    Given connection opens with username 'user-enf-mu', password 'password'
    Then create user with username 'user-enf-mu-createme', password 'newpassword'; fails with a message containing: "The user 'user-enf-mu' does not have the required permission"
    Then delete user: 'user-enf-mu-deleteme'; fails with a message containing: "The user 'user-enf-mu' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given grant user 'user-enf-mu' permission: manage-users
    Given connection closes

    Given connection opens with username 'user-enf-mu', password 'password'
    Then create user with username 'user-enf-mu-createme', password 'newpassword'
    Then delete user: user-enf-mu-deleteme
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given ungrant user 'user-enf-mu' permission: manage-users
    Given connection closes

    Given connection opens with username 'user-enf-mu', password 'password'
    Then create user with username 'user-enf-mu-createme-1', password 'newpassword'; fails with a message containing: "The user 'user-enf-mu' does not have the required permission"
    Then delete user: user-enf-mu-createme; fails with a message containing: "The user 'user-enf-mu' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given delete user: user-enf-mu-createme
    Given delete user: user-enf-mu
    Given connection closes


  Scenario: A user must have the "manage-databases" permission to create or delete a database
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'user-enf-mdb', password 'password'
    Given connection closes

    Given connection opens with username 'user-enf-mdb', password 'password'
    Then connection create database: db-enf-mdb; fails with a message containing: "The user 'user-enf-mdb' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given grant user 'user-enf-mdb' permission: manage-databases
    Given connection closes

    Given connection opens with username 'user-enf-mdb', password 'password'
    Then connection create database: db-enf-mdb
    Then connection delete database: db-enf-mdb
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given ungrant user 'user-enf-mdb' permission: manage-databases
    Given connection closes

    Given connection opens with username 'user-enf-mdb', password 'password'
    Then connection create database: db-enf-mdb; fails with a message containing: "The user 'user-enf-mdb' does not have the required permission"
    Given connection closes


  Scenario: A user must have the "manage-permissions" permission to grant or revoke permissions
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'user-enf-gp', password 'password'
    Given create user with username 'user-enf-gp-target', password 'password'
    Given connection closes

    Given connection opens with username 'user-enf-gp', password 'password'
    Then grant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given grant user 'user-enf-gp' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-enf-gp', password 'password'
    Then grant user 'user-enf-gp-target' permission: manage-databases
    Then ungrant user 'user-enf-gp-target' permission: manage-databases
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given ungrant user 'user-enf-gp' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-enf-gp', password 'password'
    Then grant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp' does not have the required permission"
    Given connection closes


  Scenario: A user must have the "transaction-read" permission to open a read transaction
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
    Given create user with username 'user-enf-tr', password 'password'
    Given connection closes

    Given connection opens with username 'user-enf-tr', password 'password'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-tr' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given grant user 'user-enf-tr' permission: transaction-read:mydb
    Given connection closes

    Given connection opens with username 'user-enf-tr', password 'password'
    Then connection open read transaction for database: mydb
    Then transaction closes
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given ungrant user 'user-enf-tr' permission: transaction-read:mydb
    Given connection closes

    Given connection opens with username 'user-enf-tr', password 'password'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-tr' does not have the required permission"
    Given connection closes


  Scenario: A user must have the "transaction-write" permission to open a write transaction
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
    Given create user with username 'user-enf-tw', password 'password'
    Given connection closes

    Given connection opens with username 'user-enf-tw', password 'password'
    Then connection open write transaction for database: mydb; fails with a message containing: "The user 'user-enf-tw' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given grant user 'user-enf-tw' permission: transaction-write:mydb
    Given connection closes

    Given connection opens with username 'user-enf-tw', password 'password'
    Then connection open write transaction for database: mydb
    Then transaction commits
    Given connection closes

    Given connection opens with username 'admin', password 'password'
    Given ungrant user 'user-enf-tw' permission: transaction-write:mydb
    Given connection closes

    Given connection opens with username 'user-enf-tw', password 'password'
    Then connection open write transaction for database: mydb; fails with a message containing: "The user 'user-enf-tw' does not have the required permission"
    Given connection closes


  # --- User groups ---

  Scenario: A user group can be created, have members added and removed, then be deleted
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'ug-alice', password 'password'
    Given create user with username 'ug-bob', password 'password'

    When create user group: ug-analysts
    When add user 'ug-alice' to user group 'ug-analysts'
    When add user 'ug-bob' to user group 'ug-analysts'
    When remove user 'ug-alice' from user group 'ug-analysts'
    When delete user group: ug-analysts
    Given connection closes


  # --- Permissions granted to a group are effective for its members ---

  Scenario: A group member inherits the manage-databases server permission; a non-member does not
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given create user with username 'ug-mdb-user-yes', password 'password'
    Given create user with username 'ug-mdb-user-no', password 'password'
    Given create user group: ug-mdb-admins
    Given add user 'ug-mdb-user-yes' to user group 'ug-mdb-admins'
    Given grant user group 'ug-mdb-admins' permission: manage-databases
    Given connection closes

    Given connection opens with username 'ug-mdb-user-no', password 'password'
    Then connection create database: no-db; fails with a message containing: "The user 'ug-mdb-user-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'ug-mdb-user-yes', password 'password'
    Then connection create database: yes-db
    Then connection delete database: yes-db
    Given connection closes


  Scenario: A group member inherits the transaction-read database permission; a non-member does not
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
    Given create user with username 'ug-tr-user-yes', password 'password'
    Given create user with username 'ug-tr-user-no', password 'password'
    Given create user group: ug-tr-readers
    Given add user 'ug-tr-user-yes' to user group 'ug-tr-readers'
    Given grant user group 'ug-tr-readers' permission: transaction-read:mydb
    Given connection closes

    Given connection opens with username 'ug-tr-user-no', password 'password'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'ug-tr-user-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'ug-tr-user-yes', password 'password'
    Then connection open read transaction for database: mydb
    Then get answers of typeql read query
      """
      match let $x = 1;
      """
    Then answer size is: 1
    Then transaction closes
    Given connection closes


  Scenario: A user loses inherited permissions when removed from the group
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
    Given create user with username 'ug-removal-alice', password 'password'
    Given create user group: ug-removal-readers
    Given add user 'ug-removal-alice' to user group 'ug-removal-readers'
    Given grant user group 'ug-removal-readers' permission: transaction-read:mydb
    Given connection closes

    Given connection opens with username 'ug-removal-alice', password 'password'
    Then connection open read transaction for database: mydb
    Then transaction closes
    Given connection closes

    Given connection opens with default authentication
    When remove user 'ug-removal-alice' from user group 'ug-removal-readers'
    Given connection closes

    Given connection opens with username 'ug-removal-alice', password 'password'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'ug-removal-alice' does not have the required permission"
    Given connection closes


  # --- Active connections reflect permission changes ---
  # The connection is kept open throughout, so these check that the server refreshes its cached permissions for the connection.

  Scenario: Granting and revoking permissions is reflected in an active connection
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given create user with username 'user-live-grant', password 'password'
    Given grant user 'user-live-grant' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-live-grant', password 'password'
    # Populate the cached server & database permissions
    Then connection create database: db-live; fails with a message containing: "The user 'user-live-grant' does not have the required permission"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-live-grant' does not have the required permission"

    When grant user 'user-live-grant' permission: manage-databases
    When grant user 'user-live-grant' permission: transaction-read:mydb
    Then connection create database: db-live
    Then connection open read transaction for database: mydb
    Then transaction closes

    When ungrant user 'user-live-grant' permission: manage-databases
    When ungrant user 'user-live-grant' permission: transaction-read:mydb
    Then connection delete database: db-live; fails with a message containing: "The user 'user-live-grant' does not have the required permission"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-live-grant' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'


  Scenario: Adding and removing a user from a group is reflected in an active connection
    Given typedb starts

    Given connection opens with username 'admin', password 'password'
    Given connection create database: mydb
    Given create user with username 'user-live-group', password 'password'
    Given grant user 'user-live-group' permission: manage-permissions
    Given create user group: ug-live-readers
    Given grant user group 'ug-live-readers' permission: transaction-read:mydb
    Given connection closes

    Given connection opens with username 'user-live-group', password 'password'
    # Populate the cached database permissions
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-live-group' does not have the required permission"

    When add user 'user-live-group' to user group 'ug-live-readers'
    Then connection open read transaction for database: mydb
    Then transaction closes

    When remove user 'user-live-group' from user group 'ug-live-readers'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-live-group' does not have the required permission"
    Given connection closes

    Given connection opens with username 'admin', password 'password'


  ##################
  # CONFIG OPTIONS #
  ##################

# TODO: Uncomment when config for password policy is introduced

#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum length
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.complexity.min-length|5|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    Then create user with username 'user2', password 'passw'
#    Then create user with username 'user3', password 'pass'; fails with a message containing: "Invalid credential supplied"


#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum number of lowercase characters
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.complexity.min-lowercase|2|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    Then create user with username 'user2', password 'paSSWORD'
#    Then create user with username 'user3', password 'PASSWORD'; fails with a message containing: "Invalid credential supplied"


#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum number of uppercase characters
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.complexity.min-uppercase|2|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    Then create user with username 'user2', password 'PAssword'
#    Then create user with username 'user3', password 'password'; fails with a message containing: "Invalid credential supplied"


#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum number of numeric characters
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.complexity.min-numeric|2|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'789
#    Then create user with username 'user2', password 'PASSWORD78'
#    Then create user with username 'user3', password 'PASSWORD7'; fails with a message containing: "Invalid credential supplied"


#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum number of special characters
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.complexity.min-special|2|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'!@£
#    Then create user with username 'user2', password 'PASSWORD&('
#    Then create user with username 'user3', password 'PASSWORD)'; fails with a message containing: "Invalid credential supplied"


#  @ignore-typedb-driver
#  Scenario: User passwords must comply with the minimum number of different characters
#    Given typedb has configuration
#      |server.authentication.password-policy.complexity.enable|true|
#      |server.authentication.password-policy.min-chars-different|4|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    When connection closes
#    When connection opens with username 'user', password 'password'
#    Then connection user update password from 'password' to 'new-password'
#    When connection closes
#    Then connection opens with username 'user', password 'new-password'
#    Then connection user update password from 'new-password' to 'bad-password'; fails with a message containing: "Invalid credential supplied"
#    Then connection user update password from 'new-password' to 'even-newer-password'
#    When connection closes
#    When connection opens with username 'user', password 'even-newer-password'


#  @ignore-typedb-driver
#  Scenario: User passwords must be unique for a certain history size
#    Given typedb has configuration
#      |server.authentication.password-policy.unique-history-size|2|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    When connection closes
#    When connection opens with username 'user', password 'password'
#    Then connection user update password from 'password' to 'password'; fails with a message containing: "Invalid credential supplied"
#    Then connection user update password from 'password' to 'new-password'
#    When connection closes
#    When connection opens with username 'user', password 'new-password'
#    Then connection user update password from 'new-password' to 'password'; fails with a message containing: "Invalid credential supplied"
#    When connection closes
#    When connection opens with username 'user', password 'new-password'
#    Then connection user update password from 'new-password' to 'newer-password'
#    When connection closes
#    When connection opens with username user, password newer-password
#    Then connection user update password from 'newer-password' to 'newest-password
#    When connection opens with username user, password newest-password
#    Then connection user update password from 'newest-password' to 'password'


#  @ignore-typedb-driver
#  Scenario: User can check their own password expiration seconds
#    Given typedb has configuration
#      |server.authentication.password-policy.expiration.enable|true|
#      |server.authentication.password-policy.expiration.min-duration|0s|
#      |server.authentication.password-policy.expiration.max-duration|5d|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    When connection closes
#    When connection opens with username 'user', password 'password'
#    Then connection user get expiry-seconds exists


#  @ignore-typedb-driver
#  Scenario: User passwords expire
#    Given typedb has configuration
#      |server.authentication.password-policy.expiration.enable|true|
#      |server.authentication.password-policy.expiration.min-duration|0s|
#      |server.authentication.password-policy.expiration.max-duration|5s|
#    Given typedb starts
#    Given connection opens with username 'admin', password 'password'
#    Then create user with username 'user', password 'password'
#    When connection closes
#    When wait 5 seconds
#    Then connection opens with username 'user', password 'password'; fails with a message containing: "Invalid credential supplied"
