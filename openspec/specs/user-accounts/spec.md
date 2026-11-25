# user-accounts Specification

## Purpose
Lets people sign in through the app's OpenID Connect identity provider, gives each of them a user record and a session in the backend, and keeps every protected API call limited to a signed-in user.

## Requirements

### Requirement: Sign-in starts at the identity provider
The backend SHALL answer `GET /api/auth/login` by redirecting the browser to the identity provider's authorization endpoint with an authorization code request for the app. An optional `return_to` parameter SHALL be honoured only when it is a path on the app's own origin; any other value SHALL be replaced by `/`.

#### Scenario: Start sign-in
- **WHEN** a browser sends `GET /api/auth/login`
- **THEN** the response is a redirect to the identity provider's authorization endpoint
- **AND** the request asks for an authorization code for the app's client

#### Scenario: Return path on another origin
- **WHEN** a browser sends `GET /api/auth/login?return_to=https://evil.example/`
- **THEN** after a successful sign-in the browser is sent to `/`, not to `https://evil.example/`

### Requirement: Successful sign-in opens a session
When the identity provider sends the browser back with a valid authorization code, the backend SHALL verify the sign-in, open a session for the user and redirect the browser to the requested return path, setting a session cookie that is `HttpOnly`, `Secure` and `SameSite=Lax` and is valid for the whole origin.

#### Scenario: Sign-in completes
- **WHEN** the identity provider redirects the browser to `/api/auth/callback` with a valid code for a sign-in started with `return_to=/status`
- **THEN** the response redirects to `/status`
- **AND** it sets a session cookie with `HttpOnly`, `Secure`, `SameSite=Lax` and `Path=/`

### Requirement: Failed sign-in opens no session
When the callback carries an error from the identity provider, a missing or wrong state, or a code that cannot be redeemed, the backend SHALL open no session and SHALL redirect the browser to the welcome page with a sign-in failure marker.

#### Scenario: Provider reports an error
- **WHEN** the identity provider redirects to `/api/auth/callback` with `error=access_denied`
- **THEN** no session cookie is set
- **AND** the response redirects to `/welcome?signin=failed`

#### Scenario: State does not match
- **WHEN** a browser reaches `/api/auth/callback` with a `state` that does not belong to a sign-in it started
- **THEN** no session cookie is set
- **AND** the response redirects to `/welcome?signin=failed`

### Requirement: One user record per provider account
The backend SHALL keep one user record for each pair of identity provider issuer and subject: the first sign-in of an account creates it, and later sign-ins of the same account reuse it. The name shown for the user SHALL come from the provider's name claim, or from its email when no name is given.

#### Scenario: First sign-in
- **WHEN** an account signs in for the first time
- **THEN** a new user record is created for its issuer and subject

#### Scenario: Second sign-in
- **WHEN** the same account signs in again
- **THEN** no new user record is created
- **AND** the session belongs to the existing user

### Requirement: Protected API calls need a session
Every `/api` endpoint except health, the sign-in endpoints and the API documentation SHALL answer `401` with Problem Details when the request carries no session cookie, an unknown one or an expired one.

#### Scenario: No session
- **WHEN** a client sends `GET /api/me` without a session cookie
- **THEN** the response status is `401`
- **AND** the body is Problem Details with `status` equal to `401`

#### Scenario: Health stays public
- **WHEN** a client sends `GET /api/health` without a session cookie
- **THEN** the response status is `200`

### Requirement: Sessions expire after 30 days without use
A session SHALL stay valid while it is used, and SHALL expire 30 days after the last request that used it.

#### Scenario: Session in use
- **WHEN** a session last used 29 days ago is used for a request
- **THEN** the request is treated as signed in
- **AND** the session stays valid for another 30 days

#### Scenario: Session unused for 30 days
- **WHEN** a session last used more than 30 days ago is used for a request to a protected endpoint
- **THEN** the response status is `401`

### Requirement: Signing out ends the session
The backend SHALL answer `POST /api/auth/logout` by ending the current session, clearing the session cookie and returning the address at which the browser ends its identity provider session and then comes back to the welcome page. After that the old cookie value SHALL no longer authenticate.

#### Scenario: Sign out
- **WHEN** a signed-in client sends `POST /api/auth/logout`
- **THEN** the response clears the session cookie
- **AND** the body gives the identity provider address to visit next
- **AND** a later request carrying the old cookie value to `GET /api/me` answers `401`

### Requirement: State-changing calls must come from the app's origin
The backend SHALL reject with `403` Problem Details any `POST`, `PUT`, `PATCH` or `DELETE` request to `/api` whose `Origin` header is present and is not the app's own origin.

#### Scenario: Cross-site sign-out attempt
- **WHEN** a request to `POST /api/auth/logout` carries `Origin: https://evil.example`
- **THEN** the response status is `403`
- **AND** the session is not ended

### Requirement: Current user is readable
The backend SHALL answer `GET /api/me`, for a signed-in user, with `200` and the user's display name, interface language and display units. The language is `it`, `en`, or `null` when the user has never chosen one. The units are `metric` or `us`, and `metric` when the user has never chosen.

#### Scenario: Read the current user
- **WHEN** a signed-in user who chose Italian sends `GET /api/me`
- **THEN** the response status is `200`
- **AND** the body has the user's display name and `language` equal to `it`

#### Scenario: Units of a new user
- **WHEN** a user who has never chosen display units sends `GET /api/me`
- **THEN** the body has `units` equal to `metric`

### Requirement: User can set the interface language
The backend SHALL let a signed-in user set their interface language with `PATCH /api/me` to `it` or `en`, keeping it on the user record, and SHALL answer `422` Problem Details for any other value, `null` included.

#### Scenario: Choose English
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `en`
- **THEN** the response status is `200` with `language` equal to `en`
- **AND** a later `GET /api/me` returns `language` equal to `en`

#### Scenario: Unsupported language
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `fr`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `language`

#### Scenario: Null language
- **WHEN** a signed-in user sends `PATCH /api/me` with `language` equal to `null` and `units` equal to `us`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `language`
- **AND** the user's units are unchanged

### Requirement: The browser never receives provider tokens
The backend SHALL NOT send the identity provider's access, refresh or ID tokens to the browser, in any response body, header or cookie.

#### Scenario: Sign-in response
- **WHEN** the sign-in callback completes
- **THEN** neither the response nor the cookies it sets contain an access, refresh or ID token

### Requirement: User can set the display units
The backend SHALL let a signed-in user set their display units with `PATCH /api/me` to `metric` or `us`, keeping them on the user record, and SHALL answer `422` Problem Details for any other value, `null` included. A `PATCH /api/me` SHALL change only the values it carries, and one carrying none SHALL be refused with `422`.

#### Scenario: Choose US units
- **WHEN** a signed-in user who chose Italian sends `PATCH /api/me` with `units` equal to `us`
- **THEN** the response status is `200` with `units` equal to `us` and `language` still `it`
- **AND** a later `GET /api/me` returns `units` equal to `us`

#### Scenario: Unsupported units
- **WHEN** a signed-in user sends `PATCH /api/me` with `units` equal to `imperial`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `units`

#### Scenario: Empty update
- **WHEN** a signed-in user sends `PATCH /api/me` with an empty body
- **THEN** the response status is `422`

#### Scenario: Null units
- **WHEN** a signed-in user sends `PATCH /api/me` with `units` equal to `null`
- **THEN** the response status is `422`
- **AND** the body is Problem Details with an `errors` list naming `units`
