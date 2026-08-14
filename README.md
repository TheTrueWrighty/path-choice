# SPRTN Life Path

A character-specific Legal/Illegal route system for Qbox.

## Requirements

- qbx_core
- ox_lib
- ox_target
- oxmysql

## Installation

1. Import `install.sql` into the same database used by Qbox.
2. Edit both NPC coordinates, job access, and route items in `config.lua`.
3. Add `ensure sprtn_lifepath` after its dependencies in `server.cfg`.
4. Add the admin ACE if required:
   `add_ace group.admin sprtn.lifepath.admin allow`

The airport NPC offers the choice only when the current `citizenid` has no saved
route. Every newly created character therefore gets its own choice.

## Rules included

- Legal characters can use all jobs.
- Illegal characters can use ordinary civilian jobs, including garbage work.
- Every job can be configured for Legal, Illegal, or both routes.
- A Legal character must wait 30 real days, then pay £50,000 at the hidden NPC.
- The conversion to Illegal is permanent unless an admin explicitly resets it.
- An Illegal character asking the hidden NPC to become Legal loses all cash in
  their pockets and is told to leave. Bank money is not stolen.
- All selections, conversions, robberies, and admin resets are audited.
- Each route can award its own configurable items once at initial selection.

## Job access configuration

Set access for each Qbox job name in `Config.JobAccess`:

```lua
Config.JobAccess = {
    police = { legal = true, illegal = false },
    garbage = { legal = true, illegal = true },
    drugdealer = { legal = false, illegal = true }
}
```

With `Config.AllowUnlistedJobs = true`, jobs not in the table are shared. Set it
to `false` if every job must be explicitly listed.

## Route item configuration

Add any valid ox_inventory item name to the appropriate list:

```lua
Config.RouteItems = {
    legal = {
        { item = 'phone', count = 1 },
        { item = 'legal_id_pack', count = 1, metadata = { route = 'legal' } }
    },
    illegal = {
        { item = 'burnerphone', count = 1 },
        { item = 'lockpick', count = 2 }
    }
}
```

Rewards cannot be claimed repeatedly because the route row is saved before the
items are issued and each citizen ID can have only one initial choice.

## Protecting other job resources

This resource cannot safely block every third-party script by job name alone.
Add the server-side check at the point where a player applies for or receives a
trusted job. Never rely only on a client check.

```lua
local allowed = exports.sprtn_lifepath:CanAccessJob(source, 'police')
if not allowed then
    TriggerClientEvent('ox_lib:notify', source, {
        type = 'error',
        description = 'This career requires Legal status.'
    })
    return
end
```

Other server exports:

```lua
local path = exports.sprtn_lifepath:GetPath(source) -- legal, illegal, or nil
local legal = exports.sprtn_lifepath:IsLegal(source)
local illegal = exports.sprtn_lifepath:IsIllegal(source)
```

Client callback, useful for hiding an interaction (still retain the server check):

```lua
local allowed = lib.callback.await('sprtn_lifepath:server:canAccessJob', false, 'police')
```

## Admin reset

`/resetlifepath CITIZENID`

This is intended for corrections only. It deletes the current selection so that
the character can choose again at the airport NPC.

## Criminal records

Illegal status is itself permanent and cannot convert back to Legal, so a player
with this route can never use the hidden NPC to clear their status. If your MDT
stores separate criminal records, keep its own hiring check alongside
`CanAccessJob`; different MDT resources use different database schemas/APIs.
