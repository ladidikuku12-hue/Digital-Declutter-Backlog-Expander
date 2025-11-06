;; title: duplicate-screenshot-recognition
;; version: 1.0.0
;; summary: Detects and catalogs duplicate screenshots with pattern recognition
;; description: Rewards users for their impressive collections of nearly identical screenshots

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-registered (err u203))
(define-constant err-invalid-sequence (err u204))
(define-constant err-collection-full (err u205))

;; Recognition scoring constants
(define-constant base-recognition-score u5)
(define-constant sequential-bonus u20)
(define-constant cluster-bonus u35)
(define-constant high-count-multiplier u10)
(define-constant pattern-match-bonus u15)

;; Maximum screenshots per collection
(define-constant max-collection-size u1000)

;; data vars
(define-data-var total-screenshots uint u0)
(define-data-var total-collectors uint u0)
(define-data-var largest-collection uint u0)
(define-data-var top-collector principal contract-owner)
(define-data-var total-duplicates-detected uint u0)

;; data maps

;; Store individual screenshot records
(define-map screenshots
  { screenshot-id: uint }
  {
    collector: principal,
    filename: (string-ascii 128),
    sequence-number: uint,
    file-size: uint,
    timestamp: uint,
    is-duplicate: bool,
    duplicate-of: (optional uint),
    pattern-score: uint
  }
)

;; Track screenshot collections per user
(define-map collections
  { collector: principal }
  {
    total-screenshots: uint,
    total-duplicates: uint,
    recognition-score: uint,
    highest-sequence: uint,
    joined-at: uint,
    is-active: bool,
    last-updated: uint
  }
)

;; Map screenshot patterns (base filename) to IDs
(define-map screenshot-patterns
  { pattern-hash: (buff 32) }
  {
    first-id: uint,
    count: uint,
    latest-sequence: uint
  }
)

;; Track duplicate clusters (groups of duplicates)
(define-map duplicate-clusters
  { cluster-id: uint }
  {
    base-screenshot-id: uint,
    member-count: uint,
    creator: principal,
    created-at: uint
  }
)

;; Leaderboard for top collectors
(define-map recognition-leaderboard
  { rank: uint }
  {
    collector: principal,
    score: uint,
    collection-size: uint
  }
)

;; public functions

;; Register a screenshot and detect duplicates
(define-public (register-screenshot
  (filename (string-ascii 128))
  (sequence-number uint)
  (file-size uint)
)
  (let
    (
      (screenshot-id (+ (var-get total-screenshots) u1))
      (caller tx-sender)
      (current-time stacks-block-height)
      (pattern-hash (extract-pattern-hash filename))
    )
    ;; Validate inputs
    (asserts! (> (len filename) u0) err-invalid-input)
    (asserts! (> file-size u0) err-invalid-input)
    
    (let
      (
        (existing-pattern (map-get? screenshot-patterns { pattern-hash: pattern-hash }))
        (is-duplicate (is-some existing-pattern))
        (duplicate-of (if is-duplicate
          (some (get first-id (unwrap-panic existing-pattern)))
          none
        ))
        (pattern-score (calculate-pattern-score filename sequence-number is-duplicate))
      )
      
      ;; Store screenshot record
      (map-set screenshots
        { screenshot-id: screenshot-id }
        {
          collector: caller,
          filename: filename,
          sequence-number: sequence-number,
          file-size: file-size,
          timestamp: current-time,
          is-duplicate: is-duplicate,
          duplicate-of: duplicate-of,
          pattern-score: pattern-score
        }
      )
      
      ;; Update or create pattern tracking
      (if is-duplicate
        (let
          (
            (pattern-data (unwrap-panic existing-pattern))
          )
          (map-set screenshot-patterns
            { pattern-hash: pattern-hash }
            {
              first-id: (get first-id pattern-data),
              count: (+ (get count pattern-data) u1),
              latest-sequence: sequence-number
            }
          )
          (var-set total-duplicates-detected (+ (var-get total-duplicates-detected) u1))
        )
        (map-set screenshot-patterns
          { pattern-hash: pattern-hash }
          {
            first-id: screenshot-id,
            count: u1,
            latest-sequence: sequence-number
          }
        )
      )
      
      ;; Update collection
      (try! (update-collection caller pattern-score is-duplicate sequence-number current-time))
      
      ;; Update global tracking
      (var-set total-screenshots screenshot-id)
      
      ;; Update leaderboard if needed
      (try! (update-recognition-leaderboard caller))
      
      (ok screenshot-id)
    )
  )
)

;; Update user's collection stats
(define-private (update-collection
  (collector principal)
  (new-score uint)
  (is-duplicate bool)
  (sequence-num uint)
  (current-height uint)
)
  (let
    (
      (collection-data (default-to
        {
          total-screenshots: u0,
          total-duplicates: u0,
          recognition-score: u0,
          highest-sequence: u0,
          joined-at: u0,
          is-active: false,
          last-updated: u0
        }
        (map-get? collections { collector: collector })
      ))
      (joined-time (if (is-eq (get joined-at collection-data) u0) current-height (get joined-at collection-data)))
      (update-time current-height)
      (updated-total (+ (get total-screenshots collection-data) u1))
      (updated-duplicates (if is-duplicate
        (+ (get total-duplicates collection-data) u1)
        (get total-duplicates collection-data)
      ))
      (updated-score (+ (get recognition-score collection-data) new-score))
      (updated-highest (if (> sequence-num (get highest-sequence collection-data))
        sequence-num
        (get highest-sequence collection-data)
      ))
    )
    
    ;; Check collection size limit
    (asserts! (< updated-total max-collection-size) err-collection-full)
    
    ;; Update collection record
    (map-set collections
      { collector: collector }
      {
        total-screenshots: updated-total,
        total-duplicates: updated-duplicates,
        recognition-score: updated-score,
        highest-sequence: updated-highest,
        joined-at: joined-time,
        is-active: true,
        last-updated: update-time
      }
    )
    
    ;; Track new collectors
    (if (not (get is-active collection-data))
      (var-set total-collectors (+ (var-get total-collectors) u1))
      true
    )
    
    ;; Update largest collection
    (if (> updated-total (var-get largest-collection))
      (begin
        (var-set largest-collection updated-total)
        (var-set top-collector collector)
      )
      false
    )
    
    (ok updated-score)
  )
)

;; Calculate pattern recognition score
(define-private (calculate-pattern-score
  (filename (string-ascii 128))
  (sequence-number uint)
  (is-duplicate bool)
)
  (let
    (
      (base-score base-recognition-score)
      (duplicate-bonus (if is-duplicate sequential-bonus u0))
      (sequence-bonus (if (> sequence-number u10)
        (* (/ sequence-number u10) high-count-multiplier)
        u0
      ))
      (pattern-bonus (if (has-common-pattern filename)
        pattern-match-bonus
        u0
      ))
    )
    (+ base-score duplicate-bonus sequence-bonus pattern-bonus)
  )
)

;; Check if filename has common screenshot patterns
(define-private (has-common-pattern (filename (string-ascii 128)))
  (or
    (is-some (index-of? filename "S"))
    (or
      (is-some (index-of? filename "i"))
      (or
        (is-some (index-of? filename "I"))
        (is-some (index-of? filename "_"))
      )
    )
  )
)

;; Extract pattern hash from filename
(define-private (extract-pattern-hash (filename (string-ascii 128)))
  (sha256 (unwrap-panic (to-consensus-buff? filename)))
)

;; Update recognition leaderboard
(define-private (update-recognition-leaderboard (collector principal))
  (let
    (
      (collection-data (unwrap! (map-get? collections { collector: collector }) err-not-found))
      (collector-score (get recognition-score collection-data))
      (collection-size (get total-screenshots collection-data))
    )
    ;; Update top position if qualified
    (let
      (
        (current-top (map-get? recognition-leaderboard { rank: u1 }))
      )
      (if (or
        (is-none current-top)
        (>= collector-score (get score (unwrap-panic current-top)))
      )
        (begin
          (map-set recognition-leaderboard
            { rank: u1 }
            {
              collector: collector,
              score: collector-score,
              collection-size: collection-size
            }
          )
          (ok true)
        )
        (ok false)
      )
    )
  )
)

;; Create a duplicate cluster
(define-public (create-cluster (base-screenshot-id uint) (member-ids (list 10 uint)))
  (let
    (
      (caller tx-sender)
      (cluster-id (+ (var-get total-duplicates-detected) u1))
    )
    ;; Verify base screenshot exists
    (asserts! (is-some (map-get? screenshots { screenshot-id: base-screenshot-id })) err-not-found)
    
    ;; Store cluster
    (map-set duplicate-clusters
      { cluster-id: cluster-id }
      {
        base-screenshot-id: base-screenshot-id,
        member-count: (len member-ids),
        creator: caller,
        created-at: stacks-block-height
      }
    )
    
    (ok cluster-id)
  )
)

;; Admin function to reset collection (owner only)
(define-public (reset-collection (collector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete collections { collector: collector })
    (ok true)
  )
)

;; read only functions

;; Get screenshot details by ID
(define-read-only (get-screenshot (screenshot-id uint))
  (map-get? screenshots { screenshot-id: screenshot-id })
)

;; Get collection details for a user
(define-read-only (get-collection (collector principal))
  (map-get? collections { collector: collector })
)

;; Get pattern information
(define-read-only (get-pattern-info (filename (string-ascii 128)))
  (let
    (
      (pattern-hash (extract-pattern-hash filename))
    )
    (map-get? screenshot-patterns { pattern-hash: pattern-hash })
  )
)

;; Get duplicate cluster details
(define-read-only (get-cluster (cluster-id uint))
  (map-get? duplicate-clusters { cluster-id: cluster-id })
)

;; Get total screenshots registered
(define-read-only (get-total-screenshots)
  (ok (var-get total-screenshots))
)

;; Get total collectors
(define-read-only (get-total-collectors)
  (ok (var-get total-collectors))
)

;; Get total duplicates detected
(define-read-only (get-total-duplicates)
  (ok (var-get total-duplicates-detected))
)

;; Get top collector
(define-read-only (get-top-collector)
  (ok {
    collector: (var-get top-collector),
    collection-size: (var-get largest-collection)
  })
)

;; Get leaderboard entry by rank
(define-read-only (get-leaderboard-entry (rank uint))
  (map-get? recognition-leaderboard { rank: rank })
)

;; Get contract statistics
(define-read-only (get-stats)
  (ok {
    total-screenshots: (var-get total-screenshots),
    total-collectors: (var-get total-collectors),
    total-duplicates: (var-get total-duplicates-detected),
    largest-collection: (var-get largest-collection),
    top-collector: (var-get top-collector)
  })
)

;; Check if screenshot is a duplicate
(define-read-only (is-screenshot-duplicate (screenshot-id uint))
  (match (map-get? screenshots { screenshot-id: screenshot-id })
    screenshot-data (ok (get is-duplicate screenshot-data))
    (err err-not-found)
  )
)

