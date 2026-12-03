# Security

GuildEssentials.ERROR has no server component, no account and no telemetry. It runs inside the
game client and talks to other copies of itself over the guild addon channel.

## What it sends

One fixed record, when sharing is on: three status digits and three version numbers, plus a
timestamp and this addon's version. No name, level, class, gear, location, note, play time or
target. The exact wire format and the field-by-field reading of it are in the
[privacy contract](README.md#privacy-contract).

## What it never does

- It never installs, enables, disables or reconfigures another addon.
- It never writes to another addon's SavedVariables, and never calls another addon's functions
  beyond reading whether an API exists.
- It never bypasses a client restriction: no protected frames, no out-of-combat-only actions
  forced during combat, no addon-channel traffic outside the guild channel.

## Reporting

Open a [private security advisory](https://github.com/kidseib/GuildEssentials.ERROR/security/advisories/new)
if you find a way to make the addon send data outside the guild, accept a message from a
non-member, or act on a malformed message. Please do not file those as public issues first.

For everything else - a wrong status, a clipped label, a missing command - a normal issue is fine.
