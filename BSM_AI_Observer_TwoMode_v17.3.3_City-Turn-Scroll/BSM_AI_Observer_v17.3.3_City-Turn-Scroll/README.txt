BSM AI Observer Phase 3-4 Fix 6b

Built from the user-verified Fix 5 baseline.

Phase 3:
- Camera focus is added directly inside the existing OnLeaderClicked handler.
- The AI leader switching list and its initialization are not modified.
- Focus priority: capital, then Settler.

Phase 4:
- No experimental fog-of-war change is included in this build. The previous Fix 6 changed a gameplay visibility hook and coincided with loss of the AI switch list, so that change has been reverted. Real single-civilization vision will be implemented separately after Phase 3 is verified.

This build intentionally preserves Fix 5 tech/civic behavior.
