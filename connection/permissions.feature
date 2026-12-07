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
      | user          | database | permission        | may-have-other | other-permission  |
      | user-dp-tr-tw | mydb     | transaction-read  | does not have  | transaction-write |
      | user-dp-tr-st | mydb     | transaction-read  | does not have  | schema-types      |
      | user-dp-tr-sr | mydb     | transaction-read  | does not have  | schema-roles      |
      | user-dp-tr-gr | mydb     | transaction-read  | does not have  | manage-roles      |

      | user-dp-tw-tr | mydb     | transaction-write | does not have  | transaction-read  |
      | user-dp-tw-st | mydb     | transaction-write | does not have  | schema-types      |
      | user-dp-tw-sr | mydb     | transaction-write | does not have  | schema-roles      |
      | user-dp-tw-gr | mydb     | transaction-write | does not have  | manage-roles      |

      | user-dp-st-tr | mydb     | schema-types      | does not have  | transaction-read  |
      | user-dp-st-tw | mydb     | schema-types      | does not have  | transaction-write |
      | user-dp-st-sr | mydb     | schema-types      | does not have  | schema-roles      |
      | user-dp-st-gr | mydb     | schema-types      | does not have  | manage-roles      |

      | user-dp-sr-tr | mydb     | schema-roles      | does not have  | transaction-read  |
      | user-dp-sr-tw | mydb     | schema-roles      | does not have  | transaction-write |
      | user-dp-sr-st | mydb     | schema-roles      | does not have  | schema-types      |
      | user-dp-sr-gr | mydb     | schema-roles      | does not have  | manage-roles      |

      | user-dp-gr-tr | mydb     | manage-roles      | does not have  | transaction-read  |
      | user-dp-gr-tw | mydb     | manage-roles      | does not have  | transaction-write |
      | user-dp-gr-st | mydb     | manage-roles      | does not have  | schema-types      |
      | user-dp-gr-sr | mydb     | manage-roles      | does not have  | schema-roles      |


  Scenario: Granting a system, database, or role permission to a non-existent user fails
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
    When grant user 'user-cross-db' permission: transaction-write:db-two

    Then user 'user-cross-db' has permission: transaction-read:db-one
    Then user 'user-cross-db' does not have permission: transaction-read:db-two

    Then user 'user-cross-db' has permission: transaction-write:db-two
    Then user 'user-cross-db' does not have permission: transaction-write:db-one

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
    Given grant user 'user-rv-dp' permission: transaction-write:mydb

    When ungrant user 'user-rv-dp' permission: transaction-read:mydb
    Then user 'user-rv-dp' does not have permission: transaction-read:mydb
    Then user 'user-rv-dp' has permission: transaction-read:otherdb
    Then user 'user-rv-dp' has permission: transaction-write:mydb


  # --- Enforcement: system permissions ---
  Scenario: A user must have the "manage-databases" permission to create or delete a database
    Given connection create database: db-delete-me
    Given create user with username 'user-enf-mdb-yes', password 'mypassword'
    Given create user with username 'user-enf-mdb-no', password 'mypassword'
    Given grant user 'user-enf-mdb-yes' permission: manage-databases
    Given connection closes

    Given connection opens with username 'user-enf-mdb-no', password 'mypassword'
    Then connection create database: db-create-me; fails with a message containing: "The user 'user-enf-mdb-no' is not permitted to perform this operation"
    Then connection delete database: db-delete-me; fails with a message containing: "The user 'user-enf-mdb-no' is not permitted to perform this operation"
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
    Then create user with username 'newuser', password 'newpassword'; fails with a message containing: "The user 'user-enf-mu-no' is not permitted to perform this operation"
    Then delete user: 'user-enf-mu-no'; fails with a message containing: "The user 'user-enf-mu-no' is not permitted to perform this operation"
    Given connection closes

    Given connection opens with username 'user-enf-mu-yes', password 'mypassword'
    Then create user with username 'newuser', password 'newpassword'
    Then delete user: 'newuser'
    Given connection closes

  # --- Enforcement: database permissions ---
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
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-tr-no' is not permitted to perform this operation"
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
    Then connection open write transaction for database: mydb; fails with a message containing: "The user 'user-enf-tw-no' is not permitted to perform this operation"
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

  Scenario: A user must have the "manage-permissions" permission to grant or revoke permissions
    Given connection create database: mydb
    Given create user with username 'user-enf-gp-yes', password 'mypassword'
    Given create user with username 'user-enf-gp-no', password 'mypassword'
    Given create user with username 'user-enf-gp-target', password 'mypassword'
    Given grant user 'user-enf-gp-yes' permission: manage-permissions
    Given connection closes

    # grant failure
    Given connection opens with username 'user-enf-gp-no', password 'mypassword'
    Then grant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp-no' is not permitted to perform this operation"
    Then grant user 'user-enf-gp-target' permission: transaction-read:mydb; fails with a message containing: "The user 'user-enf-gp-no' is not permitted to perform this operation"
    Given connection closes

    # test failure
    Given connection opens with username 'user-enf-gp-target', password 'mypassword'
    Then connection create database: db-enf-gp-createme; fails with a message containing: "The user 'user-enf-gp-target' is not permitted to perform this operation"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-gp-target' is not permitted to perform this operation"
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
    Then ungrant user 'user-enf-gp-target' permission: manage-databases; fails with a message containing: "The user 'user-enf-gp-no' is not permitted to perform this operation"
    Then ungrant user 'user-enf-gp-target' permission: transaction-read:mydb; fails with a message containing: "The user 'user-enf-gp-no' is not permitted to perform this operation"
    Given connection closes

    # revoke success
    Given connection opens with username 'user-enf-gp-yes', password 'mypassword'
    Then ungrant user 'user-enf-gp-target' permission: manage-databases
    Then ungrant user 'user-enf-gp-target' permission: transaction-read:mydb
    Given connection closes

    # test-failure
    Given connection opens with username 'user-enf-gp-target', password 'mypassword'
    Then connection create database: db-enf-gp-createme-2; fails with a message containing: "The user 'user-enf-gp-target' is not permitted to perform this operation"
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'user-enf-gp-target' is not permitted to perform this operation"
    Given connection closes


  # --- Enforcement: user group management ---
  Scenario: Only a user with manage-users permission can create or delete user: groups
    Given create user with username 'user-ugm-create-no', password 'mypassword'
    Given create user with username 'user-ugm-create-yes', password 'mypassword'
    Given grant user 'user-ugm-create-yes' permission: manage-users
    Given connection closes

    Given connection opens with username 'user-ugm-create-no', password 'mypassword'
    Then create user group: analysts; fails with a message containing: "The user 'user-ugm-create-no' is not permitted to perform this operation"
    Given connection closes

    Given connection opens with username 'user-ugm-create-yes', password 'mypassword'
    Then create user group: analysts
    Then delete user group: analysts
    Given connection closes


  Scenario: Only a user with manage-users permission can add or remove group members
    Given create user with username 'alice', password 'mypassword'
    Given create user with username 'user-ugm-members-no', password 'mypassword'
    Given create user with username 'user-ugm-members-yes', password 'mypassword'
    Given create user group: analysts
    Given grant user 'user-ugm-members-yes' permission: manage-users
    Given connection closes

    Given connection opens with username 'user-ugm-members-no', password 'mypassword'
    Then add user 'alice' to user group 'analysts'; fails with a message containing: "The user 'user-ugm-members-no' is not permitted to perform this operation"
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


  # --- Permissions granted to a group are effective for its members ---

  Scenario: A group member inherits the manage-databases system permission; a non-member does not
    Given connection create database: typedb
    Given create user with username 'ug-mdb-user-yes', password 'password'
    Given create user with username 'ug-mdb-user-no', password 'password'
    Given create user group: ug-mdb-admins
    Given add user 'ug-mdb-user-yes' to user group 'ug-mdb-admins'
    Given grant user group 'ug-mdb-admins' permission: manage-databases
    Given connection closes

    Given connection opens with username 'ug-mdb-user-no', password 'password'
    Then connection create database: no-db; fails with a message containing: "The user 'ug-mdb-user-no' is not permitted to perform this operation"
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
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'ug-tr-user-no' is not permitted to perform this operation"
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
    Then connection open read transaction for database: mydb; fails with a message containing: "The user 'ug-removal-alice' is not permitted to perform this operation"
    Given connection closes


#  # --- Granting database roles ---
#
#  Scenario: Users can be assigned rbac roles from specific databases
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      attribute text, value string;
#      attribute views, value integer;
#
#      relation authorship,
#        relates content @card(1),
#        relates author;
#
#      entity post,
#        owns text, owns views,
#        plays authorship:content;
#      entity comment,
#        owns text, owns views,
#        plays authorship:content;
#      entity user,
#        owns email,
#        plays authorship:author;
#    """
#    Given typeql schema query
#    """
#    define
#      rbac post-readers,
#        reads { post, comment, user },
#        writes { views };
#
#      rbac post-writers,
#        writes { post, comment, user, views };
#    """
#    Given transaction commits
#
#    Given create user with username 'user-role-reader', password 'mypassword'
#    Given create user with username 'user-role-writer', password 'mypassword'
#    Given create user with username 'user-role-both', password 'mypassword'
#
#    When grant user 'user-role-reader' database role: mydb:post-readers
#    When grant user 'user-role-writer' database role: mydb:post-writers
#    When grant user 'user-role-both' database role: mydb:post-readers
#    When grant user 'user-role-both' database role: mydb:post-writers
#
#    Then user 'user-role-reader' has database role: mydb:post-readers
#    Then user 'user-role-reader' does not have database role: mydb:post-writers
#
#    Then user 'user-role-writer' does not have database role: mydb:post-readers
#    Then user 'user-role-writer' has database role: mydb:post-writers
#
#    Then user 'user-role-both' has database role: mydb:post-readers
#    Then user 'user-role-both' has database role: mydb:post-writers
#
#
#  Scenario: Granting a database role that is not defined fails
#    Given connection create database: mydb
#
#    Given create user with username 'user-no-role', password 'mypassword'
#    Then grant user 'user-no-role' database role: mydb:nonexistent-role; fails with a message containing: "The referenced role 'nonexistent-role' was not found in the database 'mydb'"
#
#
#  Scenario: Granting a system, database, or role permission to a non-existent user fails
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#      """
#      define
#        attribute email, value string;
#        entity user, owns email;
#        rbac readers, reads { user };
#      """
#    Given transaction commits
#    Then grant user 'nonexistent-user' database role: mydb:readers; fails with a message containing: "The grantee 'user:nonexistent-user' was not found"
#
#
#  Scenario: Granting a database role after its definition has been deleted fails
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      entity user, owns email;
#
#      rbac post-readers, reads { user };
#    """
#    Given transaction commits
#
#    Given connection open schema transaction for database: mydb
#    When typeql schema query
#    """
#    undefine
#      rbac post-readers;
#    """
#    Given transaction commits
#
#    Given create user with username 'user-deleted-role', password 'mypassword'
#    Then grant user 'user-deleted-role' database role: mydb:post-readers; fails with a message containing: "The referenced role 'post-readers' was not found in the database 'mydb'"
#
#  # --- Revoking database roles ---
#  Scenario: Revoking a database role removes it without affecting other roles
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      attribute text, value string;
#      attribute views, value integer;
#
#      relation authorship,
#        relates content @card(1),
#        relates author;
#
#      entity post,
#        owns text, owns views,
#        plays authorship:content;
#      entity comment,
#        owns text, owns views,
#        plays authorship:content;
#      entity user,
#        owns email,
#        plays authorship:author;
#    """
#    Given typeql schema query
#    """
#    define
#      rbac post-readers,
#        reads { post, comment, user },
#        writes { views };
#
#      rbac post-writers,
#        writes { post, comment, user, views };
#    """
#    Given transaction commits
#
#    Given create user with username 'user-revoke-role', password 'mypassword'
#    Given grant user 'user-revoke-role' database role: mydb:post-readers
#    Given grant user 'user-revoke-role' database role: mydb:post-writers
#
#    When ungrant user 'user-revoke-role' database role: mydb:post-readers
#    Then user 'user-revoke-role' does not have database role: mydb:post-readers
#    Then user 'user-revoke-role' has database role: mydb:post-writers
#
#
#  Scenario: Revoking a database role that was not granted fails
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      entity user, owns email;
#
#      rbac post-readers, reads { user };
#    """
#    Given transaction commits
#
#    Given create user with username 'user-no-grant', password 'mypassword'
#    Then ungrant user 'user-no-grant' database role: mydb:post-readers; fails with a message containing: "Unable to revoke role 'post-readers' on database 'mydb' from 'user:user-no-grant'"

#
#  # --- Enforcement: manage-roles database permission ---
#
#  Scenario: A user with the "manage-roles" permission on a database can grant and revoke RBAC roles on that database
#    Given connection create database: mydb
#
#    Given connection open schema transaction for database: mydb
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      entity user, owns email;
#      rbac readers, reads { user };
#    """
#    Given transaction commits
#
#    Given create user with username 'user-enf-gr-yes', password 'mypassword'
#    Given create user with username 'user-enf-gr-no', password 'mypassword'
#    Given create user with username 'user-enf-gr-target', password 'mypassword'
#    Given grant user 'user-enf-gr-yes' permission: manage-roles:mydb
#
#    Given connection closes
#
#    Given connection opens with username 'user-enf-gr-no', password 'mypassword'
#    Then grant user 'user-enf-gr-target' database role: mydb:readers; fails with a message containing: "The user 'user-enf-gr-no' is not permitted to perform this operation"
#    Given connection closes
#
#    Given connection opens with username 'user-enf-gr-yes', password 'mypassword'
#    Then grant user 'user-enf-gr-target' database role: mydb:readers
#    Then user 'user-enf-gr-target' has database role: mydb:readers
#    Then ungrant user 'user-enf-gr-target' database role: mydb:readers
#    Then user 'user-enf-gr-target' does not have database role: mydb:readers
#    Given connection closes
#
#
#  Scenario: The "manage-roles" permission is scoped to its database and does not allow granting roles on other databases
#    Given connection create database: db-one
#    Given connection create database: db-two
#
#    Given connection open schema transaction for database: db-one
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      entity user, owns email;
#      rbac readers, reads { user };
#    """
#    Given transaction commits
#
#    Given connection open schema transaction for database: db-two
#    Given typeql schema query
#    """
#    define
#      attribute email, value string;
#      entity user, owns email;
#      rbac readers, reads { user };
#    """
#    Given transaction commits
#
#    Given create user with username 'user-enf-gr-scoped', password 'mypassword'
#    Given create user with username 'user-enf-gr-scoped-target', password 'mypassword'
#    Given grant user 'user-enf-gr-scoped' permission: manage-roles:db-one
#    Given connection closes
#
#    Given connection opens with username 'user-enf-gr-scoped', password 'mypassword'
#    Then grant user 'user-enf-gr-scoped-target' database role: db-one:readers
#    Then grant user 'user-enf-gr-scoped-target' database role: db-two:readers; fails with a message containing: "The user 'user-enf-gr-scoped' is not permitted to perform this operation"
#    Given connection closes
#

#  Scenario: A user without schema-roles cannot define or undefine RBAC roles
#    Given connection create database: mydb
#    Given create user with username 'user-enf-sr', password 'mypassword'
#    Given grant user 'user-enf-sr' permission: schema-types:mydb
#
#    Given connection closes
#    Given connection opens with username 'user-enf-sr', password 'mypassword'
#    Given connection open schema transaction for database: mydb
#    Then typeql schema query; fails
#    """
#    define
#      entity post;
#      rbac readers, reads { post };
#    """
#
#    Given connection closes
#    Given connection opens with default authentication
#    Given grant user 'user-enf-sr' permission: schema-roles:mydb
#    Given connection closes
#    Given connection opens with username 'user-enf-sr', password 'mypassword'
#    Given connection open schema transaction for database: mydb
#    Then typeql schema query
#    """
#    define
#      entity post;
#      rbac readers, reads { post };
#    """
#    Then transaction commits
#
#
