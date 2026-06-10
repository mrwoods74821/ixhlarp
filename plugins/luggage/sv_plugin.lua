local PLUGIN = PLUGIN

-- Server-side logic for the luggage plugin is intentionally minimal:
-- animation overrides and prop drawing are both driven by inventory checks
-- that run locally on each realm, keeping client and server in sync without
-- requiring networked state.
