BSM AI Observer Phase 5 Integrated

Base: Fix 6b.
Changed: CityStates.lua and mod identity only.
Behavior: City-State panel reads the selected AI through BSM_GetObservedPlayerID(); envoy/war/peace/levy operations are blocked for the spectator.
Untouched: diplomacy ribbon, leader list, technology tree, civics tree and existing target resolver.
Note: Espionage, Religion, Trade Routes and World Congress use base-game contexts not safely replaceable from Fix 6b alone, so they were deliberately not mass-patched. This package is a conservative integrated build, not a claim that every vanilla screen has been rewritten.
