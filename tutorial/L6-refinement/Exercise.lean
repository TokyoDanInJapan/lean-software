import ParcelHub

-- Exercise for module L6. Complete the TODOs, and run `python tools/check.py L6`.
--
-- The cache grows. The firmware wants to remove the expired entries at night.

namespace L6
open ParcelHub ParcelHub.Access

-- TODO 1: The cache without the entries that have expired at `now`.
def purge {Hash : Type} (cache : Cache Hash) (now : Duration) : Cache Hash := sorry

-- TODO 2: Nobody notices. Every later check gives the same answer.
-- `List.find?_filter` joins the two conditions.
theorem purge_invisible {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (purgedAt now : Duration) (code : Code)
    (later : purgedAt ≤ now) :
    check hash (purge cache purgedAt) now code = check hash cache now code := sorry

-- TODO 3: The hashes stay unique.
theorem purge_unique {Hash : Type} (cache : Cache Hash) (now : Duration) (unique : Unique cache) :
    Unique (purge cache now) := sorry

end L6
