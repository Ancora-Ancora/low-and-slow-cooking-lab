# display-units Specification

## Purpose

Lets each user see and enter cook temperatures and weights in metric (°C, kg) or US units (°F, lb), while cooks are always stored in metric.

## Requirements

### Requirement: Units start as metric
A user who has never chosen display units SHALL see metric units, whatever their interface language.

#### Scenario: New user with the English interface
- **WHEN** a new user with the English interface opens a cook's page
- **THEN** its temperatures are shown in °C and its weight in kg

### Requirement: Account menu sets the display units
The account menu SHALL offer a units selector with "Metric (°C, kg)" and "US (°F, lb)", showing the user's current choice. Choosing one SHALL save it on the user and apply it at once to every page.

#### Scenario: Switch to US units
- **WHEN** a signed-in user chooses "US (°F, lb)" in the account menu
- **THEN** the cook pages show temperatures in °F and weights in lb
- **AND** the choice is still in effect after signing in on another device

### Requirement: Cook values are shown in the chosen units
The frontend SHALL show a cook's temperatures and weight converted to the user's display units, temperatures in whole °F or to one decimal in °C, weights to two decimals in lb or to three in kg, without trailing zeros. Cooking time SHALL be shown in hours and minutes in both choices.

#### Scenario: Temperature in US units
- **WHEN** a user with US units opens a cook stored with the cooking temperature 107.22 °C
- **THEN** the page shows 225 °F

#### Scenario: Weight in metric
- **WHEN** a user with metric units opens a cook stored with the weight 2.5 kg
- **THEN** the page shows 2.5 kg

#### Scenario: Cooking time
- **WHEN** a user opens a cook with the cooking time 750 minutes
- **THEN** the page shows 12 h 30 min

### Requirement: Cook values are entered in the chosen units
The cook form SHALL take temperatures and weight in the user's display units and save them converted to °C and kg, so that a value entered in US units is shown back unchanged.

#### Scenario: Enter a temperature in °F
- **WHEN** a user with US units saves a cook with the cooking temperature 225 °F
- **THEN** the cook is stored with about 107.22 °C
- **AND** its page shows 225 °F

#### Scenario: Range checked in the chosen units
- **WHEN** a user with US units enters a final core temperature of 400 °F
- **THEN** the form says the value is out of range and shows the allowed range in °F
