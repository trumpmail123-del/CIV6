BSM AI Observer Phase 6 Manual Observer

Changes from Phase 5:
1. Spectator no longer establishes diplomatic contact (SetHasMet) with AI civilizations.
2. Spectator receives full map visibility at initialization without diplomatic meetings.
3. Normal observer turns no longer auto-end. You press End Turn manually; AI then completes its turns.

Important: Civilization VI still requires the observer to occupy a player slot internally. Phase 6 suppresses diplomatic contact and exposes all civilizations without treating the observer as a normally met civilization, but engine-level systems may still internally recognize the slot as a player.
