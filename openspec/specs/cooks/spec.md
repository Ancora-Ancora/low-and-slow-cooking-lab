# cooks Specification

## Purpose

Lets a signed-in user keep their cooks: one way of cooking a cut, with its method, parameters, notes, rating and the day it was last cooked, found again from the home, from a cut's page or by search.

## Requirements

### Requirement: User creates a cook
The backend SHALL let a signed-in user create a cook with `POST /api/cooks`, answering `201` with the new cook. A cook SHALL have a cut the user can see, a cooking method and a last cooked day; its name, cooking temperature, cooking time, final core temperature, weight, notes and rating are optional, and it starts as not a favorite.

#### Scenario: Create a cook
- **WHEN** a signed-in user creates a cook of "Punta di petto" with the method "Smoker", the cooking temperature 110 °C and the last cooked day 2026-11-15
- **THEN** the backend answers `201` with the cook, its cut, its animal and those values
- **AND** the cook is not a favorite and has no rating

#### Scenario: Cut the user cannot see
- **WHEN** a signed-in user creates a cook of another user's custom cut
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `cut_id`

#### Scenario: Cook without a method
- **WHEN** a signed-in user creates a cook whose method is "  "
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `method`

### Requirement: Cook text values have valid lengths
The backend SHALL trim the name, method and notes, store a blank name as no name, and refuse with `422` Problem Details naming the field a name over 60 characters, a method over 40 characters, notes over 10000 characters, and control characters in a name or method.

#### Scenario: Blank name
- **WHEN** a signed-in user creates a cook named "   "
- **THEN** the cook is stored with no name

#### Scenario: Method too long
- **WHEN** a signed-in user creates a cook with a method of 41 characters
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `method`

### Requirement: Cook numbers and days have valid ranges
The backend SHALL refuse with `422` Problem Details naming the field a cooking temperature outside 0–500 °C, a final core temperature outside 0–150 °C, a cooking time outside 1–20160 minutes, a weight outside 0.01–200 kg, a rating other than a whole number from 1 to 5, and a last cooked day more than one day after the server's current date.

#### Scenario: Rating out of range
- **WHEN** a signed-in user creates a cook with the rating 6
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `rating`

#### Scenario: Last cooked in the future
- **WHEN** a signed-in user creates a cook whose last cooked day is a week after today
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `last_cooked`

### Requirement: Cooks are visible only to their user
A cook SHALL be visible only to the user who created it. For any other user the backend SHALL answer as if it did not exist.

#### Scenario: Another user reads a cook
- **WHEN** a signed-in user reads, edits or deletes a cook of another user
- **THEN** the backend answers `404` with Problem Details

#### Scenario: Cooks without a session
- **WHEN** a request without a session asks for `GET /api/cooks`
- **THEN** the backend answers `401` with Problem Details

### Requirement: Backend serves one cook
The backend SHALL answer `GET /api/cooks/{cook}` with `200` and the cook's values, its cut with its butcher chart and animal, its method, rating, favorite flag and last cooked day.

#### Scenario: Read a cook
- **WHEN** a signed-in user reads their cook of "Punta di petto"
- **THEN** the answer names the cut "Punta di petto", the animal beef and the Italian butchery style

### Requirement: User edits a cook
The backend SHALL let a user change any value of their cook except its last cooked day with `PATCH /api/cooks/{cook}`, answering `200` with the cook. The cut SHALL be changeable to any cut the user can see. A value sent as `null` SHALL clear an optional value.

#### Scenario: Change the cut
- **WHEN** a signed-in user changes the cut of their cook from "Punta di petto" to "Brisket" of the American beef butcher chart
- **THEN** the backend answers `200` and the cook's cut is "Brisket"

#### Scenario: Editing does not move last cooked
- **WHEN** a signed-in user edits the notes of a cook last cooked on 2026-11-15
- **THEN** its last cooked day is still 2026-11-15

#### Scenario: Clear the rating
- **WHEN** a signed-in user edits their cook rated 4 and sends the rating `null`
- **THEN** the cook has no rating

### Requirement: User records cooking again
The backend SHALL let a user record that they cooked a cook again with `POST /api/cooks/{cook}/cooked-again`, a day and optionally a new rating and new notes, answering `200` with the cook. The last cooked day SHALL become the given day only when it is later than the current one. A cook SHALL keep no history of earlier cookings. A rating or notes sent as `null` SHALL be cleared; one not sent SHALL stay unchanged.

#### Scenario: Cooked again today
- **WHEN** a signed-in user records that they cooked again on 2026-11-19 a cook last cooked on 2026-11-15, with the rating 5
- **THEN** the cook's last cooked day is 2026-11-19 and its rating is 5

#### Scenario: Earlier day does not move last cooked back
- **WHEN** a signed-in user records that they cooked again on 2026-11-01 a cook last cooked on 2026-11-15
- **THEN** the cook's last cooked day is still 2026-11-15

#### Scenario: Cooked again keeps the notes when none are sent
- **WHEN** a signed-in user records cooking again without notes
- **THEN** the cook's notes are unchanged

#### Scenario: Cooked again with no rating clears it
- **WHEN** a signed-in user records cooking again a cook rated 4, with the rating `null`
- **THEN** the response status is `200` and the cook has no rating

#### Scenario: Cooked again keeps the rating when none is sent
- **WHEN** a signed-in user records cooking again a cook rated 4, without a rating
- **THEN** the cook's rating is still 4

### Requirement: User deletes a cook
The backend SHALL let a user delete their cook with `DELETE /api/cooks/{cook}`, answering `204`. A deleted cook SHALL be gone for good.

#### Scenario: Delete a cook
- **WHEN** a signed-in user deletes their cook
- **THEN** the backend answers `204`
- **AND** reading the cook answers `404`

### Requirement: Cooks go with their user
When a user record is deleted, the backend SHALL delete that user's cooks with it, also the cooks of that user's custom cuts.

#### Scenario: User with cooks of custom cuts deleted
- **WHEN** the user record of a user with a cook of their custom cut "Spider steak" is deleted
- **THEN** neither the cook nor "Spider steak" exists any more

### Requirement: Backend lists a user's cooks in three orders
The backend SHALL answer `GET /api/cooks` with `200` and all the user's cooks in the requested order: the custom order (the default: favorites first, then the others, each group in the user's order), last cooked (latest first), or rating (highest first, unrated last). Ties SHALL follow the custom order.

#### Scenario: Custom order puts favorites first
- **WHEN** a signed-in user with the favorite "Pulled pork" and the other cooks "Brisket" and "Ribs" lists their cooks in the custom order
- **THEN** "Pulled pork" comes first

#### Scenario: Rating order puts unrated cooks last
- **WHEN** a signed-in user with the cooks "Brisket" rated 3, "Ribs" unrated and "Pulled pork" rated 5 lists their cooks by rating
- **THEN** the order is "Pulled pork", "Brisket", "Ribs"

#### Scenario: Last cooked order
- **WHEN** a signed-in user lists their cooks by last cooked
- **THEN** the cook cooked most recently comes first

### Requirement: New cooks go last in their group
A new cook SHALL go last among the user's non-favorite cooks in the custom order, and a cook marked or unmarked as favorite SHALL go last in its new group.

#### Scenario: Mark as favorite
- **WHEN** a signed-in user with the favorites "Pulled pork" and "Ribs" marks "Brisket" as favorite
- **THEN** the custom order starts "Pulled pork", "Ribs", "Brisket"

### Requirement: User sets the custom order
The backend SHALL let a user set the custom order with `PUT /api/cooks/order` and the ids of all their cooks, favorites first, answering `204`. A list that does not name exactly the user's cooks SHALL be refused with `409` Problem Details, and a list that puts a non-favorite before a favorite with `422` Problem Details. Ids SHALL be compared as UUIDs, whatever their letter case. A list of more than 1000 ids SHALL be refused with `422` Problem Details.

#### Scenario: Reorder the other cooks
- **WHEN** a signed-in user with the non-favorite cooks "Brisket", "Ribs" sets the order "Ribs", "Brisket"
- **THEN** the custom order lists "Ribs" before "Brisket"

#### Scenario: Stale list
- **WHEN** a signed-in user sets an order that leaves out one of their cooks
- **THEN** the backend answers `409` with Problem Details

#### Scenario: Favorite after another cook
- **WHEN** a signed-in user sets an order that puts a non-favorite cook before a favorite
- **THEN** the backend answers `422` with Problem Details

#### Scenario: Ids in upper case
- **WHEN** a signed-in user sets an order naming all their cooks with ids written in upper case
- **THEN** the backend answers `204` and the custom order follows the list

#### Scenario: List too long
- **WHEN** a signed-in user sets an order of 1001 ids
- **THEN** the backend answers `422` with Problem Details

### Requirement: Backend searches and filters a user's cooks
`GET /api/cooks` SHALL take an optional text `q` of 1 to 60 characters, trimmed, matched as a substring, ignoring letter case, spacing and accents, against the cook's name, its cut's names and synonyms in every interface language, its animal's names, its method and its notes, and the optional filters `animal`, `method` and `cut`. Only cooks matching all given conditions SHALL be listed.

#### Scenario: Search by a synonym of the cut
- **WHEN** a signed-in user with a cook of "Punta di petto" searches their cooks for "brisket"
- **THEN** that cook is listed

#### Scenario: Search in the notes, ignoring accents
- **WHEN** a signed-in user with a cook whose notes say "un'ora di riposo, così è più tenero" searches for "PIU TENERO"
- **THEN** that cook is listed

#### Scenario: Filter by animal and method
- **WHEN** a signed-in user lists their cooks with the animal beef and the method "smoker"
- **THEN** only their beef cooks whose method is "Smoker" are listed

#### Scenario: Search too long
- **WHEN** a signed-in user searches their cooks with a text of 61 characters
- **THEN** the backend answers `422` with Problem Details whose `errors` list names `q`

### Requirement: Methods differing in case or spacing are the same
Two cooking methods SHALL be the same when they are equal ignoring letter case and spacing; hyphens and accents count. A cook saved with a method the user's other cooks already have SHALL take the spelling those cooks use.

#### Scenario: Method with other spacing and case
- **WHEN** a signed-in user who has cooks with the method "Slow cooker" creates a cook with the method "slowcooker"
- **THEN** the new cook's method is "Slow cooker"

#### Scenario: Hyphen makes another method
- **WHEN** a signed-in user who has cooks with the method "sous-vide" creates a cook with the method "sous vide"
- **THEN** the new cook's method is "sous vide"

### Requirement: Backend lists the values of a user's cooks
The backend SHALL answer `GET /api/cooks/facets` with `200`, the animals of the user's cooks and the methods the user's cooks use, each once.

#### Scenario: Facets of a user's cooks
- **WHEN** a signed-in user with a beef cook by "Smoker" and a pork cook by "Smoker" reads the facets
- **THEN** the answer has the animals beef and pork and the method "Smoker" once

### Requirement: Home lists the user's cooks as cards
The home SHALL list the signed-in user's cooks as cards, each with the cook's name (the cut's name in the interface language when it has none), its cut and animal, its method, its rating as 1 to 5 flames, its last cooked day and its animal's sprite. Choosing a card SHALL open the cook's page.

#### Scenario: Card of a cook without a name
- **WHEN** a signed-in user with the Italian interface has an unnamed cook of "Punta di petto" by "Smoker", rated 4
- **THEN** its card shows "Punta di petto", "Manzo", "Smoker", four flames, its last cooked day and the beef sprite

#### Scenario: Open a cook from the home
- **WHEN** a signed-in user chooses a card on the home
- **THEN** the page of that cook is shown

### Requirement: Home invites the first cook
With no cooks, the home SHALL say there are no cooks yet and offer to create the first one.

#### Scenario: Home with no cooks
- **WHEN** a signed-in user with no cooks opens `/`
- **THEN** the home says there are no cooks yet and offers "New cook"

### Requirement: Home order choice is remembered on the device
The home SHALL offer the custom order, last cooked and rating, and SHALL open on the order last chosen on that device, the custom order otherwise.

#### Scenario: Order kept after a reload
- **WHEN** a signed-in user chooses the rating order on the home and reloads the page
- **THEN** the home lists the cooks by rating

### Requirement: Home lets the user reorder cooks
In the custom order with no search text and no filter, the home SHALL let the user drag a cook, or move it up or down, within its group (favorites or the others), and SHALL save the new order. With a search text or a filter, or in another order, the home SHALL not offer reordering.

#### Scenario: Move a cook up
- **WHEN** a signed-in user in the custom order chooses "Move up" on the second non-favorite cook
- **THEN** it becomes the first non-favorite cook
- **AND** it stays there after a reload

#### Scenario: No reordering while filtering
- **WHEN** a signed-in user has the method filter "Smoker" active
- **THEN** the home offers no drag handle and no "Move up" or "Move down"

### Requirement: Home searches and filters cooks
The home SHALL offer a search field and filter chips for the animals and the methods of the user's cooks; the list SHALL show only the cooks matching the search text and every chosen chip.

#### Scenario: Filter chips come from the user's cooks
- **WHEN** a signed-in user whose cooks are of beef and pork opens the home
- **THEN** the animal chips are beef and pork only

#### Scenario: Search from the home
- **WHEN** a signed-in user types "brisket" in the home search field
- **THEN** the home lists only the cooks matching "brisket"

### Requirement: New cook starts by picking a cut
A floating "New cook" button on the home SHALL open the animals page in pick mode. There, choosing an animal SHALL open its butcher chart in pick mode, where tapping a cut's area, or a row of the cut list, SHALL open the cook form with that cut. Adding a custom animal or cut SHALL stay possible in pick mode.

#### Scenario: Pick a cut on the chart
- **WHEN** a signed-in user chooses "New cook", then "Manzo", then taps the area of "Punta di petto"
- **THEN** the new-cook form is shown with the cut "Punta di petto"

#### Scenario: Pick a cut with no area
- **WHEN** a signed-in user in pick mode chooses the whole chicken in the cut list
- **THEN** the new-cook form is shown with that cut

### Requirement: Cook form asks for the cook's values
The cook form SHALL show the chosen cut with a way to change it, and fields for the name, method, cooking temperature, cooking time, final core temperature, weight, notes and rating; for a new cook also the last cooked day, today by default. Temperatures and weight SHALL be entered in the user's display units. Saving SHALL open the cook's page.

#### Scenario: Save a new cook
- **WHEN** a signed-in user fills the new-cook form with the method "Smoker" and saves it
- **THEN** the page of the new cook is shown

#### Scenario: Method is required
- **WHEN** a signed-in user saves the cook form with no method
- **THEN** the form says the method is required and nothing is saved

#### Scenario: Edit form has no last cooked day
- **WHEN** a signed-in user opens the edit form of a cook
- **THEN** the form has no field for the last cooked day

### Requirement: Method field suggests methods
The method field SHALL suggest the methods of the user's cooks followed by a starter list in the interface language (sous-vide, smoker, oven, barbecue, kamado, slow cooker), leaving out starter entries that are the same method as one of the user's.

#### Scenario: Starter list for a new user
- **WHEN** a signed-in user with no cooks and the English interface opens the method field
- **THEN** it suggests sous-vide, smoker, oven, barbecue, kamado and slow cooker

#### Scenario: User's spelling replaces the starter entry
- **WHEN** a signed-in user with cooks by "Smoker " and the English interface opens the method field
- **THEN** it suggests "Smoker" once

### Requirement: Cook page shows the cook
A cook's page SHALL show its name, cut and animal (linking to the cut's page), method, the parameters it has in the user's display units, notes, rating, last cooked day and favorite flag, and SHALL offer "Cooked again", "Edit", "Delete" and marking or unmarking it as favorite. "Delete" SHALL ask for confirmation, and after it the home SHALL be shown.

#### Scenario: Delete from the cook page
- **WHEN** a signed-in user chooses "Delete" on a cook's page and confirms
- **THEN** the home is shown without that cook

#### Scenario: Delete cancelled
- **WHEN** a signed-in user chooses "Delete" on a cook's page and cancels
- **THEN** the cook still exists

#### Scenario: Cook page of an unknown cook
- **WHEN** a signed-in user opens the page of a cook that does not exist
- **THEN** the error page shows `404`

### Requirement: Cooked again asks for the day
"Cooked again" SHALL open a dialog with the day, today by default and editable, the rating and the notes, filled with the cook's current values; confirming SHALL record cooking again and show the updated cook.

#### Scenario: Confirm cooked again
- **WHEN** a signed-in user chooses "Cooked again", keeps today's day, picks four flames and confirms
- **THEN** the cook page shows today as the last cooked day and four flames

### Requirement: Cook page keeps the screen awake
While a cook's page is visible, the frontend SHALL keep the screen awake when the device supports it, with a toggle that is on by default. Turning the toggle off SHALL let the screen sleep; when the device refuses to keep it awake, the toggle SHALL say "Not available on this device". On devices with no wake lock support the toggle SHALL not be shown. Once it says so, it SHALL keep saying so until a request succeeds.

#### Scenario: Screen kept awake on open
- **WHEN** a signed-in user opens a cook's page on a device that supports the wake lock
- **THEN** the screen is kept awake and the toggle is on

#### Scenario: Lock comes back after switching apps
- **WHEN** a signed-in user with the toggle on leaves the app and comes back to the cook's page
- **THEN** the screen is kept awake again

#### Scenario: First request refused until a tap
- **WHEN** the device refuses the first request because the user has not touched the page yet, and the user then taps the page
- **THEN** the screen is kept awake

#### Scenario: Device refuses the lock
- **WHEN** the device refuses to keep the screen awake also after a tap
- **THEN** the toggle says "Not available on this device"

#### Scenario: Refused again after switching apps
- **WHEN** the toggle says "Not available on this device", the user leaves the app and comes back, and the device refuses again
- **THEN** the toggle says "Not available on this device" throughout and is never shown on

#### Scenario: Available again after switching apps
- **WHEN** the toggle says "Not available on this device", the user leaves the app and comes back, and the device now grants the lock
- **THEN** the screen is kept awake and the toggle is on

#### Scenario: Toggle off
- **WHEN** a signed-in user turns the toggle off
- **THEN** the screen is no longer kept awake

#### Scenario: No support
- **WHEN** a signed-in user opens a cook's page in a browser with no wake lock interface
- **THEN** no wake lock toggle is shown

### Requirement: Changing the cut keeps the typed values
Choosing "Change cut" in the cook form SHALL keep the values typed so far without asking to discard them: after a cut is picked, the form SHALL show those values with the new cut. Cancelling the pick SHALL return to the form with its values and the cut it showed before. Opening the form anew, from "New cook" or "Edit", SHALL start from the cook's saved values.

#### Scenario: Change cut keeps the typed values
- **WHEN** a signed-in user types the method "Smoker" in the new-cook form, chooses "Change cut" and picks "Costine"
- **THEN** the new-cook form shows the cut "Costine" and the method "Smoker"
- **AND** no confirmation to discard the values was asked

#### Scenario: Cancel the pick keeps the earlier picked cut
- **WHEN** a signed-in user editing a cook changes its cut to "Costine", chooses "Change cut" again and cancels the pick
- **THEN** the edit form shows the cut "Costine" with the values typed before

#### Scenario: New cook starts clean
- **WHEN** a signed-in user leaves the new-cook form through "Change cut", goes back to the home and chooses "New cook" again
- **THEN** the new-cook form shows none of the values typed before

### Requirement: Home search and chips survive navigation
The home's search text and chosen chips SHALL be kept when the user opens a cook and comes back, and when the page is reloaded.

#### Scenario: Back from a cook keeps the search
- **WHEN** a signed-in user searches "brisket" and chooses the beef chip on the home, opens a cook and goes back
- **THEN** the home shows the search "brisket" with the beef chip chosen and the matching cooks

#### Scenario: Reload keeps the search
- **WHEN** a signed-in user searches "brisket" on the home and reloads the page
- **THEN** the home shows the search "brisket" and the matching cooks

### Requirement: Home lays out its controls beside the cooks on desktop
On screens 64rem wide or wider the home SHALL be laid out in two columns (see `app-shell`, *Pages can be laid out in two columns on desktop*): the order choice, the search field and the filter chips in a narrow side column, and the cooks in the main column as a grid of cards, as many per row as fit. While the home offers reordering, the cooks SHALL stay a single list, one card per row.

#### Scenario: Cards in a grid on desktop
- **WHEN** a signed-in user with six cooks opens the home in the last cooked order in a window 1280 CSS pixels wide
- **THEN** the order choice, search field and chips are in a column beside the cooks
- **AND** more than one card is shown on the same row

#### Scenario: Single list while reordering
- **WHEN** a signed-in user opens the home in the custom order with no search text and no filter in a window 1280 CSS pixels wide
- **THEN** the cooks are one card per row, with their move controls

#### Scenario: One column on the phone
- **WHEN** a signed-in user opens the home in a window 375 CSS pixels wide
- **THEN** the order choice, search field and chips are above the cooks, one card per row
