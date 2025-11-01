;; title: decision-extractor
;; version: 1.0.0
;; summary: Detects and outputs the only sentence that mattered
;; description: Processes meeting content to identify key decisions, action items, and critical outcomes.
;; Stores verified decisions on-chain for immutable record-keeping and accountability.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-meeting (err u201))
(define-constant err-invalid-content (err u202))
(define-constant err-meeting-not-found (err u203))
(define-constant err-decision-not-found (err u204))
(define-constant err-already-submitted (err u205))
(define-constant err-not-finalized (err u206))
(define-constant err-already-finalized (err u207))
(define-constant max-content-length u500)
(define-constant max-decision-length u200)

;; data vars
(define-data-var meeting-content-counter uint u0)
(define-data-var decision-counter uint u0)
(define-data-var total-decisions-extracted uint u0)

;; data maps
(define-map meeting-contents
  uint
  {
    meeting-id: uint,
    submitter: principal,
    content-hash: (buff 32),
    timestamp: uint,
    is-processed: bool,
    decision-count: uint
  }
)

(define-map decisions
  uint
  {
    content-id: uint,
    decision-text: (string-utf8 200),
    importance-score: uint,
    decision-type: (string-ascii 20),
    extracted-by: principal,
    timestamp: uint,
    is-verified: bool,
    verification-count: uint
  }
)

(define-map decision-metadata
  uint
  {
    keywords: (list 5 (string-ascii 30)),
    participants: (list 10 principal),
    related-decisions: (list 3 uint),
    action-required: bool
  }
)

(define-map content-submissions
  { meeting-id: uint, submitter: principal }
  {
    submission-count: uint,
    last-submission: uint,
    total-decisions: uint
  }
)

(define-map decision-verifications
  { decision-id: uint, verifier: principal }
  {
    verified: bool,
    timestamp: uint
  }
)

;; public functions

;; Submit meeting content for analysis
(define-public (submit-meeting-content (meeting-id uint) (content-hash (buff 32)))
  (let
    (
      (content-id (+ (var-get meeting-content-counter) u1))
      (submission (default-to
        { submission-count: u0, last-submission: u0, total-decisions: u0 }
        (map-get? content-submissions { meeting-id: meeting-id, submitter: tx-sender })
      ))
    )
    (map-set meeting-contents content-id
      {
        meeting-id: meeting-id,
        submitter: tx-sender,
        content-hash: content-hash,
        timestamp: stacks-block-height,
        is-processed: false,
        decision-count: u0
      }
    )
    (map-set content-submissions
      { meeting-id: meeting-id, submitter: tx-sender }
      {
        submission-count: (+ (get submission-count submission) u1),
        last-submission: stacks-block-height,
        total-decisions: (get total-decisions submission)
      }
    )
    (var-set meeting-content-counter content-id)
    (ok content-id)
  )
)

;; Extract and record a key decision
(define-public (extract-decision 
    (content-id uint) 
    (decision-text (string-utf8 200))
    (importance-score uint)
    (decision-type (string-ascii 20))
  )
  (let
    (
      (decision-id (+ (var-get decision-counter) u1))
      (content (unwrap! (map-get? meeting-contents content-id) err-meeting-not-found))
    )
    (asserts! (> importance-score u0) err-invalid-content)
    (map-set decisions decision-id
      {
        content-id: content-id,
        decision-text: decision-text,
        importance-score: importance-score,
        decision-type: decision-type,
        extracted-by: tx-sender,
        timestamp: stacks-block-height,
        is-verified: false,
        verification-count: u0
      }
    )
    (map-set meeting-contents content-id
      (merge content { decision-count: (+ (get decision-count content) u1) })
    )
    (var-set decision-counter decision-id)
    (var-set total-decisions-extracted (+ (var-get total-decisions-extracted) u1))
    (ok decision-id)
  )
)

;; Add metadata to a decision
(define-public (add-decision-metadata
    (decision-id uint)
    (keywords (list 5 (string-ascii 30)))
    (participants (list 10 principal))
    (action-required bool)
  )
  (let
    (
      (decision (unwrap! (map-get? decisions decision-id) err-decision-not-found))
    )
    (map-set decision-metadata decision-id
      {
        keywords: keywords,
        participants: participants,
        related-decisions: (list),
        action-required: action-required
      }
    )
    (ok true)
  )
)

;; Verify a decision
(define-public (verify-decision (decision-id uint))
  (let
    (
      (decision (unwrap! (map-get? decisions decision-id) err-decision-not-found))
    )
    (map-set decision-verifications
      { decision-id: decision-id, verifier: tx-sender }
      {
        verified: true,
        timestamp: stacks-block-height
      }
    )
    (map-set decisions decision-id
      (merge decision { 
        verification-count: (+ (get verification-count decision) u1),
        is-verified: (>= (+ (get verification-count decision) u1) u3)
      })
    )
    (ok true)
  )
)

;; Mark content as processed
(define-public (finalize-content-processing (content-id uint))
  (let
    (
      (content (unwrap! (map-get? meeting-contents content-id) err-meeting-not-found))
    )
    (asserts! (is-eq tx-sender (get submitter content)) err-owner-only)
    (asserts! (not (get is-processed content)) err-already-finalized)
    (map-set meeting-contents content-id
      (merge content { is-processed: true })
    )
    (ok true)
  )
)

;; Update decision importance score
(define-public (update-importance-score (decision-id uint) (new-score uint))
  (let
    (
      (decision (unwrap! (map-get? decisions decision-id) err-decision-not-found))
    )
    (asserts! (is-eq tx-sender (get extracted-by decision)) err-owner-only)
    (asserts! (> new-score u0) err-invalid-content)
    (map-set decisions decision-id
      (merge decision { importance-score: new-score })
    )
    (ok true)
  )
)

;; read only functions

;; Get meeting content details
(define-read-only (get-meeting-content (content-id uint))
  (ok (map-get? meeting-contents content-id))
)

;; Get decision details
(define-read-only (get-decision (decision-id uint))
  (ok (map-get? decisions decision-id))
)

;; Get decision metadata
(define-read-only (get-decision-metadata (decision-id uint))
  (ok (map-get? decision-metadata decision-id))
)

;; Get submission stats for a user
(define-read-only (get-submission-stats (meeting-id uint) (submitter principal))
  (ok (map-get? content-submissions { meeting-id: meeting-id, submitter: submitter }))
)

;; Check if decision is verified
(define-read-only (is-decision-verified (decision-id uint))
  (match (map-get? decisions decision-id)
    decision (ok (get is-verified decision))
    (ok false)
  )
)

;; Get verification status for a specific verifier
(define-read-only (get-verification-status (decision-id uint) (verifier principal))
  (ok (map-get? decision-verifications { decision-id: decision-id, verifier: verifier }))
)

;; Get total counts
(define-read-only (get-statistics)
  (ok {
    total-contents: (var-get meeting-content-counter),
    total-decisions: (var-get decision-counter),
    total-decisions-extracted: (var-get total-decisions-extracted)
  })
)

;; Get content counter
(define-read-only (get-content-counter)
  (ok (var-get meeting-content-counter))
)

;; Get decision counter
(define-read-only (get-decision-counter)
  (ok (var-get decision-counter))
)

;; Check if content is processed
(define-read-only (is-content-processed (content-id uint))
  (match (map-get? meeting-contents content-id)
    content (ok (get is-processed content))
    (ok false)
  )
)
