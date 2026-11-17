# ui-language Specification

## Purpose
Shows the frontend in Italian or English, picks the first language from the browser, and keeps a person's choice across devices once they are signed in.

## Requirements

### Requirement: Interface is available in Italian and English
Every interface text of the frontend SHALL be available in Italian and in English, and the whole interface SHALL show the active language.

#### Scenario: Interface in English
- **WHEN** the active language is English
- **THEN** every interface text on the page is in English

#### Scenario: Interface in Italian
- **WHEN** the active language is Italian
- **THEN** every interface text on the page is in Italian

### Requirement: First language comes from the browser
When a person has no saved language, the frontend SHALL show Italian if the browser's preferred language is Italian (any regional variant), and English otherwise.

#### Scenario: Italian browser
- **WHEN** a person with no saved language opens the app in a browser whose preferred language is `it-IT`
- **THEN** the interface is in Italian

#### Scenario: Other browser language
- **WHEN** a person with no saved language opens the app in a browser whose preferred language is `de-DE`
- **THEN** the interface is in English

### Requirement: Language selector switches the interface
The frontend SHALL offer a language selector on the welcome page and in the account menu, and choosing a language SHALL switch the whole interface to it at once, without reloading the page.

#### Scenario: Switch language
- **WHEN** a person showing the interface in Italian chooses English in the selector
- **THEN** the interface is in English without a page reload

### Requirement: A signed-in user's language follows them
For a signed-in user, the frontend SHALL show the language saved on the user, and choosing a language with the selector SHALL save it on the user, so the same language shows on every device they sign in from.

#### Scenario: Saved language on a new device
- **WHEN** a user whose saved language is English signs in from a browser whose preferred language is Italian
- **THEN** the interface is in English

#### Scenario: Choice saved
- **WHEN** a signed-in user chooses Italian in the account menu
- **THEN** Italian is saved on the user

### Requirement: Welcome page choice is kept at sign-in
A language a person chooses on the welcome page SHALL become the language saved on their user when they sign in, replacing any language saved earlier. Without such a choice, a user who has no saved language SHALL get the language currently shown saved at their first sign-in.

#### Scenario: Choice before sign-in
- **WHEN** a person whose saved language is Italian chooses English on the welcome page and then signs in
- **THEN** English is saved on the user and the interface is in English

#### Scenario: No choice, no saved language
- **WHEN** a person with no saved language signs in from an Italian browser without touching the selector
- **THEN** Italian is saved on the user
