PHASE 8 TWO-MODE POV

Mode A: PURE SPECTATOR
- Clears selected AI when returning to observer.
- Hides top-panel civilization yields/resources and congress entry created by BSM.
- Does not use spectator data as an AI fallback.

Mode B: AI POV
- Selected AI is the single observer target.
- Existing BSM target-aware panels use that AI.
- The underlying PlayerManager.SetLocalObserverTo(target) path is retained so native UI contexts can use the selected player.

IMPORTANT TECHNICAL LIMITATION
Civilization VI's gameplay engine still creates the spectator as a major-player slot. This package does not claim to suppress engine-side era moments/era score generation because the supplied BSM source exposes no supported gameplay API for cancelling an era event or resetting player era score. UI hiding and target switching are implemented; true engine-level removal would require a reliable Firaxis gameplay hook.
