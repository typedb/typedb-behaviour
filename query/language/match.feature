# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

#noinspection CucumberUndefinedStep
Feature: TypeQL Match Clause

  Background: Open connection and create a simple extensible schema
    Given typedb starts
    Given connection opens with default authentication
    Given connection is open: true
    Given connection has 0 databases
    Given connection create database: typedb
    Given connection open schema transaction for database: typedb

    Given typeql schema query
      """
      define
      entity person
        plays friendship:friend,
        plays employment:employee,
        owns name @card(0..),
        owns age @card(0..),
        owns ref @key,
        owns email @unique @card(0..);
      entity company
        plays employment:employer,
        owns name @card(0..),
        owns ref @key;
      relation friendship
        relates friend @card(0..),
        owns ref @key;
      relation employment
        relates employee @card(0..),
        relates employer @card(0..),
        owns ref @key;
      attribute name value string;
      attribute age @independent, value integer;
      attribute ref value integer;
      attribute email value string;
      """
    Given transaction commits

    Given connection open schema transaction for database: typedb

  ##################
  # SCHEMA QUERIES #
  ##################

  Scenario: 'label' matches only the specified type, and does not match subtypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x label person;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |


  Scenario: 'sub' can be used to match the specified type and all its subtypes, including indirect subtypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x sub person;
      """
    Then uniquely identify answer concepts
      | x                  |
      | label:person       |
      | label:writer       |
      | label:scifi-writer |


  Scenario: 'sub' can be used to match the specified type and all its supertypes, including indirect supertypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match writer sub $x;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:writer |
      | label:person |


  Scenario: 'sub' can be used to retrieve all instances of types that are subtypes of a given type
    Given typeql schema query
      """
      define

      entity child sub person;
      entity worker sub person;
      entity retired-person sub person;
      entity construction-worker sub worker;
      entity bricklayer sub construction-worker;
      entity crane-driver sub construction-worker;
      entity telecoms-worker sub worker;
      entity mobile-network-researcher sub telecoms-worker;
      entity smartphone-designer sub telecoms-worker;
      entity telecoms-business-strategist sub telecoms-worker;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa child, has name "Alfred", has ref 0;
      $b isa retired-person, has name "Barbara", has ref 1;
      $c isa bricklayer, has name "Charles", has ref 2;
      $d isa crane-driver, has name "Debbie", has ref 3;
      $e isa mobile-network-researcher, has name "Edmund", has ref 4;
      $f isa telecoms-business-strategist, has name "Felicia", has ref 5;
      $g isa worker, has name "Gary", has ref 6;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa $type;
        $type sub worker;
      """
    # Alfred and Barbara are not retrieved, as they aren't subtypes of worker
    Then uniquely identify answer concepts
      | x         | type                               |
      | key:ref:2 | label:bricklayer                   |
      | key:ref:2 | label:construction-worker          |
      | key:ref:2 | label:worker                       |
      | key:ref:3 | label:crane-driver                 |
      | key:ref:3 | label:construction-worker          |
      | key:ref:3 | label:worker                       |
      | key:ref:4 | label:mobile-network-researcher    |
      | key:ref:4 | label:telecoms-worker              |
      | key:ref:4 | label:worker                       |
      | key:ref:5 | label:telecoms-business-strategist |
      | key:ref:5 | label:telecoms-worker              |
      | key:ref:5 | label:worker                       |
      | key:ref:6 | label:worker                       |


  Scenario: 'sub!' matches the type's direct subtypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      entity musician sub person;
      entity flutist sub musician;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x sub! person;
      """
    Then uniquely identify answer concepts
      | x              |
      | label:writer   |
      | label:musician |


  Scenario: 'sub!' can be used to match a type's direct supertype
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match writer sub! $x;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |


  @ignore
  # TODO this does not work on types anymore - types cannot be specified by IID
  Scenario: subtype hierarchy satisfies transitive sub assertions
    Given typeql schema query
      """
      define
      entity sub1;
      entity sub2 sub sub1;
      entity sub3 sub sub1;
      entity sub4 sub sub2;
      entity sub5 sub sub4;
      entity sub6 sub sub5;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x sub $y;
        $y sub $z;
        $z sub sub1;
      """
    Then each answer satisfies
      """
      match $x sub $z; $x iid <answer.x.iid>; $z iid <answer.z.iid>;
      """


  Scenario: 'owns' matches types that own the specified attribute type
    When get answers of typeql read query
      """
      match $x owns age;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |


  Scenario: 'owns' matches types that own the specified attribute type with their inheriting subtypes
    Given typeql schema query
      """
      define
      entity child sub person;
      entity man sub person;
      entity boy sub man;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x owns age;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |
      | label:child  |
      | label:man    |
      | label:boy    |


  Scenario: 'owns' does not match types that own only a subtype of the specified attribute type
    Given typeql schema query
      """
      define
      attribute general-name @abstract, value string;
      entity institution @abstract, owns general-name;
      attribute club-name sub general-name;
      entity club owns club-name;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x owns general-name;
      """
    Then uniquely identify answer concepts
      | x                 |
      | label:institution |


  Scenario: 'owns' does not match types that own only a supertype of the specified attribute type
    Given typeql schema query
      """
      define
      attribute general-name @abstract, value string;
      entity institution @abstract, owns general-name;
      attribute club-name sub general-name;
      entity club owns club-name;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x owns club-name;
      """
    Then uniquely identify answer concepts
      | x          |
      | label:club |


  Scenario: 'owns' can be used to match attribute types that a given type owns
    When get answers of typeql read query
      """
      match person owns $x;
      """
    Then uniquely identify answer concepts
      | x           |
      | label:name  |
      | label:email |
      | label:age   |
      | label:ref   |


  # TODO: 3.x: handle type statement annotations
  # Scenario: directly declared 'owns' annotations are queryable
  #   When get answers of typeql read query
  #     """
  #     match $x owns ref @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x                |
  #     | label:person     |
  #     | label:company    |
  #     | label:friendship |
  #     | label:employment |
  #   When get answers of typeql read query
  #     """
  #     match $x owns $a @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x                | a         |
  #     | label:person     | label:ref |
  #     | label:company    | label:ref |
  #     | label:friendship | label:ref |
  #     | label:employment | label:ref |
  #   When get answers of typeql read query
  #     """
  #     match $x owns email @unique;
  #     """
  #   Then uniquely identify answer concepts
  #     | x            |
  #     | label:person |
  #   When get answers of typeql read query
  #     """
  #     match $x owns $a @unique;
  #     """
  #   Then uniquely identify answer concepts
  #     | x            | a           |
  #     | label:person | label:email |


  # TODO: 3.x: handle different annotations for different types/capabilities
  # TODO: 3.x: handle type statement annotations
  # Scenario: inherited 'owns' annotations are queryable
  #   Given typeql schema query
  #     """
  #     define entity child sub person;
  #     """
  #   Given transaction commits
  #
  #   Given connection open read transaction for database: typedb
  #   When get answers of typeql read query
  #     """
  #     match $x owns ref @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x                |
  #     | label:person     |
  #     | label:child      |
  #     | label:company    |
  #     | label:friendship |
  #     | label:employment |
  #   When get answers of typeql read query
  #     """
  #     match $x owns $a @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x                | a         |
  #     | label:person     | label:ref |
  #     | label:child      | label:ref |
  #     | label:company    | label:ref |
  #     | label:friendship | label:ref |
  #     | label:employment | label:ref |
  #   When get answers of typeql read query
  #     """
  #     match $x owns email @unique;
  #     """
  #   Then uniquely identify answer concepts
  #     | x            |
  #     | label:person |
  #     | label:child  |
  #   When get answers of typeql read query
  #     """
  #     match $x owns $a @unique;
  #     """
  #   Then uniquely identify answer concepts
  #     | x            | a           |
  #     | label:person | label:email |
  #     | label:child  | label:email |


  Scenario: 'owns' can be used to retrieve all instances of types that can own a given attribute type
    Given typeql schema query
      """
      define
      employment owns name;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa company, has ref 1;
      $z links (friend: $x), isa friendship, has ref 2;
      $w links (employee: $x, employer: $y), isa employment, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa $type;
        $type owns name;
      """
    # friendship and ref should not be retrieved, as they can't have a name
    Then uniquely identify answer concepts
      | x         | type             |
      | key:ref:0 | label:person     |
      | key:ref:1 | label:company    |
      | key:ref:3 | label:employment |


  Scenario: 'plays' matches types that can play the specified role
    When get answers of typeql read query
      """
      match $x plays friendship:friend;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |


  Scenario: 'plays' matches types that play the specified role type with their inheriting subtypes
    Given typeql schema query
      """
      define
      entity child sub person;
      entity man sub person;
      entity boy sub man;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x plays friendship:friend;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |
      | label:child  |
      | label:man    |
      | label:boy    |


  Scenario: 'plays' does not match types that only play a subrole of the specified role
    Given typeql schema query
      """
      define
      relation close-friendship sub friendship, relates close-friend as friend;
      entity friendly-person plays close-friendship:close-friend;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x plays friendship:friend;
      """
    Then uniquely identify answer concepts
      | x            |
      | label:person |


  Scenario: inherited role types cannot be be matched via role type alias
    Given typeql schema query
      """
      define
      relation close-friendship sub friendship;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query; fails
      """
      match $x plays close-friendship:friend;
      """


  Scenario: 'plays' does not match types that only play a super-role of the specified role
    Given typeql schema query
      """
      define
      relation close-friendship sub friendship, relates close-friend as friend;
      entity friendly-person plays close-friendship:close-friend;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x plays close-friendship:close-friend;
      """
    Then uniquely identify answer concepts
      | x                     |
      | label:friendly-person |


  Scenario: 'plays' can be used to match roles that a particular type can play
    When get answers of typeql read query
      """
      match person plays $x;
      """
    Then uniquely identify answer concepts
      | x                         |
      | label:friendship:friend   |
      | label:employment:employee |


  Scenario: 'plays' can be used to retrieve all instances of types that can play a specific role
    Given typeql schema query
      """
      define
      entity dog
        plays friendship:friend,
        owns ref @key;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa company, has ref 1;
      $z isa dog, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa $type;
        $type plays friendship:friend;
      """
    Then uniquely identify answer concepts
      | x         | type         |
      | key:ref:0 | label:person |
      | key:ref:2 | label:dog    |


  # TODO: 3.x: handle type statement annotations
  # Scenario: 'owns @key' matches types that own the specified attribute type as a key
  #   Given typeql schema query
  #     """
  #     define
  #     attribute breed value string;
  #     entity dog owns breed @key;
  #     entity kennel owns breed;
  #     """
  #   Given transaction commits
  #
  #   Given connection open read transaction for database: typedb
  #   When get answers of typeql read query
  #     """
  #     match $x owns breed @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x         |
  #     | label:dog |


  # TODO: handle type statement annotations
  # Scenario: 'key' can be used to find all attribute types that a given type owns as a key
  #   When get answers of typeql read query
  #     """
  #     match person owns $x @key;
  #     """
  #   Then uniquely identify answer concepts
  #     | x         |
  #     | label:ref |


  Scenario: 'owns' without '@key' matches all types that own the specified attribute type, even if they use it as a key
    Given typeql schema query
      """
      define
      attribute breed value string;
      entity dog owns breed @key;
      entity cat owns breed;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x owns breed;
      """
    Then uniquely identify answer concepts
      | x         |
      | label:dog |
      | label:cat |


  Scenario: 'relates' matches relation types where the specified role can be played
    When get answers of typeql read query
      """
      match $x relates employee;
      """
    Then uniquely identify answer concepts
      | x                |
      | label:employment |


  Scenario: 'relates' matches types that relate the specified role type with their inheriting subtypes, even as specialised
    Given typeql schema query
      """
      define
      relation part-time-employment sub employment;
      relation full-time-employment sub employment;
      relation internship sub full-time-employment;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x relates employee;
      """
    Then uniquely identify answer concepts
      | x                          |
      | label:employment           |
      | label:part-time-employment |
      | label:full-time-employment |
      | label:internship           |
    When transaction closes

    Given connection open schema transaction for database: typedb
    When typeql schema query
      """
      define
      relation full-time-employment relates full-time-employee as employee;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x relates employee;
      """
    Then uniquely identify answer concepts
      | x                          |
      | label:employment           |
      | label:part-time-employment |
      | label:full-time-employment |
      | label:internship           |


  Scenario: 'relates' with 'as' matches relation types that specialise the specified roleplayer
    Given typeql schema query
      """
      define
      relation close-friendship sub friendship, relates close-friend as friend;
      entity friendly-person plays close-friendship:close-friend;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x relates close-friend as friend;
      """
    Then uniquely identify answer concepts
      | x                      |
      | label:close-friendship |


  Scenario: 'relates' without 'as' matches relation types that specialise the specified roleplayer
    Given typeql schema query
      """
      define
      relation close-friendship sub friendship, relates close-friend as friend;
      entity friendly-person plays close-friendship:close-friend;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x relates friend;
      """
    Then uniquely identify answer concepts
      | x                      |
      | label:friendship       |
      | label:close-friendship |


  Scenario: 'relates' can be used to retrieve all the roles of a relation type
    When get answers of typeql read query
      """
      match employment relates $x;
      """
    Then uniquely identify answer concepts
      | x                         |
      | label:employment:employee |
      | label:employment:employer |


  Scenario: when matching by a concept iid that doesn't exist, an empty result is returned
    When get answers of typeql read query
      """
      match
        $x iid 0x1e00000000001234567890;
        $y iid 0x1e00000000001234567890;
      """
    Then answer size is: 0


  Scenario: Match queries can contain negated schema constraints
    Given typeql schema query
       """
       define
         attribute ref, value integer;
         entity e0, owns ref @key,
          plays l0:r0, plays l1:r1,
          plays l21:r21, plays l22:r22;
         relation l0, relates r0;
         relation l1 sub l0, relates r1 as r0;
         relation l21 sub l1, relates r21 as r1;
         relation l22 sub l1, relates r22 as r1;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match
        $lt sub l0;
        relation $lt; $lt relates $rt;
        not { $other sub! $lt; };
        select $lt, $rt;
       """
    Then uniquely identify answer concepts
      | lt        | rt            |
      | label:l21 | label:l0:r0   |
      | label:l21 | label:l1:r1   |
      | label:l21 | label:l21:r21 |
      | label:l22 | label:l0:r0   |
      | label:l22 | label:l1:r1   |
      | label:l22 | label:l22:r22 |

    When get answers of typeql read query
       """
       match
        $lt sub l0;
        relation $lt; $lt relates $rt;
        not { $lt sub! $other; };
        select $lt, $rt;
       """
    Then uniquely identify answer concepts
      | lt       | rt          |
      | label:l0 | label:l0:r0 |

    When get answers of typeql read query
       """
       match
        $lt sub l0;
        relation $lt; $lt relates $rt;
        not {
          $lt relates $other;
          not { $other is $rt; };
        };
        select $lt, $rt;
       """
    Then uniquely identify answer concepts
      | lt       | rt          |
      | label:l0 | label:l0:r0 |


  Scenario: Match queries with unsatisfiable schema constraints pass type-inference but return no answers
    Given typeql schema query
       """
       define
         attribute ref, value integer;
         entity e0, owns ref @key,
          plays l0:r0, plays l1:r1,
          plays l21:r21, plays l22:r22;
         relation l0, relates r0;
         relation l1 sub l0, relates r1 as r0;
         relation l21 sub l1, relates r21 as r1;
         relation l22 sub l1, relates r22 as r1;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match
        relation $lt label l0;
        $lt sub! $other;
       """
    Then answer size is: 0

    When get answers of typeql read query
       """
       match
        relation $l22t label l22;
        not { $l22t sub! $other; };
       """
    Then answer size is: 0


  ##########
  # THINGS #
  ##########

  Scenario: 'isa' gets any thing for any type
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $_ isa person, has ref 0;
      $_ isa person, has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa $y;
      """
    Then uniquely identify answer concepts
      | x          | y            |
      | key:ref:0  | label:person |
      | key:ref:1  | label:person |
      | attr:ref:0 | label:ref    |
      | attr:ref:1 | label:ref    |

  Scenario: 'isa' matches things of the specified type and all its subtypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      entity good-scifi-writer sub scifi-writer;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa writer, has ref 1;
      $z isa scifi-writer, has ref 2;
      $w isa good-scifi-writer, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa writer;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:1 |
      | key:ref:2 |
      | key:ref:3 |


  Scenario: 'isa!' only matches things of the specified type, and does not match subtypes
    Given typeql schema query
      """
      define
      entity writer sub person;
      entity scifi-writer sub writer;
      entity good-scifi-writer sub scifi-writer;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa writer, has ref 1;
      $z isa scifi-writer, has ref 2;
      $w isa good-scifi-writer, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa! writer;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:1 |


  Scenario: type inference fails if the type tree is fully abstract
    Given typeql schema query
      """
      define
      entity person @abstract;
      entity writer @abstract, sub person;
      entity scifi-writer @abstract, sub writer;
      entity good-scifi-writer @abstract, sub scifi-writer;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query; fails
      """
      match $x isa person;
      """


  Scenario: 'iid' matches the instance with the specified internal iid
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa person;
      """
    Then each answer satisfies
      """
      match $x iid <answer.x.iid>;
      """


  Scenario: 'iid' for a variable of a different type finds no answers
    Given typeql schema query
      """
      define
      entity shop owns address;
      entity grocery sub shop;
      attribute address value string;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa shop, has address "123 street";
      $y isa grocery, has address "123 street";
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa! shop;
      """
    When get answers of templated typeql read query
      """
      match $x iid <answer.x.iid>; $x isa grocery, has address "123 street";
      """
    Then answer size is: 0


  Scenario: match returns an empty answer if there are no matches
    When get answers of typeql read query
      """
      match $x isa person, has name "Anonymous Coward";
      """
    Then answer size is: 0


  Scenario: when matching by a type whose label doesn't exist, an error is thrown
    Then typeql read query; fails
      """
      match $x isa ganesh;
      """
    Then transaction is open: true


  Scenario: when matching by a relation type whose label doesn't exist, an error is thrown
    Then typeql read query; fails
      """
      match $r isa $type ($x, $y); $type label jakas-relacja;
      """
    Then transaction is open: true


  Scenario: when matching a non-existent type label to a variable from a generic 'isa' query, an error is thrown
    Then typeql read query; fails
      """
      match $x isa $type; $type label polok;
      """
    Then transaction is open: true


  Scenario: when one entity exists, and we match two variables both of that entity type, the entity is returned
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert $x isa person, has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa person;
        $y isa person;
      """
    Then uniquely identify answer concepts
      | x         | y         |
      | key:ref:0 | key:ref:0 |

  # TODO: reject fully-qualified role names in constraints that expect thing types
  # Message: entered unreachable code: Cannot get instances of role types
  # Scenario: an error is thrown when matching that a variable has a specific type, when that type is in fact a role type
  #   Then typeql read query; fails
  #     """
  #     match $x isa friendship:friend;
  #     """

  #############
  # RELATIONS #
  #############

  Scenario: relation types without role types can be matched
    Given typeql schema query
      """
      define relation loneliness;
      """
    When get answers of typeql read query
      """
      match $r label loneliness;
      """
    Then uniquely identify answer concepts
      | r                |
      | label:loneliness |
    When get answers of typeql read query
      """
      match relation $r;
      """
    Then uniquely identify answer concepts
      | r                |
      | label:friendship |
      | label:employment |
      | label:loneliness |
    When get answers of typeql read query
      """
      match not { $_ isa $r; }; relation $r;
      """
    Then uniquely identify answer concepts
      | r                |
      | label:friendship |
      | label:employment |
      | label:loneliness |


  Scenario: a relation is matchable from role players without specifying relation type
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa company, has ref 1;
      $r isa employment,
        links (employee: $x, employer: $y),
        has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa person; $r links (employee: $x);
      """
    Then uniquely identify answer concepts
      | x         | r         |
      | key:ref:0 | key:ref:2 |
    When get answers of typeql read query
      """
      match $y isa company; $r links (employer: $y);
      """
    Then uniquely identify answer concepts
      | y         | r         |
      | key:ref:1 | key:ref:2 |


  Scenario: relations are matchable from roleplayers without specifying any roles
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has ref 0;
      $y isa company, has ref 1;
      $r links (employee: $x, employer: $y), isa employment,
         has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x isa person; $r links ($x);
      """
    Then uniquely identify answer concepts
      | x         | r         |
      | key:ref:0 | key:ref:2 |


  Scenario: all combinations of players in a relation can be retrieved
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
       """
       insert $p isa person, has ref 0;
       $c isa company, has ref 1;
       $c2 isa company, has ref 2;
       $r links (employee: $p, employer: $c, employer: $c2), isa employment, has ref 3;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $r links ($x, $y), isa employment;
       """
     # here
    Then uniquely identify answer concepts
      | x         | y         | r         |
      | key:ref:0 | key:ref:1 | key:ref:3 |
      | key:ref:1 | key:ref:0 | key:ref:3 |
      | key:ref:0 | key:ref:2 | key:ref:3 |
      | key:ref:2 | key:ref:0 | key:ref:3 |
      | key:ref:1 | key:ref:2 | key:ref:3 |
      | key:ref:2 | key:ref:1 | key:ref:3 |


   # TODO: 3.x: this should only be possible with ordered role players?
  @ignore
  Scenario: repeated role players are retrieved singly when queried doubly
    Given typeql schema query
       """
       define
       entity some-entity plays symmetric:player, owns ref @key;
       relation symmetric relates player, owns ref @key;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert $x isa some-entity, has ref 0; symmetric (player: $x, player: $x), has ref 1;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $r links (player: $x, player: $x);
       """
    Then uniquely identify answer concepts
      | x         | r         |
      | key:ref:0 | key:ref:1 |


  Scenario: repeated role players are retrieved singly when queried singly
    Given typeql schema query
      """
      define
      entity some-entity plays symmetric:player, owns ref @key;
      relation symmetric relates player, owns ref @key;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert $x isa some-entity, has ref 0; symmetric (player: $x, player: $x), has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $r links (player: $x);
      """
    Then uniquely identify answer concepts
      | x         | r         |
      | key:ref:0 | key:ref:1 |


  Scenario: a mixture of variable and explicit roles can retrieve relations
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa company, has ref 0;
       $y isa person, has ref 1;
       (employer: $x, employee: $y) isa employment, has ref 2;
       """
    Given transaction commits
    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match (employer: $e, $role: $x) isa employment;
       """
    Then uniquely identify answer concepts
      | e         | x         | role                      |
      | key:ref:0 | key:ref:1 | label:employment:employee |


  Scenario: A relation can play a role in itself
    Given typeql schema query
      """
      define
      relation comparator
        relates compared,
        plays comparator:compared;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $r isa comparator (compared: $r);
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $r isa comparator (compared: $r);
      """
    Then answer size is: 1


  Scenario: A relation can play a role in itself and have additional roleplayers
    Given typeql schema query
      """
      define
      relation comparator
        relates compared @card(0..),
        plays comparator:compared;
      entity variable
        plays comparator:compared;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $r isa comparator (compared: $v, compared: $r);
      $v isa variable;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $r  isa comparator (compared: $v, compared: $r);
      """
    Then answer size is: 1


  Scenario: relations between distinct concepts are not retrieved when matching concepts that relate to themselves
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa person, has ref 1;
       $y isa person, has ref 2;
       (friend: $x, friend: $y) isa friendship, has ref 0;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match (friend: $x, friend: $x) isa friendship;
       """
    Then answer size is: 0


  Scenario: matching a chain of relations only returns answers if there is a chain of the required length
    Given typeql schema query
      """
      define

      relation gift-delivery
        relates sender @card(0..),
        relates recipient @card(0..);

      person plays gift-delivery:sender,
        plays gift-delivery:recipient;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x1 isa person, has name "Soroush", has ref 0;
      $x2a isa person, has name "Martha", has ref 1;
      $x2b isa person, has name "Patricia", has ref 2;
      $x2c isa person, has name "Lily", has ref 3;

      gift-delivery (sender: $x1, recipient: $x2a);
      gift-delivery (sender: $x1, recipient: $x2b);
      gift-delivery (sender: $x1, recipient: $x2c);
      gift-delivery (sender: $x2a, recipient: $x2b);
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        gift-delivery (sender: $a, recipient: $b);
        gift-delivery (sender: $b, recipient: $c);
      """
    Then uniquely identify answer concepts
      | a         | b         | c         |
      | key:ref:0 | key:ref:1 | key:ref:2 |
    When get answers of typeql read query
      """
      match
        gift-delivery (sender: $a, recipient: $b);
        gift-delivery (sender: $b, recipient: $c);
        gift-delivery (sender: $c, recipient: $d);
      """
    Then answer size is: 0


  Scenario: when multiple relation instances exist with the same roleplayer, matching that player returns just 1 answer
    Given typeql schema query
       """
       define
       relation residency
         relates resident,
         owns ref @key;
       person plays residency:resident;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa person, has ref 0;
       $e links (employee: $x), isa employment, has ref 1;
       $f links (friend: $x), isa friendship, has ref 2;
       $r links (resident: $x), isa residency, has ref 3;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
       """
       match relation $t; $r isa $t;
       """
    Given uniquely identify answer concepts
      | r         | t                |
      | key:ref:1 | label:employment |
      | key:ref:2 | label:friendship |
      | key:ref:3 | label:residency  |
    When get answers of typeql read query
       """
       match ($x) isa $_;
       """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |
    When get answers of typeql read query
       """
       match ($x);
       """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |


  Scenario: an error is thrown when matching an entity type as if it were a role type
    Then typeql read query; fails
      """
      match (person: $x);
      """
    Then transaction is open: true


  Scenario: an error is thrown when matching an entity type as if it were a relation type
    Then typeql read query; fails
      """
      match person ($x);
      """
    Then transaction is open: true


  Scenario: an error is thrown when matching a non-existent type label as if it were a relation type
    Then typeql read query; fails
      """
      match bottle-of-rum ($x);
      """
    Then transaction is open: true


  Scenario: when matching a role type that doesn't exist, an error is thrown
    Then typeql read query; fails
      """
      match (rolein-rolein-rolein: $rolein);
      """
    Then transaction is open: true


  Scenario: when matching a role in a relation type that doesn't have that role, an error is thrown
    Then typeql read query; fails
      """
      match employment (friend: $x);
      """
    Then transaction is open: true


  Scenario: when matching a roleplayer in a relation that can't actually play that role, an error is thrown
    Then typeql read query; fails
      """
      match
      $x isa company;
      friendship ($x);
      """
    Then transaction is open: true

  # [SVL13] Relation type 'hetero-marriage' is already specialised by a supertype for 'marriage:spouse'
  @ignore
  Scenario: Relations can be queried with pairings of relation and role types that are not directly related to each other
    Given typeql schema query
       """
       define
       person plays marriage:spouse, plays hetero-marriage:husband, plays hetero-marriage:wife;
       relation marriage relates spouse @card(0..);
       relation hetero-marriage sub marriage, relates husband as spouse, relates wife as spouse;
       relation civil-marriage sub marriage;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $a isa person, has ref 1;
       $b isa person, has ref 2;
       (wife: $a, husband: $b) isa hetero-marriage;
       (spouse: $a, spouse: $b) isa civil-marriage;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $m links (wife: $x, husband: $y), isa hetero-marriage;
       """
    Then answer size is: 1
    Then typeql read query; fails
       """
       match $m links (wife: $x, husband: $y), isa civil-marriage;
       """
    Then transaction is open: false
    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $m links (wife: $x, husband: $y), isa marriage;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $m links (wife: $x, husband: $y);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $m links (spouse: $x, spouse: $y), isa hetero-marriage;
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match $m links (spouse: $x, spouse: $y), isa civil-marriage;
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match $m links (spouse: $x, spouse: $y), isa marriage;
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match $m links (spouse: $x, spouse: $y);
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match $m links (role: $x, role: $y), isa hetero-marriage;
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match $m links (role: $x, role: $y), isa civil-marriage;
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match $m links (role: $x, role: $y), isa marriage;
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match $m links (role: $x, role: $y);
       """
    Then answer size is: 4

  Scenario: Relations with players can be matched within schema transactions with different cardinalities
    # Init `parent` with the default card: 0..1
    Given typeql schema query
       """
       define
       person plays parentship:parent, plays parentship:child;
       relation parentship relates parent, relates child @card(1);
       """
    # Insert initial players
    Given typeql write query
       """
       insert
       $p1 isa person, has ref 1;
       $p2 isa person, has ref 2;
       (parent: $p1, child: $p2) isa parentship;
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1

    # Change the card to 0..4 (so the sum card of all the relationship's relates is <= 5, relation index limit)
    When typeql schema query
       """
       define
       parentship relates parent @card(0..4);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 1
    When transaction commits

    # New transaction
    When connection open schema transaction for database: typedb
    # Change the card to inf
    When typeql schema query
       """
       redefine
       parentship relates parent @card(0..);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 1

    # Insert a player
    When typeql write query
       """
       match
       $p1 isa person, has ref 1;
       $parentship isa parentship, links ($p1);
       insert
       $p3 isa person, has ref 3;
       $parentship links (parent: $p3);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 2

    # Change the card back to 0..4
    When typeql schema query
       """
       redefine
       parentship relates parent @card(0..4);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 2
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 2

    # Insert a player
    When typeql write query
       """
       match
       $p1 isa person, has ref 1;
       $parentship isa parentship, links ($p1);
       insert
       $p4 isa person, has ref 4;
       $parentship links (parent: $p4);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (parent: $p4, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 3
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 3

    # Change the card to inf !again! (same state for the first and the last inserted players in the transaction)
    When typeql schema query
       """
       redefine
       parentship relates parent @card(0..);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (parent: $p4, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 3
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 3

    # Insert a player
    When typeql write query
       """
       match
       $p1 isa person, has ref 1;
       $parentship isa parentship, links ($p1);
       insert
       $p5 isa person, has ref 5;
       $parentship links (parent: $p5);
       """
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 4
    When transaction commits

    # Verify that the result is retrieved correctly in all transactions
    # Schema
    When connection open schema transaction for database: typedb
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 4
    When transaction closes

    # Write
    When connection open write transaction for database: typedb
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 4
    When transaction closes

    # Read
    When connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, parent: $_);
       """
    Then answer size is: 4
    When get answers of typeql read query
       """
       match
       $p isa person;
       $result links (parent: $p, child: $_);
       """
    Then answer size is: 4


  Scenario: Relations deleted within schema transactions with different cardinalities are not matched
    Given typeql schema query
       """
       define
       entity parent-person sub person, plays parentship:parent, plays parentship:child;
       relation parentship relates parent, relates child;
       """
    Given typeql write query
       """
       insert
       $p1 isa parent-person, has ref 1;
       $p2 isa parent-person, has ref 2;
       $p3 isa parent-person, has ref 3;
       $p4 isa parent-person, has ref 4;
       (parent: $p1, child: $p2) isa parentship;
       (parent: $p3, child: $p4) isa parentship;
       """
    Given transaction commits

    Given connection open schema transaction for database: typedb
    When typeql write query
       """
       match
       $p1 isa parent-person, has ref 1;
       $parentship isa parentship, links (parent: $p1);
       delete
       $parentship;
       """
    When typeql schema query
       """
       define
       parentship relates parent @card(0..10), relates child @card(0..10);
       """
    When get answers of typeql read query
       """
       match $parentship isa parentship;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $result links (parent: $x, child: $y); select $result;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa parent-person, has ref 1;
       $result links (parent: $p1, child: $y);
       select $result;
       """
    Then answer size is: 0
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $result links (parent: $x, child: $y); select $result;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa parent-person, has ref 1;
       $result links (parent: $p1, child: $y);
       select $result;
       """
    Then answer size is: 0
    Given transaction closes

    # Requalify the type: the index is rebuilt and must not resurrect the deleted relation
    Given connection open schema transaction for database: typedb
    When typeql schema query
       """
       redefine parentship relates parent @card(0..1);
       """
    When typeql schema query
       """
       redefine parentship relates child @card(0..1);
       """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $parentship isa parentship;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $result links (parent: $x, child: $y); select $result;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa parent-person, has ref 1;
       $result links (parent: $p1, child: $y);
       select $result;
       """
    Then answer size is: 0

  Scenario: Players removed from relations within schema transactions are not matched
    Given typeql schema query
       """
       define
       entity team-person sub person, plays team:lead, plays team:member;
       relation team relates lead, relates member @card(0..3);
       """
    Given typeql write query
       """
       insert
       $lead isa team-person, has ref 1;
       $member1 isa team-person, has ref 2;
       $member2 isa team-person, has ref 3;
       team (lead: $lead, member: $member1, member: $member2);
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $team links (lead: $x, member: $y); select $x, $y;
       """
    Then answer size is: 2
    Given transaction closes

    Given connection open schema transaction for database: typedb
    When typeql write query
       """
       match
       $team isa team;
       $member2 isa team-person, has ref 3;
       delete
       links (member: $member2) of $team;
       """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $team links (lead: $x, member: $y); select $x, $y;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $member2 isa team-person, has ref 3;
       $result links (member: $member2);
       select $result;
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match
       $lead isa team-person, has ref 1;
       $member2 isa team-person, has ref 3;
       $result links (lead: $lead, member: $member2);
       select $result;
       """
    Then answer size is: 0


  Scenario: Players removed from one of their roles within schema transactions are still matched in their other roles
    Given typeql schema query
       """
       define
       entity crew-person sub person, plays crew:lead, plays crew:member, plays crew:coach;
       relation crew relates lead, relates member, relates coach;
       """
    Given typeql write query
       """
       insert
       $lead isa crew-person, has ref 1;
       $other isa crew-person, has ref 2;
       crew (lead: $lead, member: $other, coach: $other);
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $crew links (lead: $x, member: $y); select $x, $y;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $crew links (lead: $x, coach: $y); select $x, $y;
       """
    Then answer size is: 1
    Given transaction closes

    Given connection open schema transaction for database: typedb
    When typeql write query
       """
       match
       $crew isa crew;
       $other isa crew-person, has ref 2;
       delete
       links (member: $other) of $crew;
       """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $crew links (lead: $x, member: $y); select $x, $y;
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match $crew links (lead: $x, coach: $y); select $x, $y;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $crew links (coach: $x, lead: $y); select $x, $y;
       """
    Then answer size is: 1


  Scenario: Relations deleted on commit after losing their players within schema transactions are not matched as a role player
    Given typeql schema query
       """
       define
       entity club-person sub person, plays membership:member, plays registration:witness;
       relation membership relates member, plays registration:subject;
       relation registration relates subject, relates witness;
       """
    Given typeql write query
       """
       insert
       $member isa club-person, has ref 1;
       $witness isa club-person, has ref 2;
       $membership isa membership, links (member: $member);
       registration (subject: $membership, witness: $witness);
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $registration links (subject: $x, witness: $y); select $x, $y;
       """
    Then answer size is: 1
    Given transaction closes

    Given connection open schema transaction for database: typedb
    When typeql write query
       """
       match
       $membership isa membership, links (member: $member);
       delete
       links (member: $member) of $membership;
       """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $membership isa membership;
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match $registration links (witness: $y); select $y;
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match $registration links (subject: $x, witness: $y); select $x, $y;
       """
    Then answer size is: 0
    When get answers of typeql read query
       """
       match
       $witness isa club-person, has ref 2;
       $registration links (witness: $witness, subject: $x);
       select $x;
       """
    Then answer size is: 0


  Scenario Outline: Relations with players can be matched with small and big cardinalities before and after commits (<playsparentcard> <playschildcard> <relatesparentcard> <relateschildcard>)
    Given typeql schema query
       """
       define
       person plays parentship:parent, plays parentship:child;
       relation parentship relates parent, relates child;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $p1 isa person, has ref 1;
       $p2 isa person, has ref 2;
       (parent: $p1, child: $p2) isa parentship;
       """

    # Reads from a write transaction
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $p2 isa person, has ref 2;
       $result links (parent: $p1, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links (parent: $_, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links ($_, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links (child: $p2);
       """
    Then answer size is: 1
    When transaction commits

    When connection open read transaction for database: typedb
    # Reads from a read transaction
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $p2 isa person, has ref 2;
       $result links (parent: $p1, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p1 isa person, has ref 1;
       $result links (parent: $p1);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links (parent: $_, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links ($_, child: $p2);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p2 isa person, has ref 2;
       $result links (child: $p2);
       """
    Then answer size is: 1
    When transaction closes

    When connection open schema transaction for database: typedb
    When typeql schema query
       """
       define
       person plays parentship:parent @card(<playsparentcard>), plays parentship:child @card(<playschildcard>);
       relation parentship relates parent @card(<relatesparentcard>), relates child @card(<relateschildcard>);
       """
    When typeql write query
       """
       insert
       $p3 isa person, has ref 3;
       $p4 isa person, has ref 4;
       (parent: $p3, child: $p4) isa parentship;
       """

    # Reads from a schema transaction
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $p4 isa person, has ref 4;
       $result links (parent: $p3, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (parent: $_, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links ($_, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (child: $p4);
       """
    Then answer size is: 1
    When transaction commits

    When connection open read transaction for database: typedb
    # Reads from a read transaction
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $p4 isa person, has ref 4;
       $result links (parent: $p3, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p3 isa person, has ref 3;
       $result links (parent: $p3);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (parent: $_, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links ($_, child: $p4);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p4 isa person, has ref 4;
       $result links (child: $p4);
       """
    Then answer size is: 1
    When transaction closes

    When connection open write transaction for database: typedb
    When typeql write query
       """
       insert
       $p5 isa person, has ref 5;
       $p6 isa person, has ref 6;
       (parent: $p5, child: $p6) isa parentship;
       """

    # Reads from a write transaction
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $p6 isa person, has ref 6;
       $result links (parent: $p5, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links (parent: $_, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links ($_, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links (child: $p6);
       """
    Then answer size is: 1
    When transaction commits

    When connection open schema transaction for database: typedb
    When typeql schema query
       """
       undefine
       @card from person plays parentship:parent;
       @card from person plays parentship:child;
       @card from parentship relates parent;
       @card from parentship relates child;
       """

    # Reads from a schema transaction
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $p6 isa person, has ref 6;
       $result links (parent: $p5, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p5 isa person, has ref 5;
       $result links (parent: $p5);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links (parent: $_, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links ($_, child: $p6);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p6 isa person, has ref 6;
       $result links (child: $p6);
       """
    Then answer size is: 1

    When typeql write query
       """
       insert
       $p7 isa person, has ref 7;
       $p8 isa person, has ref 8;
       (parent: $p7, child: $p8) isa parentship;
       """

    # Reads from a schema transaction
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $p8 isa person, has ref 8;
       $result links (parent: $p7, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links (parent: $_, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links ($_, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links (child: $p8);
       """
    Then answer size is: 1
    When transaction commits

    When connection open read transaction for database: typedb
    # Reads from a read transaction
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $p8 isa person, has ref 8;
       $result links (parent: $p7, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7, child: $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7, $_);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p7 isa person, has ref 7;
       $result links (parent: $p7);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links (parent: $_, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links ($_, child: $p8);
       """
    Then answer size is: 1
    When get answers of typeql read query
       """
       match
       $p8 isa person, has ref 8;
       $result links (child: $p8);
       """
    Then answer size is: 1

    Examples:
      | playsparentcard | playschildcard | relatesparentcard | relateschildcard |
      | 0..1            | 0..1           | 0..1              | 0..1             |
      | 0..             | 0..            | 0..               | 0..              |
      | 0..1            | 0..1           | 0..2              | 1..3             |
      | 0..1            | 0..10          | 1..10             | 0..              |


  Scenario: Cardinalities of owns, relates, and plays do not affect match results
    # Init and validate the first database with set, mostly limited cardinalities
    Given transaction closes
    Given connection create database: typedb-origin
    When connection open schema transaction for database: typedb-origin
    When typeql schema query
      """
      define
        entity person,
          plays parentship:parent @card(0..3),
          plays parentship:child @card(0..1),
          plays friendship:friend @card(0..),
          owns name @card(0..3),
          owns age @card(0..1),
          owns email @card(0..);

        relation parentship,
          relates parent @card(0..3),
          relates child @card(0..1);

        relation friendship,
          relates friend @card(0..);

        attribute name value string;
        attribute age value integer;
        attribute email value string;
      """
    When typeql write query
      """
      insert
        $p1 isa person,
          has name "P1",
          has name "P1 Name",
          has name "P1 Name Full",
          has age 101,
          has email "p1@typedb.com",
          has email "p1@gmail.com";
        $p2 isa person,
          has name "P2",
          has name "P2 Name",
          has age 102,
          has email "p2@typedb.com",
          has email "p2@gmail.com";
        $p3 isa person,
          has name "P3",
          has email "p3@typedb.com";
        $p4 isa person,
          has name "P4";
        $p5 isa person,
          has name "P5";
        (parent: $p1, parent: $p2, parent: $p3, child: $p4) isa parentship;
        (parent: $p1, parent: $p2, child: $p3) isa parentship;
        (parent: $p5, child: $p2) isa parentship;
        (child: $p1) isa parentship;
        (friend: $p1, friend: $p4) isa friendship;
        (friend: $p1) isa friendship;
      """
    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_, parent: $_) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0
    When transaction commits

    # Init and validate another database with infinite cardinalities. Match should work the same for the same data
    When connection create database: typedb-alternative
    When connection open schema transaction for database: typedb-alternative
    When typeql schema query
      """
      define
        entity person,
          plays parentship:parent @card(0..),
          plays parentship:child @card(0..),
          plays friendship:friend @card(0..),
          owns name @card(0..),
          owns age @card(0..),
          owns email @card(0..);

        relation parentship,
          relates parent @card(0..),
          relates child @card(0..);

        relation friendship,
          relates friend @card(0..);

        attribute name value string;
        attribute age value integer;
        attribute email value string;
      """
    When typeql write query
      """
      insert
        $p1 isa person,
          has name "P1",
          has name "P1 Name",
          has name "P1 Name Full",
          has age 101,
          has email "p1@typedb.com",
          has email "p1@gmail.com";
        $p2 isa person,
          has name "P2",
          has name "P2 Name",
          has age 102,
          has email "p2@typedb.com",
          has email "p2@gmail.com";
        $p3 isa person,
          has name "P3",
          has email "p3@typedb.com";
        $p4 isa person,
          has name "P4";
        $p5 isa person,
          has name "P5";
        (parent: $p1, parent: $p2, parent: $p3, child: $p4) isa parentship;
        (parent: $p1, parent: $p2, child: $p3) isa parentship;
        (parent: $p5, child: $p2) isa parentship;
        (child: $p1) isa parentship;
        (friend: $p1, friend: $p4) isa friendship;
        (friend: $p1) isa friendship;
      """
    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    # TODO: https://github.com/typedb/typedb/issues/7597
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_) isa parentship;
#      """
#    Then answer size is: 1
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
#      """
#    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0
    When transaction commits

    # Validate the first database one more time through a read transaction
    When connection open read transaction for database: typedb-origin
    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    # TODO: https://github.com/typedb/typedb/issues/7597
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_) isa parentship;
#      """
#    Then answer size is: 1
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
#      """
#    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0
    When transaction closes

    # Validate the second database one more time through a read transaction
    When connection open read transaction for database: typedb-alternative
    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    # TODO: https://github.com/typedb/typedb/issues/7597
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_) isa parentship;
#      """
#    Then answer size is: 1
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
#      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0
    When transaction closes

    # Set cardinalities to potentially influence relation indices, revalidate
    When connection open schema transaction for database: typedb-alternative
    When typeql schema query
      """
      redefine person plays parentship:parent @card(0..3);
      """
    When typeql schema query
      """
      redefine person plays parentship:child @card(0..1);
      """
    When typeql schema query
      """
      redefine person owns name @card(0..3);
      """
    When typeql schema query
      """
      redefine person owns age @card(0..1);
      """
    When typeql schema query
      """
      redefine parentship relates parent @card(0..3);
      """
    When typeql schema query
      """
      redefine parentship relates child @card(0..1);
      """

    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    # TODO: https://github.com/typedb/typedb/issues/7597
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_) isa parentship;
#      """
#    Then answer size is: 1
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
#      """
#    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0
    When transaction commits

    # Validate the second database again through a read transaction
    When connection open read transaction for database: typedb-alternative
    When get answers of typeql read query
      """
      match
        $p isa person;
        ($p) isa parentship;
      """
    Then answer size is: 5
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p) isa parentship;
      """
    Then answer size is: 4
    When get answers of typeql read query
      """
      match
        $p isa person;
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, child: $_) isa parentship;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person;
        (child: $p, parent: $_) isa parentship;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1";
        (parent: $p, parent: $_) isa parentship;
      """
    Then answer size is: 1
    # TODO: https://github.com/typedb/typedb/issues/7597
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_) isa parentship;
#      """
#    Then answer size is: 1
#    When get answers of typeql read query
#      """
#      match
#        $p isa person, has name "P1";
#        (parent: $p, parent: $_, parent: $_, child: $_) isa parentship;
#      """
#    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        (parent: $p1, parent: $p2) isa parentship;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p2 isa person, has name "P2";
        $parentship isa parentship, links (parent: $p1, parent: $p2);
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
        $p3 isa person, has name "P3";
        $parentship isa parentship, links (parent: $p1, parent: $p3);
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p1 isa person, has name "P1";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p2 isa person, has name "P2";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p4 isa person, has name "P4";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P1 Name";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name "P2 Name";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p1@typedb.com";
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email "p3@typedb.com";
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has email $e;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P1", has name $n;
      """
    Then answer size is: 3
    When get answers of typeql read query
      """
      match
        $p isa person, has name "P4", has email $n;
      """
    Then answer size is: 0


  Scenario: When some relations do not satisfy the query, the correct ones are still found
    Given typeql schema query
      """
      define
      entity car plays ownership:owned, owns ref @key;
      person plays ownership:owner;
      company plays ownership:owner;
      relation ownership relates owned, relates owner, owns is-insured;
      attribute is-insured value boolean;
      """
    Given transaction commits
    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      ownership (owned: $c1, owner: $company), has is-insured true;
      $c1 isa car, has ref 0; $company isa company, has ref 1;
      """
    Given transaction commits
    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      ownership (owned: $c2, owner: $person), has is-insured true;
      $c2 isa car, has ref 2; $person isa person, has ref 3;
      """
    Given transaction commits
    Given connection open read transaction for database: typedb
    When get answers of typeql read query
    """
    match $r links (owner: $x), isa ownership, has is-insured true; $x isa person;
    """
    Then answer size is: 1


# TODO: 3.x: Uncomment "as!" steps when it is implemented
  Scenario: match 'as' pattern works similarly to `sub`
    Given typeql schema query
      """
      define
      relation parentship relates parent, relates child;
      relation fathership sub parentship, relates father as parent, relates father-child as child;
      relation adoption relates adopter, relates adoptee;
      relation child-adoption sub adoption, relates child as adoptee;
      relation boy-adoption sub child-adoption, relates boy as child;
      """
    Given transaction commits

    When connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
      $x relates $_ as parentship:child;
      """
    Then uniquely identify answer concepts
      | x                |
      | label:fathership |
      | label:parentship |

#    When get answers of typeql read query
#      """
#      match
#      $x relates $_ as! parentship:child;
#      """
#    Then uniquely identify answer concepts
#      | x                |
#      | label:fathership |

    When get answers of typeql read query
      """
      match
      $x relates $_ as child;
      """
    Then uniquely identify answer concepts
      | x                    |
      | label:parentship     |
      | label:fathership     |
      | label:boy-adoption   |
      | label:child-adoption |

#    When get answers of typeql read query
#      """
#      match
#      $x relates $_ as! child;
#      """
#    Then uniquely identify answer concepts
#      | x                  |
#      | label:fathership   |
#      | label:boy-adoption |

    When get answers of typeql read query
      """
      match
      $x relates $_ as parentship:parent;
      """
    Then uniquely identify answer concepts
      | x                |
      | label:parentship |
      | label:fathership |

#    When get answers of typeql read query
#      """
#      match
#      $x relates $_ as! parentship:parent;
#      """
#    Then uniquely identify answer concepts
#      | x                |
#      | label:fathership |

    When get answers of typeql read query
      """
      match
      $x relates $_ as parent;
      """
    Then uniquely identify answer concepts
      | x                |
      | label:parentship |
      | label:fathership |

#    When get answers of typeql read query
#      """
#      match
#      $x relates $_ as! parent;
#      """
#    Then uniquely identify answer concepts
#      | x                |
#      | label:fathership |

    When get answers of typeql read query
      """
      match
      $_ relates $x as parentship:child;
      """
    Then uniquely identify answer concepts
      | x                             |
      | label:parentship:child        |
      | label:fathership:father-child |

    When get answers of typeql read query
      """
      match
      $y relates $x;
      $x sub parentship:child;
      """
    Then uniquely identify answer concepts
      | x                             | y                |
      | label:parentship:child        | label:parentship |
      | label:parentship:child        | label:fathership |
      | label:fathership:father-child | label:fathership |

#    When get answers of typeql read query
#      """
#      match
#      $_ relates $x as! parentship:child;
#      """
#    Then uniquely identify answer concepts
#      | x                  |
#      | label:fathership:father-child |

    When get answers of typeql read query
      """
      match
      $y relates $x;
      $x sub! parentship:child;
      """
    Then uniquely identify answer concepts
      | x                             | y                |
      | label:fathership:father-child | label:fathership |

    When get answers of typeql read query
      """
      match
      $_ relates $x as child;
      """
    Then uniquely identify answer concepts
      | x                             |
      | label:parentship:child        |
      | label:fathership:father-child |
      | label:child-adoption:child    |
      | label:boy-adoption:boy        |

#    When get answers of typeql read query
#      """
#      match
#      $_ relates $x as! child;
#      """
#    Then uniquely identify answer concepts
#      | x                             |
#      | label:fathership:father-child |
#      | label:boy-adoption:boy        |

    When get answers of typeql read query
      """
      match
      $_ relates $x as parentship:parent;
      """
    Then uniquely identify answer concepts
      | x                       |
      | label:parentship:parent |
      | label:fathership:father |

#    When get answers of typeql read query
#      """
#      match
#      $_ relates $x as! parentship:parent;
#      """
#    Then uniquely identify answer concepts
#      | x                       |
#      | label:fathership:father |

    When get answers of typeql read query
      """
      match
      $_ relates $x as parent;
      """
    Then uniquely identify answer concepts
      | x                       |
      | label:parentship:parent |
      | label:fathership:father |

#    When get answers of typeql read query
#      """
#      match
#      $_ relates $x as! parent;
#      """
#    Then uniquely identify answer concepts
#      | x                       |
#      | label:fathership:father |

  ##############
  # ATTRIBUTES #
  ##############

  Scenario: match value pattern works for all built-in value types
    Given typeql schema query
      """
      define
      attribute root @abstract;
      attribute age, value integer;
      attribute name, value string;
      attribute is-new, value boolean;
      attribute success, value double;
      attribute balance, value decimal;
      attribute birth-date, value date;
      attribute birth-time, value datetime;
      attribute current-time, value datetime-tz;
      attribute expiration, value duration;
      """
    Given transaction commits

    Given connection open schema transaction for database: typedb
    When get answers of typeql read query
      """
      match
      $lo value integer;
      $st value string;
      $bo value boolean;
      $do value double;
      $de value decimal;
      $date value date;
      $datet value datetime;
      $datet-t value datetime-tz;
      $du value duration;

      not { $st label email; };
      not { $lo label ref; };
      """
    Then uniquely identify answer concepts
      | lo        | st         | bo           | do            | de            | date             | datet            | datet-t            | du               |
      | label:age | label:name | label:is-new | label:success | label:balance | label:birth-date | label:birth-time | label:current-time | label:expiration |

    When typeql schema query
      """
      define
      balance @abstract;
      attribute shared-balance @abstract, sub balance;
      attribute family-surname sub shared-balance;
      attribute loading-time sub root, value duration;
      """
    When transaction commits

    When connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
      $de value decimal;
      """
    Then uniquely identify answer concepts
      | de                   |
      | label:balance        |
      | label:shared-balance |
      | label:family-surname |

    When get answers of typeql read query
      """
      match
      $du value duration;
      """
    Then uniquely identify answer concepts
      | du                 |
      | label:expiration   |
      | label:loading-time |

    When get answers of typeql read query
      """
      match
      $datet value datetime;
      """
    Then uniquely identify answer concepts
      | datet            |
      | label:birth-time |


  Scenario Outline: '<type>' attributes can be matched by value
    Given typeql schema query
       """
       define attribute <attr> @independent, value <type>;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert $n isa <attr> <value>;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $a isa <attr> <value>;
       """
    Then uniquely identify answer concepts
      | a                   |
      | attr:<attr>:<value> |

    Examples:
      | attr              | type        | value                              |
      | is-alive          | boolean     | true                               |
      | age               | integer     | 21                                 |
      | score             | double      | 123.456                            |
      | balance           | decimal     | 123.456dec                         |
      | name              | string      | "alice"                            |
      | birth-date        | date        | 1990-01-01                         |
      | event-datetime    | datetime    | 1990-01-01T11:22:33.123456789      |
      | global-date       | datetime-tz | 1990-01-01T11:22:33 Asia/Kathmandu |
      | global-date       | datetime-tz | 1990-01-01T11:22:33-0100           |
      | schedule-interval | duration    | P1Y2M3DT4H5M6.789S                 |
      | schedule-interval | duration    | P1Y2M3DT4H5M6S                     |


    # TODO: Add tests for structs


  Scenario Outline: when matching a '<type>' attribute by a value that doesn't exist, an empty answer is returned
    Given typeql schema query
      """
      define attribute <attr> value <type>;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $a isa <attr> <value>;
      """
    Then answer size is: 0

    Examples:
      | attr        | type        | value                    |
      | colour      | string      | "Green"                  |
      | calories    | integer     | 1761                     |
      | grams       | double      | 9.6                      |
      | gluten-free | boolean     | false                    |
      | use-by-date | datetime    | 2020-06-16               |
      | global-date | datetime-tz | 1990-01-01T11:22:33-0100 |
      | interval    | duration    | P1Y2M3DT4H5M6.789S       |


  Scenario: 'contains' matches strings that contain the specified substring
    Given typeql schema query
    """
    define
    attribute name @independent, value string;
    """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa name "Seven Databases in Seven Weeks";
       $y isa name "Four Weddings and a Funeral";
       $z isa name "Fun Facts about Space";
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $x isa name contains "Fun";
       """
    Then uniquely identify answer concepts
      | x                                     |
      | attr:name:Four Weddings and a Funeral |
      | attr:name:Fun Facts about Space       |


  # NOTE for implementation: we should be using Unicode full case folding for this, not just `.to_lowercase`
  Scenario: 'contains' performs a case-insensitive match
    Given typeql schema query
    """
    define
    attribute name @independent, value string;
    """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa name "The Phantom of the Opera";
       $y isa name "Pirates of the Caribbean";
       $z isa name "Mr. Bean";
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $x isa name contains "Bean";
       """
    Then uniquely identify answer concepts
      | x                                  |
      | attr:name:Pirates of the Caribbean |
      | attr:name:Mr. Bean                 |


  Scenario: 'contains' between string attribute variables matches strings that contain the other
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Alice Smith", has name "smith", has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $p has name $a;
        $p has name $b;
        $a contains $b;
        not { $a is $b; };
      """
    Then uniquely identify answer concepts
      | p         | a                       | b                 |
      | key:ref:0 | attr:name:"Alice Smith" | attr:name:"smith" |


  Scenario Outline: 'contains' between two '<type>' attribute variables is only allowed for strings
    Given typeql schema query
      """
      define attribute <attr> @independent, value <type>;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert $x isa <attr> <value>;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query<contains-result>
      """
      match
        $a isa <attr>;
        $b isa <attr>;
        $a contains $b;
      """

    Examples:
      | attr              | type        | value                              | contains-result                                                                            |
      | nickname          | string      | "alice"                            |                                                                                            |
      | is-alive          | boolean     | true                               | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | shoe-size         | integer     | 21                                 | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | score             | double      | 123.456                            | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | balance           | decimal     | 123.456dec                         | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | birth-date        | date        | 1990-01-01                         | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | event-datetime    | datetime    | 1990-01-01T11:22:33.123456789      | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | global-date       | datetime-tz | 1990-01-01T11:22:33 Asia/Kathmandu | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | schedule-interval | duration    | P1Y2M3DT4H5M6.789S                 | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |


  Scenario: 'like' matches strings that match the specified regex
    Given typeql schema query
    """
    define
    attribute name @independent, value string;
    """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa name "ABC123";
       $y isa name "123456";
       $z isa name "9";
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
       """
       match $x isa name like "^[0-9]+$";
       """
    Then uniquely identify answer concepts
      | x                |
      | attr:name:123456 |
      | attr:name:9      |


  Scenario: 'like' expects string literals as regex
    Given transaction closes
    Given connection open read transaction for database: typedb
    Then typeql read query; fails with a message containing: "Expected a string literal as regex"
    """
    match
    let $x = "alice@example.com";
    $x like 12;
    """
    Then typeql read query; fails with a message containing: "Expected a string literal as regex"
    """
    match
    let $x = "alice@example.com";
    let $regex = "[a-z]+@[a-z]+\\.[a-z]+";
    $x like $regex;
    """
    Then typeql read query; fails with a message containing: "The regular expression failed compilation: '[a-z+@[a-z]+\.[a-z]+'."
    """
    match
    let $x = "alice@example.com";
    $x like "[a-z+@[a-z]+\\.[a-z]+";
    """
    When get answers of typeql read query
    """
    match
    let $x = "alice@example.com";
    $x like "[a-z]+@[a-z]+\\.[a-z]+";
    """
    Then answer size is: 1
    When get answers of typeql read query
    """
    match
    let $x = "alice@local";
    $x like "[a-z]+@[a-z]+\\.[a-z]+";
    """
    Then answer size is: 0


   # TODO: 3.x: Do we need a more realistic IID for the attribute?
  Scenario: when querying for a non-existent attribute type iid, an empty result is returned
    When get answers of typeql read query
      """
      match $x has name $y; $x iid 0x1e00000000001234567890;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match $x has name $y; $y iid 0x1e00000000001234567890;
      """
    Then answer size is: 0

  # TODO: this test uses attributes, but is ultimately testing the traversal structure,
  #       such that match query does not throw. Perhaps we should introduce a new feature file
  #       containing a new set of scenarios that test: traversal structure, plan and procedure
  Scenario: Traversal planner can handle "loops" in the traversal structure
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name 'alice', has ref 0;
      $y isa person, has name 'alice', has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
      $x isa person, has $n;
      $y isa person, has $n;
      """

  Scenario: `isa!` matches only attributes of the specific type, while `isa` all attributes of this type and subtypes
    Given transaction commits

    Given connection open schema transaction for database: typedb
    Given typeql schema query
      """
      define
      attribute valueless-name @abstract;
      name sub valueless-name;
      attribute first-name sub name;
      attribute second-name sub name;
      attribute passport-first-name sub first-name;
      person owns first-name @card(0..2), owns second-name, owns passport-first-name;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person,
        has name "Allie Morgan",
        has first-name "Allie",
        has second-name "Morgan",
        has passport-first-name "Alice",
        has ref 0;
      """
    Given transaction commits
    Given connection open read transaction for database: typedb

    When get answers of typeql read query
      """
      match $a isa valueless-name;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:name:"Allie Morgan"         |
      | attr:first-name:"Allie"          |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

    Then typeql read query; fails with a message containing: "Type-inference was unable to find compatible types for the pair of variables"
      """
      match $a isa! valueless-name;
      """
    When transaction closes
    When connection open read transaction for database: typedb

    When get answers of typeql read query
      """
      match $a isa name;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:name:"Allie Morgan"         |
      | attr:first-name:"Allie"          |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $a isa! name;
      """
    Then uniquely identify answer concepts
      | a                        |
      | attr:name:"Allie Morgan" |

    When get answers of typeql read query
      """
      match $a isa first-name;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:first-name:"Allie"          |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $a isa! first-name;
      """
    Then uniquely identify answer concepts
      | a                       |
      | attr:first-name:"Allie" |

    When get answers of typeql read query
      """
      match $a isa second-name;
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match $a isa! second-name;
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match $a isa passport-first-name;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $a isa! passport-first-name;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match
      $a isa name;
      not { $a isa passport-first-name; };
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:name:"Allie Morgan"  |
      | attr:first-name:"Allie"   |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match
      $a isa name;
      not { $a isa! passport-first-name; };
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:name:"Allie Morgan"  |
      | attr:first-name:"Allie"   |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match
      $a isa name;
      not { $a isa first-name; };
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:name:"Allie Morgan"  |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match
      $a isa name;
      not { $a isa! first-name; };
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:name:"Allie Morgan"         |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

  Scenario: Not owned attributes can be matched only if their types are independent
    Given transaction commits

    Given connection open schema transaction for database: typedb
    Given typeql schema query
      """
      define
      attribute valueless-name @abstract @independent;
      attribute name value string, sub valueless-name;

      attribute age @independent, value integer;
      attribute dog-age sub age;

      attribute birth-info @abstract;
      attribute birth-date value date, sub birth-info;
      attribute official-birth-date sub birth-date;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When get answers of typeql write query
      """
      insert
      $n isa name "Bob"; # independent: inherited
      $a isa age 25; # independent: declared
      $da isa dog-age 7; # independent: inherited
      $bd isa birth-date 2025-02-11; # not independent
      $obd isa official-birth-date 2025-02-12; # not independent
      """
    Then uniquely identify answer concepts
      | n               | a           | da             | bd                         | obd                                 |
      | attr:name:"Bob" | attr:age:25 | attr:dog-age:7 | attr:birth-date:2025-02-11 | attr:official-birth-date:2025-02-12 |

    When get answers of typeql read query
      """
      match
      $a isa name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |
    When get answers of typeql read query
      """
      match
      $a isa! name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |

    When get answers of typeql read query
      """
      match
      $a isa age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:age:25    |
      | attr:dog-age:7 |
    When get answers of typeql read query
      """
      match
      $a isa! age;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:25 |

    When get answers of typeql read query
      """
      match
      $a isa dog-age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:dog-age:7 |
    When get answers of typeql read query
      """
      match
      $a isa! dog-age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:dog-age:7 |

    When get answers of typeql read query
      """
      match
      $a isa birth-date;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
      $a isa! birth-date;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
      $a isa official-birth-date;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
      $a isa! official-birth-date;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
      $a isa valueless-name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |

    When get answers of typeql read query
      """
      match
      $a isa birth-info;
      """
    Then answer size is: 0

    When transaction commits
    When connection open read transaction for database: typedb

    When get answers of typeql read query
      """
      match
      $a isa name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |
    When get answers of typeql read query
      """
      match
      $a isa! name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |

    When get answers of typeql read query
      """
      match
      $a isa age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:age:25    |
      | attr:dog-age:7 |
    When get answers of typeql read query
      """
      match
      $a isa! age;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:25 |

    When get answers of typeql read query
      """
      match
      $a isa dog-age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:dog-age:7 |
    When get answers of typeql read query
      """
      match
      $a isa! dog-age;
      """
    Then uniquely identify answer concepts
      | a              |
      | attr:dog-age:7 |

    When get answers of typeql read query
      """
      match
      $a isa birth-date;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
      $a isa! birth-date;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
      $a isa official-birth-date;
      """
    Then answer size is: 0
    When get answers of typeql read query
      """
      match
      $a isa! official-birth-date;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
      $a isa valueless-name;
      """
    Then uniquely identify answer concepts
      | a               |
      | attr:name:"Bob" |

    When get answers of typeql read query
      """
      match
      $a isa birth-info;
      """
    Then answer size is: 0

    Then typeql read query; fails with a message containing: "Type-inference was unable to find compatible types for the pair of variables"
      """
      match
      $a isa! valueless-name;
      """
    When transaction closes

    When connection open write transaction for database: typedb
    Then typeql read query; fails with a message containing: "Type-inference was unable to find compatible types for the pair of variables"
      """
      match
      $a isa! birth-info;
      """

  #######################
  # ATTRIBUTE OWNERSHIP #
  #######################

  Scenario: 'has' can be used to match things that own any instance of the specified attribute
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Leila", has ref 0;
      $y isa person, has ref 1;
      $c isa company, has name "TypeDB", has ref 2;
      $d isa company, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has name $y;
      """
    Then uniquely identify answer concepts
      | x         | y                  |
      | key:ref:0 | attr:name:"Leila"  |
      | key:ref:2 | attr:name:"TypeDB" |


  Scenario: using the 'attribute' meta label, 'has' can match things that own any attribute with a specified value
    Given typeql schema query
      """
      define
      attribute shoe-size value integer;
      person owns shoe-size;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has age 9, has ref 0;
      $y isa person, has shoe-size 9, has ref 1;
      $z isa person, has age 12, has shoe-size 12, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has $_ 9;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |
      | key:ref:1 |


  Scenario: when an attribute instance is fully specified, 'has' matches its owners
    Given typeql schema query
      """
      define
      friendship owns age;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Zoe", has age 21, has ref 0;
      $y links (friend: $x), isa friendship, has age 21, has ref 1;
      $w isa person, has ref 2;
      $v links (friend: $x, friend: $w), isa friendship, has age 7, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has age 21;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |
      | key:ref:1 |


  Scenario: 'has' matches an attribute's owner even if it owns more attributes of the same type
    Given typeql schema query
      """
      define
      attribute lucky-number value integer;
      person owns lucky-number @card(0..);
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has lucky-number 10, has lucky-number 20, has lucky-number 30, has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has lucky-number 20;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |


  Scenario: an error is thrown when matching by attribute ownership, when the owned thing is actually an entity
    Then typeql read query; fails
      """
      match $x has person "Luke";
      """
    Then transaction is open: true


  Scenario: exception is thrown when matching by an attribute ownership, if the owner can't actually own it
    Then typeql read query; fails
      """
      match $x isa company, has age $n;
      """
    Then transaction is open: true


  Scenario: an error is thrown when matching by attribute ownership, when the owned type label doesn't exist
    Then typeql read query; fails
      """
      match $x has bananananananana "rama";
      """
    Then transaction is open: true


  Scenario: All instances of the matched attributes that an owner has are returned
    Given transaction commits

    Given connection open schema transaction for database: typedb
    Given typeql schema query
      """
      define
      attribute first-name sub name;
      attribute second-name sub name;
      attribute passport-first-name sub first-name;
      person owns first-name @card(0..2), owns second-name, owns passport-first-name;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person,
        has name "Allie Morgan",
        has first-name "Allie",
        has second-name "Morgan",
        has passport-first-name "Alice",
        has ref 0;
      """
    Given transaction commits
    Given connection open read transaction for database: typedb

    When get answers of typeql read query
      """
      match $_ has $a;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:ref:0                       |
      | attr:name:"Allie Morgan"         |
      | attr:first-name:"Allie"          |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $_ has name $a;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:name:"Allie Morgan"         |
      | attr:first-name:"Allie"          |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $_ has first-name $a;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:first-name:"Allie"          |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $_ has second-name $a;
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match $_ has passport-first-name $a;
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match
      $_ has name $a;
      not { $a isa! passport-first-name; };
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:name:"Allie Morgan"  |
      | attr:first-name:"Allie"   |
      | attr:second-name:"Morgan" |

    When get answers of typeql read query
      """
      match $_ has name $a;
      not { $a isa! first-name; };
      """
    Then uniquely identify answer concepts
      | a                                |
      | attr:name:"Allie Morgan"         |
      | attr:second-name:"Morgan"        |
      | attr:passport-first-name:"Alice" |

    When get answers of typeql read query
      """
      match $_ has name $a;
      not { $a isa first-name; };
      """
    Then uniquely identify answer concepts
      | a                         |
      | attr:name:"Allie Morgan"  |
      | attr:second-name:"Morgan" |

  ##############################
  # ATTRIBUTE VALUE COMPARISON #
  ##############################

  Scenario: when things own attributes of different types but the same value, they match by equality
    Given typeql schema query
      """
      define
      attribute start-date value date;
      attribute graduation-date value date;
      person owns graduation-date;
      employment owns start-date;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "James", has ref 0, has graduation-date 2009-07-16;
      $r links (employee: $x), isa employment, has start-date 2009-07-16, has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa person, has graduation-date $date;
        $r links (employee: $x), isa employment, has start-date == $date;
      """
    Then answer size is: 1
    Then uniquely identify answer concepts
      | x         | r         | date                            |
      | key:ref:0 | key:ref:1 | attr:graduation-date:2009-07-16 |


  Scenario: 'has $attr == $x' matches owners of any instance '$y' of '$attr' where '$y' and '$x' are equal by value
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Susie", has age 16, has ref 0;
      $y isa person, has name "Donald", has age 25, has ref 1;
      $z isa person, has name "Ralph", has age 18, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has age == 16;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |


  Scenario: 'has $attr > $x' matches owners of any instance '$y' of '$attr' where '$y > $x'
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Susie", has age 16, has ref 0;
      $y isa person, has name "Donald", has age 25, has ref 1;
      $z isa person, has name "Ralph", has age 18, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has age > 18;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:1 |


  Scenario: 'has $attr < $x' matches owners of any instance '$y' of '$attr' where '$y < $x'
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Susie", has age 16, has ref 0;
      $y isa person, has name "Donald", has age 25, has ref 1;
      $z isa person, has name "Ralph", has age 18, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has age < 18;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |


  Scenario: 'has $attr != $x' matches owners of any instance '$y' of '$attr' where '$y != $x'
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Susie", has age 16, has ref 0;
      $y isa person, has name "Donald", has age 25, has ref 1;
      $z isa person, has name "Ralph", has age 18, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has age != 18;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |
      | key:ref:1 |


  Scenario: string attributes are matched exactly by equality, whether stored inline or hashed
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person,
        has name "https://example.com/item/001",
        has name "https://example.com/item/extra/1",
        has name "https://example.com/item/extra/2",
        has name "https://example.com/item/extra/3",
        has ref 0;
      $y isa person, has name "https://example.com/item/002", has ref 1;
      $z isa person, has name "https://example.com/item/010", has ref 2;
      $p isa person, has name "abcdefghijklmnop", has ref 3;
      $q isa person, has name "abcdefghijklmnopq", has ref 4;
      $r isa person, has name "abcdefghijklmnopqr", has ref 5;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $n isa name;
        $n == "https://example.com/item/002";
      """
    Then uniquely identify answer concepts
      | n                                        |
      | attr:name:"https://example.com/item/002" |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n == "https://example.com/item/002";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:1 | attr:name:"https://example.com/item/002" |

    When get answers of typeql read query
      """
      match $x isa person, has name "https://example.com/item/extra/2";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 0;
        $x has name $n;
        $n == "https://example.com/item/001";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:0 | attr:name:"https://example.com/item/001" |

    When get answers of typeql read query
      """
      match $x isa person, has ref 0, has name "https://example.com/item/extra/3";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 1;
        $x has name "https://example.com/item/001";
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n == "https://example.com/item/003";
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 0;
        $x has name $n;
        $n != "https://example.com/item/001";
      """
    Then uniquely identify answer concepts
      | x         | n                                            |
      | key:ref:0 | attr:name:"https://example.com/item/extra/1" |
      | key:ref:0 | attr:name:"https://example.com/item/extra/2" |
      | key:ref:0 | attr:name:"https://example.com/item/extra/3" |

    When get answers of typeql read query
      """
      match $x isa person, has name "abcdefghijklmnopq";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:4 |

    When get answers of typeql read query
      """
      match
        $n isa name;
        $n == "abcdefghijklmnopq";
      """
    Then uniquely identify answer concepts
      | n                             |
      | attr:name:"abcdefghijklmnopq" |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n == "abcdefghijklmnop";
      """
    Then uniquely identify answer concepts
      | x         | n                            |
      | key:ref:3 | attr:name:"abcdefghijklmnop" |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 5;
        $x has name "abcdefghijklmnopqr";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:5 |


  Scenario: string attributes are matched correctly by range comparisons, whether stored inline or hashed
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $w isa person,
        has name "https://a-long-host.org/x",
        has name "https://e",
        has name "https://example.com/item/001",
        has name "https://example.com/item/extra/1",
        has name "https://example.com/item/extra/2",
        has ref 0;
      $x isa person, has name "https://example", has name "https://example.com/item/002", has ref 1;
      $y isa person, has name "https://example.", has name "https://example.com/item/010", has name "https://m", has ref 2;
      $z isa person, has name "https://zzz-long-host.org/y", has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n < "https://example.com/item/010";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:0 | attr:name:"https://a-long-host.org/x"    |
      | key:ref:0 | attr:name:"https://e"                    |
      | key:ref:1 | attr:name:"https://example"              |
      | key:ref:2 | attr:name:"https://example."             |
      | key:ref:0 | attr:name:"https://example.com/item/001" |
      | key:ref:1 | attr:name:"https://example.com/item/002" |

    When get answers of typeql read query
      """
      match
        $n isa name;
        $n <= "https://example.com/item/010";
      """
    Then uniquely identify answer concepts
      | n                                        |
      | attr:name:"https://a-long-host.org/x"    |
      | attr:name:"https://e"                    |
      | attr:name:"https://example"              |
      | attr:name:"https://example."             |
      | attr:name:"https://example.com/item/001" |
      | attr:name:"https://example.com/item/002" |
      | attr:name:"https://example.com/item/010" |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n > "https://example.com/item/002";
      """
    Then uniquely identify answer concepts
      | x         | n                                            |
      | key:ref:2 | attr:name:"https://example.com/item/010"     |
      | key:ref:0 | attr:name:"https://example.com/item/extra/1" |
      | key:ref:0 | attr:name:"https://example.com/item/extra/2" |
      | key:ref:2 | attr:name:"https://m"                        |
      | key:ref:3 | attr:name:"https://zzz-long-host.org/y"      |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n > "https://example.com/item/001";
        $n < "https://example.com/item/extra/1";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:1 | attr:name:"https://example.com/item/002" |
      | key:ref:2 | attr:name:"https://example.com/item/010" |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 0;
        $x has name $n;
        $n >= "https://example.com/item/extra/1";
      """
    Then uniquely identify answer concepts
      | x         | n                                            |
      | key:ref:0 | attr:name:"https://example.com/item/extra/1" |
      | key:ref:0 | attr:name:"https://example.com/item/extra/2" |

    When get answers of typeql read query
      """
      match
        $n isa name;
        $n < "https://example.";
      """
    Then uniquely identify answer concepts
      | n                                     |
      | attr:name:"https://a-long-host.org/x" |
      | attr:name:"https://e"                 |
      | attr:name:"https://example"           |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n <= "https://example";
      """
    Then uniquely identify answer concepts
      | x         | n                                     |
      | key:ref:0 | attr:name:"https://a-long-host.org/x" |
      | key:ref:0 | attr:name:"https://e"                 |
      | key:ref:1 | attr:name:"https://example"           |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n > "https://example.";
      """
    Then uniquely identify answer concepts
      | x         | n                                            |
      | key:ref:0 | attr:name:"https://example.com/item/001"     |
      | key:ref:1 | attr:name:"https://example.com/item/002"     |
      | key:ref:2 | attr:name:"https://example.com/item/010"     |
      | key:ref:0 | attr:name:"https://example.com/item/extra/1" |
      | key:ref:0 | attr:name:"https://example.com/item/extra/2" |
      | key:ref:2 | attr:name:"https://m"                        |
      | key:ref:3 | attr:name:"https://zzz-long-host.org/y"      |

    When get answers of typeql read query
      """
      match
        $n isa name;
        $n >= "https://m";
      """
    Then uniquely identify answer concepts
      | n                                       |
      | attr:name:"https://m"                   |
      | attr:name:"https://zzz-long-host.org/y" |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n > "https://e";
        $n < "https://example.com/item/002";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:1 | attr:name:"https://example"              |
      | key:ref:2 | attr:name:"https://example."             |
      | key:ref:0 | attr:name:"https://example.com/item/001" |

    When get answers of typeql read query
      """
      match
        $n isa name;
        $n >= "https://example.com/item/extra/2";
        $n <= "https://m";
      """
    Then uniquely identify answer concepts
      | n                                            |
      | attr:name:"https://example.com/item/extra/2" |
      | attr:name:"https://m"                        |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 2;
        $x has name $n;
        $n > "https://example";
      """
    Then uniquely identify answer concepts
      | x         | n                                        |
      | key:ref:2 | attr:name:"https://example."             |
      | key:ref:2 | attr:name:"https://example.com/item/010" |
      | key:ref:2 | attr:name:"https://m"                    |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 2;
        $x has name $n;
        $n < "https://example.com/item/010";
      """
    Then uniquely identify answer concepts
      | x         | n                            |
      | key:ref:2 | attr:name:"https://example." |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 0;
        $x has name $n;
        $n <= "https://e";
      """
    Then uniquely identify answer concepts
      | x         | n                                     |
      | key:ref:0 | attr:name:"https://a-long-host.org/x" |
      | key:ref:0 | attr:name:"https://e"                 |

    When get answers of typeql read query
      """
      match
        $x isa person, has name $n;
        $n > "https://example.com/item/010";
        $n < "https://example.com/item/extra/1";
      """
    Then answer size is: 0


  Scenario: value comparisons can be performed between a 'double' and a 'integer'
    Given typeql schema query
      """
      define
      attribute house-number @independent, value integer;
      attribute length @independent, value double;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa house-number 1;
      $y isa length 2.0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa house-number;
        $x == 1.0;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $x isa length;
        $x == 2;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $x isa house-number;
        $x == 1.0;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $x isa length;
        $x == 2;
      """
    Then answer size is: 1
    When get answers of typeql read query
      """
      match
        $x isa $a;
        $x >= 1;
      """
    Then answer size is: 2
    When get answers of typeql read query
      """
      match
        $x isa $a;
        $x < 2.0;
      """
    Then answer size is: 1

    When get answers of typeql read query
      """
      match
        $x isa house-number;
        $y isa length;
        $x < $y;
      """
    Then answer size is: 1


  Scenario: when a thing owns multiple attributes of the same type, a value comparison matches if any value matches
    Given typeql schema query
      """
      define
      attribute lucky-number value integer;
      person owns lucky-number @card(0..);
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has lucky-number 10, has lucky-number 20, has lucky-number 30, has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match $x has lucky-number > 25;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |


  Scenario: an attribute variable used in both '=' and '>=' predicates is correctly resolved
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Susie", has age 16, has ref 0;
      $y isa person, has name "Donald", has age 25, has ref 1;
      $z isa person, has name "Ralph", has age 18, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x has age == $z;
        $z >= 17;
        $z isa age;
      """
    Then uniquely identify answer concepts
      | x         | z           |
      | key:ref:1 | attr:age:25 |
      | key:ref:2 | attr:age:18 |


  Scenario: multiple value comparisons on an attribute variable are all applied
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $w isa person, has age 5, has ref 0;
      $x isa person, has age 10, has ref 1;
      $y isa person, has age 15, has ref 2;
      $z isa person, has age 20, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa age;
        $a > 5;
        $a < 20;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:10 |
      | attr:age:15 |

    When get answers of typeql read query
      """
      match
        $x isa person, has age $a;
        $a > 5;
        $a <= 15;
        $a >= 10;
      """
    Then uniquely identify answer concepts
      | x         | a           |
      | key:ref:1 | attr:age:10 |
      | key:ref:2 | attr:age:15 |

    When get answers of typeql read query
      """
      match
        $x isa person, has age $a;
        $a >= 10;
        $a <= 10;
      """
    Then uniquely identify answer concepts
      | x         | a           |
      | key:ref:1 | attr:age:10 |

    When get answers of typeql read query
      """
      match
        $a isa age;
        $a == 10;
        $a > 5;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:10 |

    When get answers of typeql read query
      """
      match
        $a isa age;
        $a == 10;
        $a == 10;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:10 |

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 2;
        $x has age $a;
        $a > 5;
        $a < 20;
      """
    Then uniquely identify answer concepts
      | x         | a           |
      | key:ref:2 | attr:age:15 |


  Scenario: contradictory value comparisons on an attribute variable return no answers
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has age 5, has ref 0;
      $y isa person, has age 10, has ref 1;
      $z isa person, has age 15, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa age;
        $a > 10;
        $a < 5;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa person, has age $a;
        $a > 10;
        $a <= 10;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa person, has age $a;
        $a > 10;
        $a < 15;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $a isa age;
        $a == 5;
        $a == 10;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa person, has ref 1;
        $x has age $a;
        $a == 10;
        $a > 10;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $a isa age;
        $a == 10;
        $a != 10;
      """
    Then answer size is: 0


  Scenario: a value comparison with the attribute variable on the right-hand side is applied in reverse
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has age 5, has ref 0;
      $y isa person, has age 10, has ref 1;
      $z isa person, has age 20, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa age;
        10 < $a;
      """
    Then uniquely identify answer concepts
      | a           |
      | attr:age:20 |

    When get answers of typeql read query
      """
      match
        $x isa person, has age $a;
        10 >= $a;
      """
    Then uniquely identify answer concepts
      | x         | a           |
      | key:ref:0 | attr:age:5  |
      | key:ref:1 | attr:age:10 |

    When get answers of typeql read query
      """
      match
        let $min = 5;
        $x isa person, has age $a;
        $min < $a;
        $a < 20;
      """
    Then uniquely identify answer concepts
      | x         | a           |
      | key:ref:1 | attr:age:10 |


  Scenario: when the answers of a value comparison include both a 'double' and a 'integer', both answers are returned
    Given typeql schema query
      """
      define
      attribute length @independent, value double;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa age 24;
      $b isa age 19;
      $c isa length 20.9;
      $d isa length 19.9;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa $_;
        $x > 20;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:age:24      |
      | attr:length:20.9 |


  Scenario: value comparisons can be performed between 'integer', 'double' and 'decimal' attributes
    Given typeql schema query
      """
      define
      attribute quantity @independent, value integer;
      attribute mass @independent, value double;
      attribute cost @independent, value decimal;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa quantity 10;
      $b isa quantity 11;
      $c isa mass 10.0;
      $d isa mass 10.5;
      $e isa cost 10.0dec;
      $f isa cost 10.5dec;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x == 10.5;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x > 10.5;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:quantity:11 |

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x >= 10.5;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:quantity:11 |

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x < 10.5;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:quantity:10 |

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x > 10.0;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:quantity:11 |

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x == 10;
        $x == 10.0;
      """
    Then uniquely identify answer concepts
      | x                |
      | attr:quantity:10 |

    When get answers of typeql read query
      """
      match
        $x isa quantity;
        $x == 10;
        $x == 10.5;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $x isa mass;
        $x > 10;
      """
    Then uniquely identify answer concepts
      | x              |
      | attr:mass:10.5 |

    When get answers of typeql read query
      """
      match
        $x isa cost;
        $x == 10;
      """
    Then uniquely identify answer concepts
      | x                 |
      | attr:cost:10.0dec |

    When get answers of typeql read query
      """
      match
        $x isa cost;
        $x > 10;
      """
    Then uniquely identify answer concepts
      | x                 |
      | attr:cost:10.5dec |

    When get answers of typeql read query
      """
      match
        $x isa cost;
        $x == 10.5;
      """
    Then uniquely identify answer concepts
      | x                 |
      | attr:cost:10.5dec |

    When get answers of typeql read query
      """
      match
        $x isa $_;
        $x == 10;
      """
    Then uniquely identify answer concepts
      | x                 |
      | attr:quantity:10  |
      | attr:mass:10.0    |
      | attr:cost:10.0dec |


  Scenario: an owned attribute variable with several possible value types is compared by value
    Given typeql schema query
      """
      define
      attribute quantity value integer;
      attribute mass value double;
      attribute cost value decimal;
      attribute tag value string;
      entity item, owns quantity, owns mass, owns cost, owns tag, owns ref @key;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa item, has quantity 10, has mass 10.0, has cost 10.0dec, has tag "10", has ref 0;
      $y isa item, has quantity 11, has mass 10.5, has cost 10.5dec, has tag "ten", has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $i isa item;
        $i has $x;
        $x == 10;
      """
    Then uniquely identify answer concepts
      | i         | x                 |
      | key:ref:0 | attr:quantity:10  |
      | key:ref:0 | attr:mass:10.0    |
      | key:ref:0 | attr:cost:10.0dec |

    When get answers of typeql read query
      """
      match
        $i isa item, has ref 1;
        $i has $x;
        $x > 10;
      """
    Then uniquely identify answer concepts
      | i         | x                 |
      | key:ref:1 | attr:quantity:11  |
      | key:ref:1 | attr:mass:10.5    |
      | key:ref:1 | attr:cost:10.5dec |

    When get answers of typeql read query
      """
      match
        $i isa item;
        $i has $x;
        $x == 10.5;
      """
    Then uniquely identify answer concepts
      | i         | x                 |
      | key:ref:1 | attr:mass:10.5    |
      | key:ref:1 | attr:cost:10.5dec |

    When get answers of typeql read query
      """
      match
        $i isa item;
        $i has $x;
        $x == "10";
      """
    Then uniquely identify answer concepts
      | i         | x             |
      | key:ref:0 | attr:tag:"10" |

    When get answers of typeql read query
      """
      match
        $i isa item;
        $i has $x;
        $x > 10;
        $x < 10;
      """
    Then answer size is: 0


  Scenario: duration attributes can be compared by equality
    Given typeql schema query
      """
      define
      attribute expiration @independent, value duration;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa expiration P1D;
      $b isa expiration PT24H;
      $c isa expiration P2D;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $d isa expiration;
        $d == P1D;
      """
    Then uniquely identify answer concepts
      | d                   |
      | attr:expiration:P1D |

    When get answers of typeql read query
      """
      match
        $d isa expiration;
        $d == P1D;
        $d == P1D;
      """
    Then uniquely identify answer concepts
      | d                   |
      | attr:expiration:P1D |

    When get answers of typeql read query
      """
      match
        $d isa expiration;
        $d == P1D;
        $d == P2D;
      """
    Then answer size is: 0

    When get answers of typeql read query
      """
      match
        $d isa expiration;
        $d != P1D;
      """
    Then uniquely identify answer concepts
      | d                     |
      | attr:expiration:PT24H |
      | attr:expiration:P2D   |

    When get answers of typeql read query
      """
      match
        $a isa expiration;
        $b isa expiration;
        $a == $b;
      """
    Then uniquely identify answer concepts
      | a                     | b                     |
      | attr:expiration:P1D   | attr:expiration:P1D   |
      | attr:expiration:PT24H | attr:expiration:PT24H |
      | attr:expiration:P2D   | attr:expiration:P2D   |


  Scenario Outline: order comparisons between two '<type>' attribute variables are only allowed for value types that have an ordering
    Given typeql schema query
      """
      define
      struct location:
        latitude value double,
        longitude value double;
      attribute <attr> @independent, value <value-type>;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert <insert>
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query<order-result>
      """
      match
        $a isa <attr>;
        $b isa <attr>;
        $a < $b;
      """

    # struct values cannot yet be written in TypeQL, so no struct instances are inserted
    Examples:
      | attr              | type        | value-type  | insert                                                                                                        | order-result                                                                               |
      | nickname          | string      | string      | $l isa nickname "alice"; $h isa nickname "bob";                                                               |                                                                                            |
      | is-alive          | boolean     | boolean     | $l isa is-alive false; $h isa is-alive true;                                                                  |                                                                                            |
      | shoe-size         | integer     | integer     | $l isa shoe-size 21; $h isa shoe-size 42;                                                                     |                                                                                            |
      | score             | double      | double      | $l isa score 1.5; $h isa score 123.456;                                                                       |                                                                                            |
      | balance           | decimal     | decimal     | $l isa balance 1.5dec; $h isa balance 123.456dec;                                                             |                                                                                            |
      | birth-date        | date        | date        | $l isa birth-date 1990-01-01; $h isa birth-date 2000-01-01;                                                   |                                                                                            |
      | event-datetime    | datetime    | datetime    | $l isa event-datetime 1990-01-01T11:22:33.123456789; $h isa event-datetime 2000-01-01T00:00:00;               |                                                                                            |
      | global-date       | datetime-tz | datetime-tz | $l isa global-date 1990-01-01T11:22:33 Asia/Kathmandu; $h isa global-date 2000-01-01T11:22:33 Asia/Kathmandu; |                                                                                            |
      | schedule-interval | duration    | duration    | $l isa schedule-interval P1D; $h isa schedule-interval P1Y2M3DT4H5M6.789S;                                    | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |
      | address           | struct      | location    | $x isa age 1;                                                                                                 | ; fails with a message containing: "Type-inference derived an empty-set for some variable" |


  Scenario Outline: order comparisons between two '<type>' attribute variables return the ordered pairs
    Given typeql schema query
      """
      define attribute <attr> @independent, value <type>;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $l isa <attr> <low>;
      $h isa <attr> <high>;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa <attr>;
        $b isa <attr>;
        $a < $b;
      """
    Then uniquely identify answer concepts
      | a                 | b                  |
      | attr:<attr>:<low> | attr:<attr>:<high> |

    Examples:
      | attr           | type        | low                                | high                               |
      | nickname       | string      | "alice"                            | "bob"                              |
      | is-alive       | boolean     | false                              | true                               |
      | shoe-size      | integer     | 21                                 | 42                                 |
      | score          | double      | 1.5                                | 123.456                            |
      | balance        | decimal     | 1.5dec                             | 123.456dec                         |
      | birth-date     | date        | 1990-01-01                         | 2000-01-01                         |
      | event-datetime | datetime    | 1990-01-01T11:22:33.123456789      | 2000-01-01T00:00:00                |
      | global-date    | datetime-tz | 1990-01-01T11:22:33 Asia/Kathmandu | 2000-01-01T11:22:33 Asia/Kathmandu |


  Scenario: order comparisons between integer and double attribute variables return the ordered pairs
    Given typeql schema query
      """
      define
      attribute shoe-size @independent, value integer;
      attribute score @independent, value double;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa shoe-size 21;
      $b isa score 20.5;
      $c isa score 21.5;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa shoe-size;
        $b isa score;
        $a < $b;
      """
    Then uniquely identify answer concepts
      | a                 | b               |
      | attr:shoe-size:21 | attr:score:21.5 |


  Scenario: order comparisons between attribute variables prune subtypes whose value type has no ordering
    Given typeql schema query
      """
      define
      attribute measure @abstract;
      attribute size @independent, sub measure, value integer;
      attribute span @independent, sub measure, value duration;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $a isa size 3;
      $b isa size 5;
      $c isa span P1D;
      $d isa span P2D;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $a isa measure;
        $b isa measure;
        $a <= $b;
      """
    Then uniquely identify answer concepts
      | a           | b           |
      | attr:size:3 | attr:size:3 |
      | attr:size:3 | attr:size:5 |
      | attr:size:5 | attr:size:5 |


  Scenario: comparisons between attribute variables of incompatible value types only match same-typed pairs
    Given typeql schema query
      """
      define
      entity pet, owns nickname, owns lives;
      attribute nickname value string;
      attribute lives value integer;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa pet, has nickname "1", has lives 1;
      $y isa pet, has nickname "b", has lives 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $p isa pet, has $a;
        $q isa pet, has $b;
        $a < $b;
      select $a, $b;
      """
    Then uniquely identify answer concepts
      | a                 | b                 |
      | attr:nickname:"1" | attr:nickname:"b" |
      | attr:lives:1      | attr:lives:2      |

    When get answers of typeql read query
      """
      match
        $p isa pet, has $a;
        $q isa pet, has $b;
        $a == $b;
      select $a, $b;
      """
    Then uniquely identify answer concepts
      | a                 | b                 |
      | attr:nickname:"1" | attr:nickname:"1" |
      | attr:nickname:"b" | attr:nickname:"b" |
      | attr:lives:1      | attr:lives:1      |
      | attr:lives:2      | attr:lives:2      |

    Then typeql read query; fails with a message containing: "Type-inference derived an empty-set for some variable"
      """
      match
        $a isa nickname;
        $b isa lives;
        $a == $b;
      """


  Scenario: 'is' can be used to check concept equality
    Given transaction closes

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
        $x isa person, has name "https://example.com/item/001", has ref 0;
        $y isa person, has name "https://example.com/item/002", has ref 1;
        $f links (friend: $x, friend: $y), isa friendship, has ref 2;
        $g links (friend: $y), isa friendship, has ref 3;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    # entities
    When get answers of typeql read query
      """
      match
        $x isa person;
        $y isa person;
        $x is $y;
      """
    Then uniquely identify answer concepts
      | x         | y         |
      | key:ref:0 | key:ref:0 |
      | key:ref:1 | key:ref:1 |

    When get answers of typeql read query
      """
      match
        $x isa person;
        $y isa person;
        not { $x is $y; };
      """
    Then uniquely identify answer concepts
      | x         | y         |
      | key:ref:0 | key:ref:1 |
      | key:ref:1 | key:ref:0 |

    # relations
    When get answers of typeql read query
      """
      match
        $r isa friendship;
        $s isa friendship;
        $r is $s;
      """
    Then uniquely identify answer concepts
      | r         | s         |
      | key:ref:2 | key:ref:2 |
      | key:ref:3 | key:ref:3 |

    When get answers of typeql read query
      """
      match
        $r isa friendship;
        $s isa friendship;
        not { $r is $s; };
      """
    Then uniquely identify answer concepts
      | r         | s         |
      | key:ref:2 | key:ref:3 |
      | key:ref:3 | key:ref:2 |

    # attributes
    When get answers of typeql read query
      """
      match
        $a isa name "https://example.com/item/002";
        $x isa person, has name $b;
        $b is $a;
      """
    Then uniquely identify answer concepts
      | x         | b                                        |
      | key:ref:1 | attr:name:"https://example.com/item/002" |

    When get answers of typeql read query
      """
      match
        $a isa name "https://example.com/item/002";
        $x isa person, has name $b;
        not { $b is $a; };
      """
    Then uniquely identify answer concepts
      | x         | b                                        |
      | key:ref:0 | attr:name:"https://example.com/item/001" |

    # types
    When get answers of typeql read query
      """
      match
        $t label person;
        $u owns ref;
        $t is $u;
      """
    Then uniquely identify answer concepts
      | t            | u            |
      | label:person | label:person |

    When get answers of typeql read query
      """
      match
        $t label person;
        $u owns ref;
        not { $t is $u; };
      """
    Then uniquely identify answer concepts
      | t            | u                |
      | label:person | label:company    |
      | label:person | label:friendship |
      | label:person | label:employment |


  Scenario: when one entity exists, and we match two variables with concept inequality, an empty answer is returned
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert $x isa person, has ref 0;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        $x isa person;
        $y isa person;
        not { $x is $y; };
      """
    Then answer size is: 0


  Scenario: concept comparison of unbound variables throws an error
    Then typeql read query; fails
      """
      match $x is $y;
      """
    Then transaction is open: true

  ############
  # PATTERNS #
  ############

  Scenario: pattern variable without named variable is invalid
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query; parsing fails
      """
      match $x isa person, has name $a; "bob" isa name;
      """


  Scenario: variable reuse across branches is not permitted without a common binding
    Given transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query
      """
      match $x has $a; { $x isa person; } or { $x isa company; } or { $a isa name; };
      """
    Then typeql read query; fails
      """
      match { $x isa person; } or { $x isa company; } or { $a isa name; };
      """
    Then typeql read query; fails
      """
      match
        { $x isa person; } or { $a isa age; };
        { $x isa company; } or { $n isa name; };
      """


    # This is more of an implementation choice than a semantic requirement because we could have had optional outputs of disjunctions
    Scenario: Variables occurring in only one branch of a disjunction are considered input
      Given transaction commits

      Given connection open read transaction for database: typedb
      Then typeql read query; fails with a message containing: "must be bound to a value before it's used."
      """
      match
        $x isa person;
        { $b isa age; } or { $a isa name; };
        { $x has $a; } or { $x has $b; };
      """
      Given transaction closes


  ##################
  # VARIABLE TYPES #
  ##################

  Scenario: all instances and their types can be retrieved
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has name "Bertie", has ref 0;
      $y isa person, has name "Angelina", has ref 1;
      $r links (friend: $x, friend: $y), isa friendship, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match entity $t; $x isa $t;
      """
    Given answer size is: 2
    Given get answers of typeql read query
      """
      match relation $t; $x isa $t;
      """
    Given answer size is: 1
    Given get answers of typeql read query
      """
      match attribute $t; $x isa $t;
      """
    Given answer size is: 5
    When get answers of typeql read query
      """
      match $x isa $type;
      """
    # 2 entities x 1 type {person}
    # 1 relation x 1 type {friendship}
    # 5 attributes x 1 type {ref/name}
    Then answer size is: 8


  Scenario: all relations and their types can be retrieved
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
       $x isa person, has name "Bertie", has ref 0;
       $y isa person, has name "Angelina", has ref 1;
       $r links (friend: $x, friend: $y), isa friendship, has ref 2;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
       """
       match relation $t; $r isa $t;
       """
    Given answer size is: 1
    Given get answers of typeql read query
       """
       match ($x, $y);
       """
     # 2 permutations of the roleplayers
    Given answer size is: 2
    When get answers of typeql read query
       """
       match ($x, $y) isa $type;
       """
     # 2 permutations of the roleplayers
    Then answer size is: 2


  Scenario: variable role types with relations playing roles
    Given typeql schema query
       """
       define
         relation parent relates nested, owns id;
         relation nested relates player, plays parent:nested;
         entity player owns id, plays nested:player;
         attribute id value string;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
         $i1 isa id "i1";
         $i2 isa id "i2";
         $pl1 isa player, has id $i1;
         $pl2 isa player, has id $i2;
         $n1 isa nested, links (player: $pl1);
         $n2 isa nested, links (player: $pl2);
         $par1 isa parent, links (nested: $n1), has id $i1;
         $par2 isa parent, links (nested: $n2), has id $i2;
       """
    Given transaction commits
    Given connection open read transaction for database: typedb

     # Force traversal of role edges in each direction: See typedb/typedb#6925
    When get answers of typeql read query
       """
       match
         let $boundId1 = "i1";

         $p links ($role-nested: $n), isa parent, has id == $boundId1;
         $n links ($role-player: $i), isa nested;

         not { $role-nested sub! $r1; };
         not { $role-player sub! $r2; };
       """
    Then answer size is: 1

    When get answers of typeql read query
       """
       match
         let $boundId1 = "i1";

         $r links ($role-nested: $n), isa parent, has id $i;
         $n links ($role-player: $p), isa nested;
         $p has $pid;
         $pid == $boundId1;

         not { $role-nested sub! $r1; };
         not { $role-player sub! $r2; };
       """
    Then answer size is: 1


  ####################
  # REUSED VARIABLES #
  ####################

  Scenario: A 'sub' query where the subtype and supertype are the same returns individual types.
    Given typeql schema query
       """
       define
          entity e0;
          entity e1, sub e0;
          entity e2, sub e1;
          entity e3, sub e0;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $s sub $t; $t sub e0;
      """
    Then uniquely identify answer concepts
      | s        | t        |
      | label:e0 | label:e0 |
      | label:e1 | label:e1 |
      | label:e2 | label:e2 |
      | label:e3 | label:e3 |
      | label:e1 | label:e0 |
      | label:e2 | label:e0 |
      | label:e2 | label:e1 |
      | label:e3 | label:e0 |

    Given get answers of typeql read query
      """
      match $s sub $s; $s sub e0;
      """
    Then uniquely identify answer concepts
      | s        |
      | label:e0 |
      | label:e1 |
      | label:e2 |
      | label:e3 |


  Scenario: A relation query where the same variable plays both roles only matches relations where the players are the same
    Given typeql schema query
       """
       define
         person plays employment:employer;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
         $p1 isa person, has ref 1;
         $p2 isa person, has ref 2;
         $p3 isa person, has ref 3;
         $_ isa employment, links (employer: $p1, employee: $p2), has ref 4;
         $_ isa employment, links (employer: $p3, employee: $p3), has ref 5;
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $_ isa employment, links (employer: $p, employee: $p);
      """
    Then uniquely identify answer concepts
      | p         |
      | key:ref:3 |


  Scenario: A relation query where the same variable plays relation and player only matches relations where the relation plays the role in itself.
    Given typeql schema query
       """
       define
         relation loop, owns ref @key, relates member, plays loop:member;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
         $l1 isa loop, has ref 1;
         $l2 isa loop, has ref 2;
         $l1 links (member: $l2);
         $l2 links (member: $l2);
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $l isa loop, links (member: $l);
      """
    Then uniquely identify answer concepts
      | l         |
      | key:ref:2 |


  Scenario: Miscellaneous cases where producible variables are repeated
    Given typeql schema query
       """
       define
         relation loop,
            relates member,
            relates member2 @card(0..),
            owns ref @key,
            plays loop:member,
            plays loop:member2;
       """
    Given transaction commits
    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert
         $l1 isa loop, has ref 1, links (member: $l2, member2: $l3);  # All different
         $l2 isa loop, has ref 2, links (member: $l1, member2: $l1);  # Same players, different relation
         $l3 isa loop, has ref 3, links (member: $l3, member2: $l3);  # All 3 same
         $l4 isa loop, has ref 4, links (member: $l4, member2: $l3);  # One player same as relation, one different
         $l5 isa loop, has ref 5, links (member2: $l1, member2: $l2); # Same role; Relations, players different
       """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $l isa loop, links (member: $x, member2: $x);
      """
    Then uniquely identify answer concepts
      | l         | x         |
      | key:ref:2 | key:ref:1 |
      | key:ref:3 | key:ref:3 |

    Given get answers of typeql read query
      """
      match $l isa loop, links (member: $l, member2: $x);
      """
    Then uniquely identify answer concepts
      | l         | x         |
      | key:ref:3 | key:ref:3 |
      | key:ref:4 | key:ref:3 |

    Given get answers of typeql read query
      """
      match $l isa loop, links (member: $l, member2: $l);
      """
    Then uniquely identify answer concepts
      | l         |
      | key:ref:3 |

    Given get answers of typeql read query
      """
      match $l isa loop, links ($role: $x, $role: $y);
      """
    Then uniquely identify answer concepts
      | l         | role                | x         | y         |
      | key:ref:5 | label:loop:member2  | key:ref:1 | key:ref:2 |
      | key:ref:5 | label:loop:member2  | key:ref:2 | key:ref:1 |


  #######################
  # NEGATION VALIDATION #
  #######################

  # TODO: Do we want to allow this? Or WARN?
  Scenario: the entire match clause may be a negation
  At least one negated pattern variable must be bound outside the negation block, so this query is invalid.
    Then typeql read query
       """
       match not { $x has $a "value"; };
       """


   # TODO: 3.x: Do we want to disable this? Or WARN?
  Scenario: matching a negation whose pattern variables are all unbound outside it is allowed
    Then typeql read query
       """
       match
         entity $t;
         $r isa $t;
         not {
           $r0 links ($r2, $i);
         };
       """


  Scenario: the first variable in a negation can be unbound, as integer as it is connected to a bound variable
    When get answers of typeql read query
      """
      match
        attribute $a;
        $r isa $a;
        not {
          $x has $r;
        };
      """


   # TODO: 3.x: The original test was to check this was disallowed. Do we want to disallow it? Or WARN?
  Scenario: negating a negation redundantly is allowed
    Given transaction closes

    Given connection open write transaction for database: typedb
    Given typeql write query
       """
       insert $x isa person, has name "Tim", has age 55, has ref 0;
       """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When get answers of typeql read query
       """
       match
         $x isa person, has name "Tim";
         not {
           not {
             $x has age 55;
           };
         };
       """
    Then answer size is: 1

    When get answers of typeql read query
       """
       match
         $x isa person, has name "Tim";
         not {
           not {
             $x has age 50;
           };
         };
       """
    Then answer size is: 0

  ###################
  # UNICODE SUPPORT #
  ###################

  Scenario: string attribute values can be non-ascii
    Given typeql schema query
      """
      define
      person owns favorite-phrase;
      attribute favorite-phrase value string;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa person, has favorite-phrase "你明白了吗", has ref 0;
      $y isa person, has favorite-phrase "בוקר טוב", has ref 1;
      $r links (friend: $x, friend: $y), isa friendship, has ref 2;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $phrase isa favorite-phrase;
      """
    Then uniquely identify answer concepts
      | phrase                        |
      | attr:favorite-phrase:你明白了吗    |
      | attr:favorite-phrase:בוקר טוב |

    Given get answers of typeql read query
      """
      match $x isa person, has favorite-phrase "你明白了吗";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |

    Given get answers of typeql read query
      """
      match $x isa person, has favorite-phrase "בוקר טוב";
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:1 |

    Given get answers of typeql read query
      """
      match $x isa person, has favorite-phrase "请给我一";
      """
    Then answer size is: 0


  Scenario: type labels can be non-ascii
    Given typeql schema query
      """
      define
      entity 人 owns name, owns ref @key; entity אדם owns name, owns ref @key;
      """
    Given transaction commits
    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $x isa 人, has name "Liu", has ref 0;
      $y isa אדם, has name "Solomon", has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $x isa! $t; $x has name $_;
      """
    Then uniquely identify answer concepts
      | x         | t         |
      | key:ref:0 | label:人   |
      | key:ref:1 | label:אדם |

    Given get answers of typeql read query
      """
      match $x isa 人;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:0 |

    Given get answers of typeql read query
      """
      match $x isa אדם;
      """
    Then uniquely identify answer concepts
      | x         |
      | key:ref:1 |


  Scenario: variables can be non-ascii
    Given transaction commits

    Given connection open write transaction for database: typedb
    Given typeql write query
      """
      insert
      $人 isa person, has name "Liu", has ref 0;
      $אדם isa person, has name "Solomon", has ref 1;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match $人 isa person; $人 has name "Liu";
      """
    Then uniquely identify answer concepts
      | 人         |
      | key:ref:0 |

    Given get answers of typeql read query
      """
      match $אדם isa person; $אדם has name "Solomon";
      """
    Then uniquely identify answer concepts
      | אדם       |
      | key:ref:1 |


  Scenario: labels and variables have different identifier formats
    Given typeql schema query; parsing fails
      """
      define
      entity 0_leading_digit_fails;
      """
    Given get answers of typeql read query
      """
      match
      entity $0_leading_digit_allowed;
      """
    Given transaction closes

    Given connection open schema transaction for database: typedb
    Given typeql schema query
      """
      define
      entity _leading_underscore_allowed;
      """

    Given typeql read query; parsing fails
      """
      match
      entity $_leading_underscore_in_var_disallowed;
      """

    Given typeql schema query
      """
      define
      relation _underscore-relation relates _underscore-role;
      entity _leading_underscore_allowed plays _underscore-relation:_underscore-role;
      entity following_connectors-and-digits-1-2-3-allowed;
      """
    Given transaction commits

    Given connection open read transaction for database: typedb
    Given get answers of typeql read query
      """
      match
      entity $following_connectors-and-digits-1-2-3-allowed;
      """

    Given get answers of typeql read query
      """
      match
      $r isa _underscore-relation (_underscore-role: $p), links (_underscore-role: $q);
      """

    Given get answers of typeql read query
      """
      with
      fun _underscore-func($p: _leading_underscore_allowed) -> _leading_underscore_allowed:
      match $p isa _leading_underscore_allowed;
      return first $p;
      match
      $p isa _leading_underscore_allowed;
      let $q = _underscore-func($p);
      """


  Scenario: documents can be retrieved by indexed cosine similarity search on an embedding attribute
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
      """
      insert
      $near isa document, has name "near", has embedding vector([1.0, 0.0, 0.0], "float32");
      $far isa document, has name "far", has embedding vector([0.0, 1.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.8);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      limit 10;
      """
    Then answer size is: 1
    Then uniquely identify answer concepts
      | name           |
      | attr:name:near |


  Scenario: cosine similarity search answers can be ordered by an explicit sort on the similarity score
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
      """
      insert
      $exact isa document, has name "exact", has embedding vector([1.0, 0.0, 0.0], "float32");
      $close isa document, has name "close", has embedding vector([0.9, 0.1, 0.0], "float32");
      $mid isa document, has name "mid", has embedding vector([0.7, 0.3, 0.0], "float32");
      $far isa document, has name "far", has embedding vector([0.0, 1.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    # result order is unspecified without a sort; the similarity variable sorts explicitly.
    # cosine similarity vs query: exact = 1.0, close ~= 0.994, mid ~= 0.919, far = 0.0 (excluded by threshold)
    When get answers of typeql read query
      """
      match
        let $e, $sim in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.8);
        $doc isa document, has name $name, has embedding $e;
      sort
        $sim desc;
      select
        $name;
      """
    Then answer size is: 3
    Then order of answer concepts is
      | name            |
      | attr:name:exact |
      | attr:name:close |
      | attr:name:mid   |
    # limit after the sort takes a prefix of the similarity-ordered stream: top-2, not any-2
    When get answers of typeql read query
      """
      match
        let $e, $sim in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.8);
        $doc isa document, has name $name, has embedding $e;
      sort
        $sim desc;
      select
        $name;
      limit 2;
      """
    Then answer size is: 2
    Then uniquely identify answer concepts
      | name            |
      | attr:name:exact |
      | attr:name:close |


  Scenario: cosine similarity search with a query vector of mismatched dimension fails
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
      """
      insert
      $doc isa document, has name "doc", has embedding vector([1.0, 0.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    Then typeql read query; fails
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0], "float32"), 0.0);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """


  Scenario: cosine similarity search threshold is an inclusive lower bound over the full similarity range
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    # cosine similarity vs query [1,0,0]: same = 1.0, orthogonal = 0.0, opposite = -1.0
    When typeql write query
      """
      insert
      $same isa document, has name "same", has embedding vector([1.0, 0.0, 0.0], "float32");
      $orthogonal isa document, has name "orthogonal", has embedding vector([0.0, 1.0, 0.0], "float32");
      $opposite isa document, has name "opposite", has embedding vector([-1.0, 0.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    # threshold 0.0 keeps the exact boundary value (orthogonal) and drops negative similarity
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.0);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 2
    Then uniquely identify answer concepts
      | name                 |
      | attr:name:same       |
      | attr:name:orthogonal |
    # threshold -1.0 admits everything, including the exactly-opposite vector
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), -1.0);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 3
    Then uniquely identify answer concepts
      | name                 |
      | attr:name:same       |
      | attr:name:orthogonal |
      | attr:name:opposite   |
    # a high threshold keeps only an exact-direction match. Note: exactly 1.0 is NOT a reliable
    # threshold — floating-point similarity of identical vectors may fall marginally below 1.0
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.999);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 1
    Then uniquely identify answer concepts
      | name           |
      | attr:name:same |


  Scenario: cosine similarity search returns the similarity score alongside the matched element
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    # cosine similarity vs query [1,0,0]: same = 1.0, orthogonal = 0.0, opposite = -1.0, all exactly representable
    When typeql write query
      """
      insert
      $same isa document, has name "same", has embedding vector([1.0, 0.0, 0.0], "float32");
      $orthogonal isa document, has name "orthogonal", has embedding vector([0.0, 1.0, 0.0], "float32");
      $opposite isa document, has name "opposite", has embedding vector([-1.0, 0.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    # the second assigned variable binds the similarity score and can be sorted on explicitly
    When get answers of typeql read query
      """
      match
        let $e, $sim in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), -1.0);
        $doc isa document, has name $name, has embedding $e;
      sort
        $sim desc;
      select
        $name, $sim;
      """
    Then answer size is: 3
    Then order of answer concepts is
      | name                 | sim                |
      | attr:name:same       | value:double:1.0   |
      | attr:name:orthogonal | value:double:0.0   |
      | attr:name:opposite   | value:double:-1.0  |


  Scenario: cosine similarity search scores stored zero vectors as similarity 0 and rejects a zero query vector
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
      """
      insert
      $zero isa document, has name "zero", has embedding vector([0.0, 0.0, 0.0], "float32");
      $unit isa document, has name "unit", has embedding vector([1.0, 0.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    # vs a non-zero query the zero vector scores similarity 0: admitted at threshold 0
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.0);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 2
    Then uniquely identify answer concepts
      | name           |
      | attr:name:unit |
      | attr:name:zero |
    # ...and excluded by any positive threshold
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.5);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 1
    Then uniquely identify answer concepts
      | name           |
      | attr:name:unit |
    # a zero query vector has no direction, so the search rejects it
    Then typeql read query; fails with a message containing: "zero norm"
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([0.0, 0.0, 0.0], "float32"), 0.5);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """


  Scenario: cosine similarity search returns every owner of a shared matching embedding
    Given typeql schema query
      """
      define
      attribute embedding value vector(3, "float32") @index(hnsw:cosine);
      entity document owns name @key, owns embedding;
      """
    Given transaction commits

    Given connection open write transaction for database: typedb
    When typeql write query
      """
      insert
      $a isa document, has name "a", has embedding vector([1.0, 0.0, 0.0], "float32");
      $b isa document, has name "b", has embedding vector([1.0, 0.0, 0.0], "float32");
      """
    Then transaction commits

    Given connection open read transaction for database: typedb
    When get answers of typeql read query
      """
      match
        let $e, $_ in cosine_similarity_search(embedding, vector([1.0, 0.0, 0.0], "float32"), 0.8);
        $doc isa document, has name $name, has embedding $e;
      select
        $name;
      """
    Then answer size is: 2
    Then uniquely identify answer concepts
      | name        |
      | attr:name:a |
      | attr:name:b |
