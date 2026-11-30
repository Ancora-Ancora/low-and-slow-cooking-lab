## MODIFIED Requirements

### Requirement: Language selector switches the interface
The frontend SHALL offer a language selector on the welcome page and in the main menu, and choosing a language SHALL switch the whole interface to it at once, without reloading the page.

#### Scenario: Switch language
- **WHEN** a person showing the interface in Italian chooses English in the selector
- **THEN** the interface is in English without a page reload

### Requirement: A signed-in user's language follows them
For a signed-in user, the frontend SHALL show the language saved on the user, and choosing a language with the selector SHALL save it on the user, so the same language shows on every device they sign in from.

#### Scenario: Saved language on a new device
- **WHEN** a user whose saved language is English signs in from a browser whose preferred language is Italian
- **THEN** the interface is in English

#### Scenario: Choice saved
- **WHEN** a signed-in user chooses Italian in the main menu
- **THEN** Italian is saved on the user

