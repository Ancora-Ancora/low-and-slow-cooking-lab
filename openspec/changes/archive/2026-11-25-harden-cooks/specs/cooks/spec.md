# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
