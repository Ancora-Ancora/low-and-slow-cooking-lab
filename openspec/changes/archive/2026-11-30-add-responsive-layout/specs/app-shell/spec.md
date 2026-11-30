## RENAMED Requirements

- FROM: `### Requirement: Frame has an account menu`
- TO: `### Requirement: Frame has a main menu`

- FROM: `### Requirement: Account menu closes like a menu`
- TO: `### Requirement: Main menu closes like a menu`

## MODIFIED Requirements

### Requirement: Root address shows the home to a signed-in user
The frontend SHALL show the home page at the root address `/` to a signed-in user. The home SHALL list the user's cooks (see the `cooks` capability) and offer a floating "New cook" button. The way to the animals page is the frame's navigation (see *Frame offers navigation*), not a link on the home.

#### Scenario: Signed-in user opens the root address
- **WHEN** a signed-in user opens `/`
- **THEN** the home page is shown with the user's cooks

#### Scenario: Browse cuts from the home
- **WHEN** a signed-in user on the home page wants to browse the cuts
- **THEN** the page content offers no "Browse cuts" link
- **AND** choosing "Browse cuts" in the frame's navigation shows the animals page at `/animals`

### Requirement: Frame has a main menu
For a signed-in user the frame SHALL show a main menu, opened by a control named "Menu", with an account block: the user's display name, the language selector, the units selector and "Sign out". On screens narrower than 64rem the menu SHALL also hold the navigation above the account block. Signing out SHALL end the session and leave the person on the welcome page.

#### Scenario: Sign out from the menu
- **WHEN** a signed-in user chooses "Sign out" in the main menu
- **THEN** the session is ended
- **AND** the welcome page is shown

#### Scenario: No account menu when signed out
- **WHEN** a person who is not signed in is on the welcome page
- **THEN** the frame shows no main menu

#### Scenario: Units selector in the menu
- **WHEN** a signed-in user opens the main menu
- **THEN** it shows the units selector with the user's current choice

#### Scenario: Navigation in the menu on the phone
- **WHEN** a signed-in user opens the main menu in a window 375 CSS pixels wide
- **THEN** it shows "My cooks" and "Browse cuts" above the user's display name

#### Scenario: Account block only on desktop
- **WHEN** a signed-in user opens the main menu in a window 1280 CSS pixels wide
- **THEN** it shows the account block and neither "My cooks" nor "Browse cuts"

### Requirement: Main menu closes like a menu
An open main menu SHALL close when the user presses Escape, moving the focus back to the control that opens it; when the user clicks or taps outside it; when the focus moves out of it; and when the user chooses one of its navigation links.

#### Scenario: Escape closes the menu
- **WHEN** a signed-in user opens the main menu and presses Escape
- **THEN** the menu is closed
- **AND** the focus is on the control that opens the main menu

#### Scenario: Click outside closes the menu
- **WHEN** a signed-in user opens the main menu and clicks the page outside it
- **THEN** the menu is closed

#### Scenario: Focus leaving closes the menu
- **WHEN** a signed-in user opens the main menu and moves the focus with Tab past its last control
- **THEN** the menu is closed

#### Scenario: Navigating closes the menu
- **WHEN** a signed-in user on the phone opens the main menu and chooses "Browse cuts"
- **THEN** the animals page is shown at `/animals`
- **AND** the menu is closed

### Requirement: Pages are laid out for the phone
Every page SHALL be laid out as a single column for phone screens, with touch targets at least 44 by 44 CSS pixels. On screens 64rem wide or wider the frame SHALL grow up to 75rem with the header across its width; a page laid out in two columns (see *Pages can be laid out in two columns on desktop*) SHALL use that width, and every other page SHALL keep a centred column of phone width. Every page SHALL leave space between the header and its content.

#### Scenario: Wide screen
- **WHEN** a cook's page is shown in a window 1280 CSS pixels wide
- **THEN** its content stays in a centred column no wider than a phone screen
- **AND** the header spans the frame, wider than that column

#### Scenario: Frame stops growing
- **WHEN** a page is shown in a window 1920 CSS pixels wide
- **THEN** the frame is no wider than 75rem, centred

#### Scenario: Just under the breakpoint
- **WHEN** a page is shown in a window 1000 CSS pixels wide
- **THEN** it is laid out as on the phone, in a centred phone-width column

## ADDED Requirements

### Requirement: Frame offers navigation
For a signed-in user the frame SHALL offer two navigation entries, "My cooks" opening the home at `/` and "Browse cuts" opening the animals page at `/animals`. On screens 64rem wide or wider they SHALL be links in the header, always visible, the one of the current page marked as current; on narrower screens they SHALL be in the main menu.

#### Scenario: Browse cuts from the header
- **WHEN** a signed-in user in a window 1280 CSS pixels wide chooses "Browse cuts" in the header
- **THEN** the animals page is shown at `/animals`

#### Scenario: Current page marked
- **WHEN** a signed-in user in a window 1280 CSS pixels wide is on the home
- **THEN** the header link "My cooks" is marked as the current page and "Browse cuts" is not

#### Scenario: No header links on the phone
- **WHEN** a signed-in user is on the home in a window 375 CSS pixels wide
- **THEN** the header shows no "My cooks" or "Browse cuts" link

#### Scenario: No navigation when signed out
- **WHEN** a person who is not signed in is on the welcome page in a window 1280 CSS pixels wide
- **THEN** the header shows no "My cooks" or "Browse cuts" link

### Requirement: Pages can be laid out in two columns on desktop
A page laid out in two columns SHALL show them side by side on screens 64rem wide or wider, in one of two shapes: a narrow side column beside the main content, or a wide media column beside a narrower list. The start column SHALL stay in view while the page scrolls. On narrower screens the two columns SHALL stack, the start column first.

#### Scenario: Columns stack on the phone
- **WHEN** a page laid out in two columns is shown in a window 375 CSS pixels wide
- **THEN** its start column is shown above its end column, in one column

#### Scenario: Start column stays in view
- **WHEN** a page laid out in two columns is shown in a window 1280 CSS pixels wide and the user scrolls its end column down
- **THEN** the start column stays in view
