Feature: Style

  For a developer who puts the editor in an app and wants a drag, a menu
  and a pane to show with no style of their own.

  The package ships `editor.css`. It draws the parts the editor adds
  around the text: the grips, the edit button, the line and the ghost of a
  drag, the menus, the box, the pane, the card of a link, what is selected,
  the placement of an image and the indent of a nested list. It sets no font
  of the text. The host imports it once.

  All its rules are in the layer `epure.editor`. A rule of the host that is
  in no layer wins over them, whatever its selector. Two variables give
  the colors: `--editor-accent` and `--editor-surface`.

  The steps of a nested list are the exception: their margins are
  important, since a host's margin on its lists would draw each step flat.
  The host sets the indent of a step with `--editor-step`.

  In development, an editor that finds no stylesheet says so once in the
  console. The cards of `render/Style.yaml` hold how each part looks.

  Refused: a style that the code puts in the page, since a strict content
  policy blocks it and the host does not see it. Refused: an import of the
  stylesheet in the code, which breaks Node, a server render and the tests.
  Refused: a padding on the frame that gives the grips their room, since it
  moves the text of each host. Refused: a ghost of one cut line for each
  block, which hides the rest of a paragraph.

  Scenario: An editor with no stylesheet warns the developer
    Given a page in "development"
    And the page has no editor stylesheet
    When the editor opens on "A set is open when it holds a ball around each point."
    Then the console holds 1 warning that names "@epure/editor/editor.css"

  Scenario: An editor with its stylesheet gives no warning
    Given a page in "development"
    And the page has the editor stylesheet
    When the editor opens on "A set is open when it holds a ball around each point."
    Then the console holds no warning

  Scenario: Two editors with no stylesheet warn once
    Given a page in "development"
    And the page has no editor stylesheet
    When the editor opens on "A set is open when it holds a ball around each point."
    And the editor opens on "Any union of open sets is open."
    Then the console holds 1 warning that names "@epure/editor/editor.css"

  Scenario: A page in production gives no warning
    Given a page in "production"
    And the page has no editor stylesheet
    When the editor opens on "A set is open when it holds a ball around each point."
    Then the console holds no warning

  Scenario: A page the person may only read gives no warning
    Given a page in "development"
    And the page has no editor stylesheet
    When a reader opens "A set is open when it holds a ball around each point."
    Then the console holds no warning
