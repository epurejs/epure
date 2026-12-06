Feature: Blocks in a section

  For the host that joins the blocks of several packages, such as
  minidoc's drawings and a course's own theorems.

  The host gives a list of blocks. Each blocks names `:::` blocks, callout
  kinds, notations and shortcuts, and draws atoms by format. When two
  blocks name the same thing, the later blocks win.

  Refused: two lists, blocks for the core and rules for the view. A host
  would wire the two again, and a package would export two things.
  Refused: a separate type for the merged blocks. A merge gives blocks, so
  a merged list can be merged again. Refused: the word "sets".

  A host's own block starts with three colons, and a fence is always code.
  Refused: a host's fence, such as `states` after three backticks, since a
  reader takes it for code and a person would have two ways to start a
  block. Refused: a `:::` key that the core guesses from any word that is
  not a callout, since a host could not tell a typo from its block.

  Background:
    Given a section
      | block | text                                                 |
      | a     | :: {{a1}}                                            |
      | b     | :: {{a2}}                                            |
      | c     | ::: lemma                                            |
      | d     | > Every closed subset of a compact space is compact. |
    And its atoms
      | atom | format  | value                                |
      | a1   | drawing | ::: states\nopen -> closed\n:::      |
      | a2   | schema  | ::: schema\nSection compactness\n::: |
    And blocks
      | blocks | colon          | kind             | format  | draws         |
      | 1      | states=drawing | theorem: Theorem | drawing | a states card |
      | 1      |                |                  | schema  | a plain card  |
      | 2      | schema=schema  | lemma: Lemma     | schema  | a schema card |

  Scenario: A section draws the atom of each blocks
    Then atom "a1" draws a states card

  Scenario: The later blocks win a format that both draw
    Then atom "a2" draws a schema card

  Scenario: A callout of a kind from the second blocks draws its label
    Then callout "c" draws the label "Lemma"
