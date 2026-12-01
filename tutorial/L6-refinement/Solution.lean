import ParcelHub

namespace L6
open ParcelHub ParcelHub.Access

def purge {Hash : Type} (cache : Cache Hash) (now : Duration) : Cache Hash :=
  cache.filter fun e => decide (now < e.expiresAt)

theorem purge_invisible {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (purgedAt now : Duration) (code : Code)
    (later : purgedAt ≤ now) :
    check hash (purge cache purgedAt) now code = check hash cache now code := by
  simp only [check, purge, List.find?_filter]
  congr 2
  funext e
  simp only [Duration.le_def, Duration.lt_def] at *
  by_cases fresh : now.ms < e.expiresAt.ms
  · have : purgedAt.ms < e.expiresAt.ms := by omega
    simp [fresh, this]
  · simp [fresh]

theorem purge_unique {Hash : Type} (cache : Cache Hash) (now : Duration) (unique : Unique cache) :
    Unique (purge cache now) := by
  intro a ha b hb same
  simp only [purge, List.mem_filter] at ha hb
  exact unique a ha.1 b hb.1 same

end L6
