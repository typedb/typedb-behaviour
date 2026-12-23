# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

#noinspection CucumberUndefinedStep

Feature: Assigning permissions & RBAC roles

  Background:
    Given typedb starts
    Given connection opens with default authentication
    Given connection is open: true
    Given connection has 0 databases
    Given connection create database: typedb


  # --- Granting permissions ---

  Scenario Outline: Users can be assigned the global '<has-permission>' permission
    Given create user with username '<user>', password 'mypassword'

    When grant user '<user>' permission: <has-permission>
    Then user '<user>' has permission: <has-permission>
    Then user '<user>' does not have permission: <doesnt-have-1>
    Then user '<user>' does not have permission: <doesnt-have-2>

    Examples:
      | user       | has-permission     | doesnt-have-1    | doesnt-have-2      |
      | user-gp-mu | manage-users       | manage-databases | manage-permissions |
      | user-gp-md | manage-databases   | manage-users     | manage-permissions |
      | user-gp-gp | manage-permissions | manage-users     | manage-databases   |


  Scenario Outline: Users can be assigned the '<permission>' permission on a specific database
    Given connection create database: mydb

    Given create user with username '<user>', password 'mypassword'
    When grant user '<user>' permission: <permission>:<database>
    Then user '<user>' has permission: <permission>:<database>
    Then user '<user>' <may-have-other> permission: <other-permission>:<database>

    Examples:
      | user          | database | permission         | may-have-other | other-permission   |
      | user-dp-tr-tw | mydb     | transaction-read   | does not have  | transaction-write  |
      | user-dp-tr-ts | mydb     | transaction-read   | does not have  | transaction-schema |
      | user-dp-tr-mr | mydb     | transaction-read   | does not have  | manage-roles       |

      | user-dp-tw-tr | mydb     | transaction-write  | has            | transaction-read   |
      | user-dp-tw-ts | mydb     | transaction-write  | does not have  | transaction-schema |
      | user-dp-tw-mr | mydb     | transaction-write  | does not have  | manage-roles       |

      | user-dp-ts-tr | mydb     | transaction-schema | has            | transaction-read   |
      | user-dp-ts-tw | mydb     | transaction-schema | has            | transaction-write  |
      | user-dp-ts-mr | mydb     | transaction-schema | does not have  | manage-roles       |

      | user-dp-mr-tr | mydb     | manage-roles       | does not have  | transaction-read   |
      | user-dp-mr-tw | mydb     | manage-roles       | does not have  | transaction-write  |
      | user-dp-mr-ts | mydb     | manage-roles       | does not have  | transaction-schema |


  Scenario: Granting a server, database, or role permission to a non-existent user fails
    Given connection create database: mydb
    Then grant user 'nonexistent-user' permission: manage-users; fails with a message containing: "The grantee 'user:nonexistent-user' was not found"
    Then grant user 'nonexistent-user' permission: transaction-read:mydb; fails with a message containing: "The grantee 'user:nonexistent-user' was not found"


  Scenario: Granting the same permission twice is idempotent
    Given connection create database: mydb

    Given create user with username 'user-idempotent', password 'mypassword'
    When grant user 'user-idempotent' permission: transaction-read:mydb
    When grant user 'user-idempotent' permission: transaction-read:mydb
    Then user 'user-idempotent' has permission: transaction-read:mydb


  Scenario: Database permissions are scoped to their database and do not apply to other databases
    Given connection create database: db-one
    Given connection create database: db-two

    Given create user with username 'user-cross-db', password 'mypassword'
    When grant user 'user-cross-db' permission: transaction-read:db-one
    When grant user 'user-cross-db' permission: manage-roles:db-two

    Then user 'user-cross-db' has permission: transaction-read:db-one
    Then user 'user-cross-db' does not have permission: transaction-read:db-two

    Then user 'user-cross-db' has permission: manage-roles:db-two
    Then user 'user-cross-db' does not have permission: manage-roles:db-one


  # --- Revoking permissions ---

  Scenario Outline: Revoking a global '<permission>' permission removes it without affecting others
    Given create user with username '<user>', password 'mypassword'
    Given grant user '<user>' permission: <permission>

    When ungrant user '<user>' permission: <permission>
    Then user '<user>' does not have permission: <permission>

    Examples:
      | user          | permission         |
      | user-rv-gp-mu | manage-users       |
      | user-rv-gp-md | manage-databases   |
      | user-rv-gp-gp | manage-permissions |


  Scenario: Revoking a database-scoped permission removes it without affecting other permissions
    Given connection create database: mydb
    Given connection create database: otherdb

    Given create user with username 'user-rv-dp', password 'mypassword'
    Given grant user 'user-rv-dp' permission: transaction-read:mydb
    Given grant user 'user-rv-dp' permission: transaction-read:otherdb
    Given grant user 'user-rv-dp' permission: manage-roles:mydb

    When ungrant user 'user-rv-dp' permission: transaction-read:mydb
    Then user 'user-rv-dp' does not have permission: transaction-read:mydb
    Then user 'user-rv-dp' has permission: transaction-read:otherdb
    Then user 'user-rv-dp' has permission: manage-roles:mydb


  # --- Effective permissions ---
  # These check what the server resolves a user's permissions to, without acting as that user.
  Scenario: Permissions granted by a user with manage-permissions take effect, and a failed grant changes nothing
    Given connection create database: mydb
    Given create user with username 'user-eff-gp-yes', password 'mypassword'
    Given create user with username 'user-eff-gp-no', password 'mypassword'
    Given create user with username 'user-eff-gp-target', password 'mypassword'
    Given grant user 'user-eff-gp-yes' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-eff-gp-no', password 'mypassword'
    Then grant user 'user-eff-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-eff-gp-no' does not have the required permission"
    Then grant user 'user-eff-gp-target' permission: transaction-read:mydb; fails with a message containing: "The user 'user-eff-gp-no' does not have the required permission"
    Given connection closes
    Then user 'user-eff-gp-target' does not have permission: manage-databases
    Then user 'user-eff-gp-target' does not have permission: transaction-read:mydb

    Given connection opens with username 'user-eff-gp-yes', password 'mypassword'
    When grant user 'user-eff-gp-target' permission: manage-databases
    When grant user 'user-eff-gp-target' permission: transaction-read:mydb
    Then user 'user-eff-gp-target' has permission: manage-databases
    Then user 'user-eff-gp-target' has permission: transaction-read:mydb

    When ungrant user 'user-eff-gp-target' permission: manage-databases
    When ungrant user 'user-eff-gp-target' permission: transaction-read:mydb
    Then user 'user-eff-gp-target' does not have permission: manage-databases
    Then user 'user-eff-gp-target' does not have permission: transaction-read:mydb
    Given connection closes


  Scenario: A super admin has every permission, and loses them when super admin is revoked
    Given connection create database: mydb
    Given create user with username 'user-eff-sa', password 'mypassword'
    Then user 'user-eff-sa' does not have permission: super-admin
    Then user 'user-eff-sa' does not have permission: manage-databases
    Then user 'user-eff-sa' does not have permission: transaction-read:mydb

    When grant user 'user-eff-sa' permission: super-admin
    Then user 'user-eff-sa' has permission: super-admin
    Then user 'user-eff-sa' has permission: manage-users
    Then user 'user-eff-sa' has permission: manage-databases
    Then user 'user-eff-sa' has permission: manage-permissions
    Then user 'user-eff-sa' has permission: transaction-read:mydb
    Then user 'user-eff-sa' has permission: transaction-write:mydb
    Then user 'user-eff-sa' has permission: transaction-schema:mydb
    Then user 'user-eff-sa' has permission: manage-roles:mydb

    When ungrant user 'user-eff-sa' permission: super-admin
    Then user 'user-eff-sa' does not have permission: super-admin
    Then user 'user-eff-sa' does not have permission: manage-databases
    Then user 'user-eff-sa' does not have permission: transaction-read:mydb


  Scenario: A ce-admin has every permission except manage-permissions, and loses them when ce-admin is revoked
    Given connection create database: mydb
    Given create user with username 'user-eff-ce', password 'mypassword'
    Then user 'user-eff-ce' does not have permission: ce-admin

    When grant user 'user-eff-ce' permission: ce-admin
    Then user 'user-eff-ce' has permission: ce-admin
    Then user 'user-eff-ce' does not have permission: super-admin
    Then user 'user-eff-ce' has permission: manage-users
    Then user 'user-eff-ce' has permission: manage-databases
    Then user 'user-eff-ce' does not have permission: manage-permissions
    Then user 'user-eff-ce' has permission: transaction-read:mydb
    Then user 'user-eff-ce' has permission: transaction-write:mydb
    Then user 'user-eff-ce' has permission: transaction-schema:mydb
    Then user 'user-eff-ce' has permission: manage-roles:mydb

    When ungrant user 'user-eff-ce' permission: ce-admin
    Then user 'user-eff-ce' does not have permission: ce-admin
    Then user 'user-eff-ce' does not have permission: manage-databases
    Then user 'user-eff-ce' does not have permission: transaction-read:mydb


  Scenario: The default user is always a super admin
    Then user 'admin' has permission: super-admin
    Then ungrant user 'admin' permission: super-admin; fails with a message containing: "The default user must remain a super admin"
    Then user 'admin' has permission: super-admin


  Scenario: Group members inherit the group's permissions until removed; non-members never do
    Given connection create database: mydb
    Given create user with username 'ug-eff-member', password 'password'
    Given create user with username 'ug-eff-non-member', password 'password'
    Given create user group: ug-eff
    Given add user 'ug-eff-member' to user group 'ug-eff'
    When grant user group 'ug-eff' permission: manage-databases
    When grant user group 'ug-eff' permission: transaction-read:mydb
    Then user 'ug-eff-member' has permission: manage-databases
    Then user 'ug-eff-member' has permission: transaction-read:mydb
    Then user 'ug-eff-non-member' does not have permission: manage-databases
    Then user 'ug-eff-non-member' does not have permission: transaction-read:mydb

    When remove user 'ug-eff-member' from user group 'ug-eff'
    Then user 'ug-eff-member' does not have permission: manage-databases
    Then user 'ug-eff-member' does not have permission: transaction-read:mydb


  # --- Enforcement: granting permissions ---
  Scenario: A user must have the "manage-permissions" permission to grant or revoke permissions
    Given connection create database: mydb
    Given create user with username 'user-enf-gp-yes', password 'mypassword'
    Given create user with username 'user-enf-gp-no', password 'mypassword'
    Given create user with username 'user-enf-gp-target', password 'mypassword'
    Given grant user 'user-enf-gp-yes' permission: manage-permissions
    Given connection closes

    # grant failure
    Given connection opens with username 'user-enf-gp-no', password 'mypassword'
    Then grant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp-no' does not have the required permission"
    Then grant user 'user-enf-gp-target' permission: transaction-read:mydb; fails with a message containing: "The user 'user-enf-gp-no' does not have the required permission"
    Given connection closes

    # test failure
    Given connection opens with username 'user-enf-gp-target', password 'mypassword'
    Then connection create database: db-enf-gp-createme; fails with a message containing: "The user 'user-enf-gp-target' does not have the required permission"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-gp-target' does not have the required permission"
    Given connection closes

    # grant success
    Given connection opens with username 'user-enf-gp-yes', password 'mypassword'
    Then grant user 'user-enf-gp-target' permission: manage-databases
    Then grant user 'user-enf-gp-target' permission: transaction-read:mydb
    Given connection closes

    # test success
    Given connection opens with username 'user-enf-gp-target', password 'mypassword'
    Then connection create database: db-enf-gp-createme
    Then connection open read transaction for database: mydb
    Then transaction closes
    Given connection closes

    # revoke failure
    Given connection opens with username 'user-enf-gp-no', password 'mypassword'
    Then ungrant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp-no' does not have the required permission"
    Then ungrant user 'user-enf-gp-target' permission: transaction-read:mydb; fails with a message containing: "The user 'user-enf-gp-no' does not have the required permission"
    Given connection closes

    # revoke success
    Given connection opens with username 'user-enf-gp-yes', password 'mypassword'
    Then ungrant user 'user-enf-gp-target' permission: manage-databases
    Then ungrant user 'user-enf-gp-target' permission: transaction-read:mydb
    Given connection closes

    # test-failure
    Given connection opens with username 'user-enf-gp-target', password 'mypassword'
    Then connection create database: db-enf-gp-createme-2; fails with a message containing: "The user 'user-enf-gp-target' does not have the required permission"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-gp-target' does not have the required permission"
    Given connection closes


  # --- Super admin ---
  Scenario: Only a super admin can grant or revoke super admin, and only to users
    Given create user with username 'user-sa-target', password 'mypassword'
    Given create user with username 'user-sa-mp', password 'mypassword'
    Given create user with username 'user-sa-other', password 'mypassword'
    Given create user group: ug-sa
    Given grant user 'user-sa-mp' permission: manage-permissions
    Then grant user group 'ug-sa' permission: super-admin; fails with a message containing: "Super admin can only be granted to or revoked from a user"
    Given connection closes

    # manage-permissions is not enough
    Given connection opens with username 'user-sa-mp', password 'mypassword'
    Then grant user 'user-sa-target' permission: super-admin; fails with a message containing: "The user 'user-sa-mp' does not have the required permission"
    Given connection closes

    Given connection opens with default authentication
    Then grant user 'user-sa-target' permission: super-admin
    Given connection closes

    # a newly made super admin can grant and revoke super admin too
    Given connection opens with username 'user-sa-target', password 'mypassword'
    Then grant user 'user-sa-other' permission: super-admin
    Then ungrant user 'user-sa-other' permission: super-admin
    Given connection closes

    # once revoked, the powers are gone
    Given connection opens with default authentication
    Then ungrant user 'user-sa-target' permission: super-admin
    Given connection closes
    Given connection opens with username 'user-sa-target', password 'mypassword'
    Then connection create database: db-sa-createme; fails with a message containing: "The user 'user-sa-target' does not have the required permission"
    Then grant user 'user-sa-other' permission: super-admin; fails with a message containing: "The user 'user-sa-target' does not have the required permission"
    Given connection closes


  Scenario: The default user cannot lose super admin
    Given create user with username 'user-sa-demoter', password 'mypassword'
    Then ungrant user 'admin' permission: super-admin; fails with a message containing: "The default user must remain a super admin"
    Given grant user 'user-sa-demoter' permission: super-admin
    Given connection closes

    Given connection opens with username 'user-sa-demoter', password 'mypassword'
    Then ungrant user 'admin' permission: super-admin; fails with a message containing: "The default user must remain a super admin"
    Given connection closes

    # still a super admin when logging in for real
    Given connection opens with username 'admin', password 'password'
    Then grant user 'user-sa-demoter' permission: manage-databases
    Given connection closes


  Scenario: Only a super admin can grant or revoke ce-admin, only to users, and never to a super admin
    Given create user with username 'user-ce-target', password 'mypassword'
    Given create user with username 'user-ce-mp', password 'mypassword'
    Given create user group: ug-ce
    Given grant user 'user-ce-mp' permission: manage-permissions
    Then grant user group 'ug-ce' permission: ce-admin; fails with a message containing: "can only be granted to or revoked from a user"
    Given connection closes

    # manage-permissions is not enough
    Given connection opens with username 'user-ce-mp', password 'mypassword'
    Then grant user 'user-ce-target' permission: ce-admin; fails with a message containing: "The user 'user-ce-mp' does not have the required permission"
    Given connection closes

    # a ce-admin cannot grant admin levels either
    Given connection opens with default authentication
    Then grant user 'user-ce-mp' permission: ce-admin
    Given connection closes
    Given connection opens with username 'user-ce-mp', password 'mypassword'
    Then grant user 'user-ce-target' permission: ce-admin; fails with a message containing: "The user 'user-ce-mp' does not have the required permission"
    Given connection closes

    # only the level a user holds can be revoked
    Given connection opens with default authentication
    Then ungrant user 'user-ce-target' permission: ce-admin; fails with a message containing: "does not have the admin level being revoked"
    Then ungrant user 'user-ce-mp' permission: super-admin; fails with a message containing: "does not have the admin level being revoked"
    Then user 'user-ce-mp' has permission: ce-admin

    # a ce-admin can be promoted, but a super admin cannot be granted ce-admin
    When grant user 'user-ce-mp' permission: super-admin
    Then user 'user-ce-mp' has permission: super-admin
    Then grant user 'user-ce-mp' permission: ce-admin; fails with a message containing: "A super admin cannot be granted ce-admin"
    Then ungrant user 'user-ce-mp' permission: ce-admin; fails with a message containing: "does not have the admin level being revoked"
    Then user 'user-ce-mp' has permission: super-admin
    Then grant user 'admin' permission: ce-admin; fails with a message containing: "The default user must remain a super admin"

    # revoking super admin leaves a regular user, not a ce-admin
    When ungrant user 'user-ce-mp' permission: super-admin
    Then user 'user-ce-mp' does not have permission: super-admin
    Then user 'user-ce-mp' does not have permission: ce-admin


  # --- Enforcement: user group management ---
  Scenario: Only a user with manage-permissions permission can create or delete user groups
    Given create user with username 'user-ugm-create-no', password 'mypassword'
    Given create user with username 'user-ugm-create-yes', password 'mypassword'
    Given grant user 'user-ugm-create-yes' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-ugm-create-no', password 'mypassword'
    Then create user group: analysts; fails with a message containing: "The user 'user-ugm-create-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-ugm-create-yes', password 'mypassword'
    Then create user group: analysts
    Then delete user group: analysts
    Given connection closes


  Scenario: Only a user with manage-permissions permission can add or remove group members
    Given create user with username 'alice', password 'mypassword'
    Given create user with username 'user-ugm-members-no', password 'mypassword'
    Given create user with username 'user-ugm-members-yes', password 'mypassword'
    Given create user group: analysts
    Given grant user 'user-ugm-members-yes' permission: manage-permissions
    Given connection closes

    Given connection opens with username 'user-ugm-members-no', password 'mypassword'
    Then add user 'alice' to user group 'analysts'; fails with a message containing: "The user 'user-ugm-members-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-ugm-members-yes', password 'mypassword'
    Then add user 'alice' to user group 'analysts'
    Then remove user 'alice' from user group 'analysts'
    Given connection closes


    # --- Creating and deleting groups ---

  Scenario: User groups can be created and deleted
    When create user group: ug-create-analysts
    Then get all user groups contains: ug-create-analysts
    Then get all user groups does not contain: ug-create-developers

    When create user group: ug-create-developers
    Then get all user groups contains: ug-create-analysts
    Then get all user groups contains: ug-create-developers

    When delete user group: ug-create-analysts
    Then get all user groups does not contain: ug-create-analysts
    Then get all user groups contains: ug-create-developers


  Scenario: Creating the same user group twice fails
    Given create user group: ug-create-twice
    Then create user group: ug-create-twice; fails with a message containing: "User group already exists"


  Scenario: Deleting a non-existent user group fails
    Then delete user group: nonexistent; fails with a message containing: "User group not found"


  # --- Group membership ---

  Scenario: Users can be added to and removed from user groups
    Given create user with username 'ug-member-alice', password 'password'
    Given create user with username 'ug-member-bob', password 'password'
    Given create user group: ug-member-analysts

    When add user 'ug-member-alice' to user group 'ug-member-analysts'
    Then get members of user group 'ug-member-analysts' contains: ug-member-alice
    Then get members of user group 'ug-member-analysts' does not contain: ug-member-bob
    Then get user groups of user 'ug-member-alice' contains: ug-member-analysts
    Then get user groups of user 'ug-member-bob' does not contain: ug-member-analysts

    When add user 'ug-member-bob' to user group 'ug-member-analysts'
    Then get members of user group 'ug-member-analysts' contains: ug-member-alice
    Then get members of user group 'ug-member-analysts' contains: ug-member-bob

    When remove user 'ug-member-alice' from user group 'ug-member-analysts'
    Then get members of user group 'ug-member-analysts' does not contain: ug-member-alice
    Then get members of user group 'ug-member-analysts' contains: ug-member-bob


  Scenario: Adding a user to a group they already belong to is idempotent
    Given create user with username 'ug-idempotent-user', password 'password'
    Given create user group: ug-idempotent-group
    Given add user 'ug-idempotent-user' to user group 'ug-idempotent-group'

    When add user 'ug-idempotent-user' to user group 'ug-idempotent-group'
    Then get members of user group 'ug-idempotent-group' contains: ug-idempotent-user


  Scenario: Removing a user from a group they do not belong to fails
    Given create user with username 'ug-remove-non-member-user', password 'password'
    Given create user group: ug-remove-non-member-group

    Then remove user 'ug-remove-non-member-user' from user group 'ug-remove-non-member-group'; fails with a message containing: "User is not a member of the group"


  Scenario: Adding a non-existent user to a group fails
    Given create user group: ug-remove-non-existent-group
    Then add user 'nonexistent' to user group 'ug-remove-non-existent-group'; fails with a message containing: "User not found"


  Scenario: Adding a user to a non-existent group fails
    Given create user with username 'ug-remove-non-existent-user', password 'password'
    Then add user 'ug-remove-non-existent-user' to user group 'nonexistent'; fails with a message containing: "User group not found"


  Scenario: A user can belong to multiple groups simultaneously
    Given create user with username 'ug-multiple-alice', password 'password'
    Given create user group: ug-multiple-analysts
    Given create user group: ug-multiple-developers

    When add user 'ug-multiple-alice' to user group 'ug-multiple-analysts'
    When add user 'ug-multiple-alice' to user group 'ug-multiple-developers'
    Then get members of user group 'ug-multiple-analysts' contains: ug-multiple-alice
    Then get members of user group 'ug-multiple-developers' contains: ug-multiple-alice
    Then get user groups of user 'ug-multiple-alice' contains: ug-multiple-analysts
    Then get user groups of user 'ug-multiple-alice' contains: ug-multiple-developers


  # --- Permissions checked through actions ---
  # These act as the user to check that permissions are enforced. They overlap with the effective permission scenarios above.
  Scenario: A user must have the "manage-databases" permission to create or delete a database
    Given connection create database: db-delete-me
    Given create user with username 'user-enf-mdb-yes', password 'mypassword'
    Given create user with username 'user-enf-mdb-no', password 'mypassword'
    Given grant user 'user-enf-mdb-yes' permission: manage-databases
    Given connection closes

    Given connection opens with username 'user-enf-mdb-no', password 'mypassword'
    Then connection create database: db-create-me; fails with a message containing: "The user 'user-enf-mdb-no' does not have the required permission"
    Then connection delete database: db-delete-me; fails with a message containing: "The user 'user-enf-mdb-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-enf-mdb-yes', password 'mypassword'
    Then connection create database: db-create-me
    Then connection delete database: db-delete-me
    Given connection closes


  Scenario: A user must have the "manage-users" permission to create or delete a user
    Given create user with username 'user-enf-mu-yes', password 'mypassword'
    Given create user with username 'user-enf-mu-no', password 'mypassword'
    Given grant user 'user-enf-mu-yes' permission: manage-users
    Given connection closes

    Given connection opens with username 'user-enf-mu-no', password 'mypassword'
    Then create user with username 'newuser', password 'newpassword'; fails with a message containing: "The user 'user-enf-mu-no' does not have the required permission"
    Then delete user: 'user-enf-mu-no'; fails with a message containing: "The user 'user-enf-mu-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-enf-mu-yes', password 'mypassword'
    Then create user with username 'newuser', password 'newpassword'
    Then delete user: 'newuser'
    Given connection closes


  Scenario: A user must have the "transaction-read" permission to open a read transaction
    Given connection create database: mydb
    Given create user with username 'user-enf-tr-yes', password 'mypassword'
    Given create user with username 'user-enf-tr-no', password 'mypassword'
    Given grant user 'user-enf-tr-yes' permission: transaction-read:mydb

    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
    Given connection closes

    Given connection opens with username 'user-enf-tr-no', password 'mypassword'
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-tr-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-enf-tr-yes', password 'mypassword'
    Then connection open read transaction for database: mydb
    Then get answers of typeql read query
    """
    # match $t sub dummy;
    match let $x =1;
    """
    Then answer size is: 1
    Given transaction closes
    Given connection closes


  Scenario: A user must have the "transaction-write" permission to open a write transaction
    Given connection create database: mydb
    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits

    Given create user with username 'user-enf-tw-yes', password 'mypassword'
    Given create user with username 'user-enf-tw-no', password 'mypassword'
    Given grant user 'user-enf-tw-yes' permission: transaction-write:mydb
    Given connection closes

    Given connection opens with username 'user-enf-tw-no', password 'mypassword'
    Then connection open write transaction for database: mydb; fails with a message containing: "The user 'user-enf-tw-no' does not have the required permission"
    Given connection closes

    Given connection opens with username 'user-enf-tw-yes', password 'mypassword'
    Then connection open write transaction for database: mydb
    When get answers of typeql write query
      """
      insert $x isa dummy;
      """
    Then answer size is: 1
    Then transaction commits
    Given connection closes


  Scenario: Higher transaction permissions imply lower ones: transaction-read < transaction-write < transaction-schema
    Given connection create database: mydb
    Given create user with username 'user-tx-hier-tr', password 'mypassword'
    Given create user with username 'user-tx-hier-tw', password 'mypassword'
    Given create user with username 'user-tx-hier-ts', password 'mypassword'
    Given grant user 'user-tx-hier-tr' permission: transaction-read:mydb
    Given grant user 'user-tx-hier-tw' permission: transaction-write:mydb
    Given grant user 'user-tx-hier-ts' permission: transaction-schema:mydb
    Given connection closes

    # transaction-read: read only
    Given connection opens with username 'user-tx-hier-tr', password 'mypassword'
    Then connection open read transaction for database: mydb
    Then transaction closes
    Then connection open write transaction for database: mydb; fails with a message containing: "The user 'user-tx-hier-tr' does not have the required permission"
    Then connection open schema transaction for database: mydb; fails with a message containing: "The user 'user-tx-hier-tr' does not have the required permission"
    Given connection closes

    # transaction-write: read and write
    Given connection opens with username 'user-tx-hier-tw', password 'mypassword'
    Then connection open read transaction for database: mydb
    Then transaction closes
    Then connection open write transaction for database: mydb
    Then transaction closes
    Then connection open schema transaction for database: mydb; fails with a message containing: "The user 'user-tx-hier-tw' does not have the required permission"
    Given connection closes

    # transaction-schema: read, write and schema
    Given connection opens with username 'user-tx-hier-ts', password 'mypassword'
    Then connection open read transaction for database: mydb
    Then transaction closes
    Then connection open write transaction for database: mydb
    Then transaction closes
    Then connection open schema transaction for database: mydb
    Then transaction closes
    Given connection closes


  Scenario: A super admin can perform every action
    Given connection create database: mydb
    Given create user with username 'user-sa-all', password 'mypassword'
    Given create user with username 'user-sa-all-target', password 'mypassword'
    Given grant user 'user-sa-all' permission: super-admin
    Given connection closes

    Given connection opens with username 'user-sa-all', password 'mypassword'
    # databases
    Then connection create database: db-sa-all
    Then connection delete database: db-sa-all
    # transactions
    Then connection open read transaction for database: mydb
    Then transaction closes
    Then connection open write transaction for database: mydb
    Then transaction closes
    Then connection open schema transaction for database: mydb
    Then transaction closes
    # users
    Then create user with username 'user-sa-all-new', password 'mypassword'
    Then delete user: 'user-sa-all-new'
    # permissions
    Then grant user 'user-sa-all-target' permission: manage-users
    Then grant user 'user-sa-all-target' permission: manage-databases
    Then grant user 'user-sa-all-target' permission: manage-permissions
    Then grant user 'user-sa-all-target' permission: transaction-schema:mydb
    Then grant user 'user-sa-all-target' permission: manage-roles:mydb
    Then ungrant user 'user-sa-all-target' permission: manage-users
    Then ungrant user 'user-sa-all-target' permission: manage-databases
    Then ungrant user 'user-sa-all-target' permission: manage-permissions
    Then ungrant user 'user-sa-all-target' permission: transaction-schema:mydb
    Then ungrant user 'user-sa-all-target' permission: manage-roles:mydb
    # user groups
    Then create user group: ug-sa-all
    Then add user 'user-sa-all-target' to user group 'ug-sa-all'
    Then remove user 'user-sa-all-target' from user group 'ug-sa-all'
    Then delete user group: ug-sa-all
    Given connection closes


  Scenario: A group member inherits the manage-databases server permission; a non-member does not
    Given connection create database: typedb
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
    Given connection create database: mydb
    Given create user with username 'ug-tr-user-yes', password 'password'
    Given create user with username 'ug-tr-user-no', password 'password'
    Given create user group: ug-tr-readers
    Given add user 'ug-tr-user-yes' to user group 'ug-tr-readers'
    Given grant user group 'ug-tr-readers' permission: transaction-read:mydb

    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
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
    Given connection create database: mydb
    Given create user with username 'ug-removal-alice', password 'password'
    Given create user group: ug-removal-readers
    Given add user 'ug-removal-alice' to user group 'ug-removal-readers'
    Given grant user group 'ug-removal-readers' permission: transaction-read:mydb

    Given connection open schema transaction for database: mydb
    Given typeql schema query
      """
      define entity dummy;
      """
    Given transaction commits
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
