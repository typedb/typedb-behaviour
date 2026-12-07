# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

#noinspection CucumberUndefinedStep
Feature: Granting RBAC roles

  # --- Granting database roles ---

  Scenario: Users can be assigned rbac roles from specific databases
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
    define
      attribute email, value string;
      attribute text, value string;
      attribute views, value integer;

      relation authorship,
        relates content @card(1),
        relates author;

      entity post,
        owns text, owns views,
        plays authorship:content;
      entity comment,
        owns text, owns views,
        plays authorship:content;
      entity user,
        owns email,
        plays authorship:author;
    """
  Given typeql schema query
  """
    define
      rbac post-readers,
        reads { post, comment, user },
        writes { views };

      rbac post-writers,
        writes { post, comment, user, views };
    """
  Given transaction commits

  Given create user with username 'user-role-reader', password 'mypassword'
  Given create user with username 'user-role-writer', password 'mypassword'
  Given create user with username 'user-role-both', password 'mypassword'

  When grant user 'user-role-reader' database role: mydb:post-readers
  When grant user 'user-role-writer' database role: mydb:post-writers
  When grant user 'user-role-both' database role: mydb:post-readers
  When grant user 'user-role-both' database role: mydb:post-writers

  Then user 'user-role-reader' has database role: mydb:post-readers
  Then user 'user-role-reader' does not have database role: mydb:post-writers

  Then user 'user-role-writer' does not have database role: mydb:post-readers
  Then user 'user-role-writer' has database role: mydb:post-writers

  Then user 'user-role-both' has database role: mydb:post-readers
  Then user 'user-role-both' has database role: mydb:post-writers


  Scenario: Granting a database role that is not defined fails
  Given connection create database: mydb

  Given create user with username 'user-no-role', password 'mypassword'
  Then grant user 'user-no-role' database role: mydb:nonexistent-role; fails with a message containing: "The referenced role 'nonexistent-role' was not found in the database 'mydb'"


  Scenario: Granting a system, database, or role permission to a non-existent user fails
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
      define
        attribute email, value string;
        entity user, owns email;
        rbac readers, reads { user };
      """
  Given transaction commits
  Then grant user 'nonexistent-user' database role: mydb:readers; fails with a message containing: "The grantee 'user:nonexistent-user' was not found"


  Scenario: Granting a database role after its definition has been deleted fails
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
    define
      attribute email, value string;
      entity user, owns email;

      rbac post-readers, reads { user };
    """
  Given transaction commits

  Given connection open schema transaction for database: mydb
  When typeql schema query
  """
    undefine
      rbac post-readers;
    """
  Given transaction commits

  Given create user with username 'user-deleted-role', password 'mypassword'
  Then grant user 'user-deleted-role' database role: mydb:post-readers; fails with a message containing: "The referenced role 'post-readers' was not found in the database 'mydb'"

  # --- Revoking database roles ---
  Scenario: Revoking a database role removes it without affecting other roles
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
    define
      attribute email, value string;
      attribute text, value string;
      attribute views, value integer;

      relation authorship,
        relates content @card(1),
        relates author;

      entity post,
        owns text, owns views,
        plays authorship:content;
      entity comment,
        owns text, owns views,
        plays authorship:content;
      entity user,
        owns email,
        plays authorship:author;
    """
  Given typeql schema query
  """
    define
      rbac post-readers,
        reads { post, comment, user },
        writes { views };

      rbac post-writers,
        writes { post, comment, user, views };
    """
  Given transaction commits

  Given create user with username 'user-revoke-role', password 'mypassword'
  Given grant user 'user-revoke-role' database role: mydb:post-readers
  Given grant user 'user-revoke-role' database role: mydb:post-writers

  When ungrant user 'user-revoke-role' database role: mydb:post-readers
  Then user 'user-revoke-role' does not have database role: mydb:post-readers
  Then user 'user-revoke-role' has database role: mydb:post-writers


  Scenario: Revoking a database role that was not granted fails
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
    define
      attribute email, value string;
      entity user, owns email;

      rbac post-readers, reads { user };
    """
  Given transaction commits

  Given create user with username 'user-no-grant', password 'mypassword'
  Then ungrant user 'user-no-grant' database role: mydb:post-readers; fails with a message containing: "Unable to revoke role 'post-readers' on database 'mydb' from 'user:user-no-grant'"


  # --- Enforcement: manage-roles database permission ---

  Scenario: A user with the "manage-roles" permission on a database can grant and revoke RBAC roles on that database
  Given connection create database: mydb

  Given connection open schema transaction for database: mydb
  Given typeql schema query
  """
    define
      attribute email, value string;
      entity user, owns email;
      rbac readers, reads { user };
    """
  Given transaction commits

  Given create user with username 'user-enf-gr-yes', password 'mypassword'
  Given create user with username 'user-enf-gr-no', password 'mypassword'
  Given create user with username 'user-enf-gr-target', password 'mypassword'
  Given grant user 'user-enf-gr-yes' permission: manage-roles:mydb

  Given connection closes

  Given connection opens with username 'user-enf-gr-no', password 'mypassword'
  Then grant user 'user-enf-gr-target' database role: mydb:readers; fails with a message containing: "The user 'user-enf-gr-no' does not have the required permission"
  Given connection closes

  Given connection opens with username 'user-enf-gr-yes', password 'mypassword'
  Then grant user 'user-enf-gr-target' database role: mydb:readers
  Then user 'user-enf-gr-target' has database role: mydb:readers
  Then ungrant user 'user-enf-gr-target' database role: mydb:readers
  Then user 'user-enf-gr-target' does not have database role: mydb:readers
  Given connection closes


  Scenario: The "manage-roles" permission is scoped to its database and does not allow granting roles on other databases
  Given connection create database: db-one
  Given connection create database: db-two

  Given connection open schema transaction for database: db-one
  Given typeql schema query
  """
    define
      attribute email, value string;
      entity user, owns email;
      rbac readers, reads { user };
    """
  Given transaction commits

  Given connection open schema transaction for database: db-two
  Given typeql schema query
  """
    define
      attribute email, value string;
      entity user, owns email;
      rbac readers, reads { user };
    """
  Given transaction commits

  Given create user with username 'user-enf-gr-scoped', password 'mypassword'
  Given create user with username 'user-enf-gr-scoped-target', password 'mypassword'
  Given grant user 'user-enf-gr-scoped' permission: manage-roles:db-one
  Given connection closes

  Given connection opens with username 'user-enf-gr-scoped', password 'mypassword'
  Then grant user 'user-enf-gr-scoped-target' database role: db-one:readers
  Then grant user 'user-enf-gr-scoped-target' database role: db-two:readers; fails with a message containing: "The user 'user-enf-gr-scoped' does not have the required permission"
  Given connection closes


  Scenario: A user without schema-roles cannot define or undefine RBAC roles
  Given connection create database: mydb
  Given create user with username 'user-enf-sr', password 'mypassword'
  Given grant user 'user-enf-sr' permission: schema-types:mydb

  Given connection closes
  Given connection opens with username 'user-enf-sr', password 'mypassword'
  Given connection open schema transaction for database: mydb
  Then typeql schema query; fails
  """
    define
      entity post;
      rbac readers, reads { post };
    """

  Given connection closes
  Given connection opens with default authentication
  Given grant user 'user-enf-sr' permission: schema-roles:mydb
  Given connection closes
  Given connection opens with username 'user-enf-sr', password 'mypassword'
  Given connection open schema transaction for database: mydb
  Then typeql schema query
  """
    define
      entity post;
      rbac readers, reads { post };
    """
  Then transaction commits


