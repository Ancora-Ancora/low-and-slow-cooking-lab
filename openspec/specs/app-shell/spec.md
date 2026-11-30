# app-shell Specification

## Purpose

Defines the frontend's client-side navigation frame: which address shows which page, and what a person sees at an unknown address or when a page fails to render.

## Requirements

### Requirement: Every page shares the app frame
Every page of the frontend SHALL render inside a shared frame that shows the heading "Low & Slow Cooking Lab".

#### Scenario: Any page
- **WHEN** a person opens any page of the frontend
- **THEN** the heading "Low & Slow Cooking Lab" is shown

### Requirement: Unknown addresses show a not-found page
The frontend SHALL show a not-found page, with a link back to `/`, at any address that matches no page.

#### Scenario: Unknown address
- **WHEN** a person opens `/no-such-page`
- **THEN** a page saying the page was not found is shown
- **AND** it has a link to `/`

### Requirement: Page failures show an error page
When a page fails while rendering, the frontend SHALL replace it with an error page inside the app frame instead of a blank screen. When the failure is an API error, the error page SHALL show its HTTP status and, if present, its title.

#### Scenario: Page throws while rendering
- **WHEN** a page throws an error while rendering
- **THEN** an error page is shown inside the app frame

#### Scenario: Page fails with an API error
- **WHEN** a page fails with an API error carrying status `404` and title `Not Found`
- **THEN** the error page shows `404` and `Not Found`

### Requirement: Root address shows the home to a signed-in user
The frontend SHALL show the home page at the root address `/` to a signed-in user. The home SHALL list the user's cooks (see the `cooks` capability) and offer a floating "New cook" button. The way to the animals page is the frame's navigation (see *Frame offers navigation*), not a link on the home.

#### Scenario: Signed-in user opens the root address
- **WHEN** a signed-in user opens `/`
- **THEN** the home page is shown with the user's cooks

#### Scenario: Browse cuts from the home
- **WHEN** a signed-in user on the home page wants to browse the cuts
- **THEN** the page content offers no "Browse cuts" link
- **AND** choosing "Browse cuts" in the frame's navigation shows the animals page at `/animals`

### Requirement: Signed-out visitors are sent to the welcome page
When a person who is not signed in opens a page that needs a user, or when any API call of such a page answers `401`, the frontend SHALL show the welcome page at `/welcome`, keeping the requested address to return to after sign-in.

#### Scenario: Signed-out visitor opens the root address
- **WHEN** a person who is not signed in opens `/`
- **THEN** the welcome page is shown

#### Scenario: Session expires while using the app
- **WHEN** an API call of a page at `/` answers `401`
- **THEN** the welcome page is shown
- **AND** signing in from it returns the person to `/`

### Requirement: Welcome page offers sign-in
The welcome page SHALL present the app and offer one "Sign in / Sign up" action that starts sign-in at the backend with the address to return to. When it is opened after a failed sign-in, it SHALL say that sign-in did not succeed.

#### Scenario: Start sign-in from the welcome page
- **WHEN** a person on `/welcome` chooses "Sign in / Sign up"
- **THEN** the browser goes to `/api/auth/login` with the address to return to

#### Scenario: Sign-in failed
- **WHEN** a person opens `/welcome?signin=failed`
- **THEN** the page says that sign-in did not succeed and still offers "Sign in / Sign up"

#### Scenario: Signed-in user opens the welcome page
- **WHEN** a signed-in user opens `/welcome`
- **THEN** the home page is shown

### Requirement: Status page is public at its own address
The frontend SHALL show the backend status page at `/status` to anyone, signed in or not.

#### Scenario: Open the status page signed out
- **WHEN** a person who is not signed in opens `/status`
- **THEN** the backend status page is shown

### Requirement: Frame offers a way back
Every page except the home and the welcome page SHALL show a back arrow in the frame that returns to the previous page, or to the home when there is none.

#### Scenario: Back from a page opened directly
- **WHEN** a signed-in user opens `/status` directly and uses the back arrow
- **THEN** the home page is shown

#### Scenario: No back arrow on the home
- **WHEN** a signed-in user is on the home page
- **THEN** the frame shows no back arrow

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

### Requirement: Theme follows the system setting
The frontend SHALL show a light theme when the system prefers light colours and a dark theme when it prefers dark colours, switching when the setting changes.

#### Scenario: System in dark mode
- **WHEN** the device prefers a dark colour scheme
- **THEN** pages show the dark theme

#### Scenario: Setting changes while the app is open
- **WHEN** the device switches from dark to light while a page is open
- **THEN** the page switches to the light theme without a reload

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
