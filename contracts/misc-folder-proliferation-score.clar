;; title: misc-folder-proliferation-score
;; version: 1.0.0
;; summary: Tracks and scores the proliferation of miscellaneous folders
;; description: A gamified system that rewards users for their creative folder naming chaos

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-score (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-name (err u104))

;; Scoring weights for different folder patterns
(define-constant score-base u10)
(define-constant score-final-suffix u25)
(define-constant score-copy-suffix u15)
(define-constant score-version-suffix u20)
(define-constant score-nested-bonus u30)
(define-constant score-length-multiplier u5)

;; data vars
(define-data-var total-folders-tracked uint u0)
(define-data-var total-users uint u0)
(define-data-var highest-score uint u0)
(define-data-var leader principal contract-owner)

;; data maps
;; Store folder records with metadata
(define-map folders
  { folder-id: uint }
  {
    owner: principal,
    folder-name: (string-ascii 256),
    score: uint,
    nesting-depth: uint,
    timestamp: uint,
    has-final: bool,
    has-copy: bool,
    has-version: bool
  }
)

;; Track user scores and statistics
(define-map user-scores
  { user: principal }
  {
    total-score: uint,
    folder-count: uint,
    highest-single-score: uint,
    joined-at: uint,
    is-active: bool
  }
)

;; Track folder names to prevent duplicates
(define-map folder-names
  { name-hash: (buff 32) }
  { folder-id: uint, exists: bool }
)

;; Leaderboard entries (top 10 stored)
(define-map leaderboard
  { rank: uint }
  { user: principal, score: uint }
)

;; public functions

;; Register a new folder and calculate its chaos score
(define-public (register-folder (folder-name (string-ascii 256)) (nesting-depth uint))
  (let
    (
      (folder-id (+ (var-get total-folders-tracked) u1))
      (name-hash (sha256 (unwrap-panic (to-consensus-buff? folder-name))))
      (caller tx-sender)
      (current-time stacks-block-height)
    )
    ;; Validate folder name is not empty
    (asserts! (> (len folder-name) u0) err-invalid-name)
    
    ;; Check if folder name already exists
    (asserts! (is-none (map-get? folder-names { name-hash: name-hash })) err-already-exists)
    
    (let
      (
        (has-final (is-some (index-of? folder-name "F")))
        (has-copy (is-some (index-of? folder-name "C")))
        (has-version (is-some (index-of? folder-name "v")))
        (calculated-score (calculate-folder-score folder-name nesting-depth has-final has-copy has-version))
      )
      
      ;; Store folder record
      (map-set folders
        { folder-id: folder-id }
        {
          owner: caller,
          folder-name: folder-name,
          score: calculated-score,
          nesting-depth: nesting-depth,
          timestamp: current-time,
          has-final: has-final,
          has-copy: has-copy,
          has-version: has-version
        }
      )
      
      ;; Store folder name hash
      (map-set folder-names
        { name-hash: name-hash }
        { folder-id: folder-id, exists: true }
      )
      
      ;; Update user scores
      (unwrap! (update-user-score caller calculated-score current-time) err-invalid-score)
      
      ;; Update global tracking
      (var-set total-folders-tracked folder-id)
      
      ;; Check and update leaderboard
      (unwrap! (update-leaderboard-if-needed caller) err-invalid-score)
      
      (ok folder-id)
    )
  )
)

;; Update a user's total score
(define-private (update-user-score (user principal) (new-score uint) (current-height uint))
  (let
    (
      (user-data (default-to
        { total-score: u0, folder-count: u0, highest-single-score: u0, joined-at: u0, is-active: false }
        (map-get? user-scores { user: user })
      ))
      (joined-time (if (is-eq (get joined-at user-data) u0) current-height (get joined-at user-data)))
      (updated-total (+ (get total-score user-data) new-score))
      (updated-count (+ (get folder-count user-data) u1))
      (updated-highest (if (> new-score (get highest-single-score user-data))
        new-score
        (get highest-single-score user-data)
      ))
    )
    
    ;; Update user record
    (map-set user-scores
      { user: user }
      {
        total-score: updated-total,
        folder-count: updated-count,
        highest-single-score: updated-highest,
        joined-at: joined-time,
        is-active: true
      }
    )
    
    ;; Track if this is a new user
    (if (not (get is-active user-data))
      (var-set total-users (+ (var-get total-users) u1))
      true
    )
    
    ;; Update global highest score
    (if (> updated-total (var-get highest-score))
      (begin
        (var-set highest-score updated-total)
        (var-set leader user)
      )
      false
    )
    
    (ok updated-total)
  )
)

;; Calculate score based on folder attributes
(define-private (calculate-folder-score 
  (folder-name (string-ascii 256))
  (nesting-depth uint)
  (has-final bool)
  (has-copy bool)
  (has-version bool)
)
  (let
    (
      (base-score score-base)
      (length-score (* (len folder-name) score-length-multiplier))
      (final-bonus (if has-final score-final-suffix u0))
      (copy-bonus (if has-copy score-copy-suffix u0))
      (version-bonus (if has-version score-version-suffix u0))
      (nesting-bonus (* nesting-depth score-nested-bonus))
    )
    (+ base-score length-score final-bonus copy-bonus version-bonus nesting-bonus)
  )
)

;; Update leaderboard if user qualifies
(define-private (update-leaderboard-if-needed (user principal))
  (let
    (
      (user-data (unwrap! (map-get? user-scores { user: user }) err-not-found))
      (user-score (get total-score user-data))
    )
    ;; Simple leaderboard update - store top user
    (if (>= user-score (var-get highest-score))
      (begin
        (map-set leaderboard
          { rank: u1 }
          { user: user, score: user-score }
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; Admin function to reset user score (owner only)
(define-public (reset-user-score (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete user-scores { user: user })
    (ok true)
  )
)

;; read only functions

;; Get folder details by ID
(define-read-only (get-folder (folder-id uint))
  (map-get? folders { folder-id: folder-id })
)

;; Get user score and statistics
(define-read-only (get-user-score (user principal))
  (map-get? user-scores { user: user })
)

;; Get total number of folders tracked
(define-read-only (get-total-folders)
  (ok (var-get total-folders-tracked))
)

;; Get total number of users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get current leaderboard top entry
(define-read-only (get-leader)
  (ok { leader: (var-get leader), score: (var-get highest-score) })
)

;; Get leaderboard entry by rank
(define-read-only (get-leaderboard-entry (rank uint))
  (map-get? leaderboard { rank: rank })
)

;; Check if folder name exists
(define-read-only (folder-exists (folder-name (string-ascii 256)))
  (let
    (
      (name-hash (sha256 (unwrap-panic (to-consensus-buff? folder-name))))
    )
    (is-some (map-get? folder-names { name-hash: name-hash }))
  )
)

;; Get contract statistics
(define-read-only (get-stats)
  (ok {
    total-folders: (var-get total-folders-tracked),
    total-users: (var-get total-users),
    highest-score: (var-get highest-score),
    leader: (var-get leader)
  })
)

