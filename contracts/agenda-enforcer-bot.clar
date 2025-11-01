;; title: agenda-enforcer-bot
;; version: 1.0.0
;; summary: Auto-mutes tangents after 90 seconds
;; description: Manages real-time meeting flow control, tracking speaker time allocations,
;; detecting topic deviations, and enforcing time-based constraints to keep meetings on track.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-meeting (err u101))
(define-constant err-invalid-speaker (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-meeting-not-found (err u104))
(define-constant err-already-muted (err u105))
(define-constant err-not-active (err u106))
(define-constant tangent-threshold u90) ;; 90 seconds threshold

;; data vars
(define-data-var meeting-counter uint u0)
(define-data-var total-meetings-enforced uint u0)
(define-data-var total-mutes-applied uint u0)

;; data maps
(define-map meetings
  uint
  {
    organizer: principal,
    title: (string-ascii 100),
    start-time: uint,
    is-active: bool,
    total-speakers: uint,
    mutes-count: uint
  }
)

(define-map speaker-sessions
  { meeting-id: uint, speaker: principal }
  {
    total-time: uint,
    tangent-count: uint,
    is-muted: bool,
    last-activity: uint,
    warnings: uint
  }
)

(define-map topic-tracking
  { meeting-id: uint, topic-id: uint }
  {
    topic-name: (string-ascii 50),
    allocated-time: uint,
    elapsed-time: uint,
    is-tangent: bool
  }
)

(define-map mute-records
  { meeting-id: uint, speaker: principal, timestamp: uint }
  {
    reason: (string-ascii 100),
    duration: uint,
    enforced-by: principal
  }
)

;; public functions

;; Create a new meeting session
(define-public (create-meeting (title (string-ascii 100)))
  (let
    (
      (meeting-id (+ (var-get meeting-counter) u1))
      (current-time stacks-block-height)
    )
    (map-set meetings meeting-id
      {
        organizer: tx-sender,
        title: title,
        start-time: current-time,
        is-active: true,
        total-speakers: u0,
        mutes-count: u0
      }
    )
    (var-set meeting-counter meeting-id)
    (ok meeting-id)
  )
)

;; Track speaker time in a meeting
(define-public (track-speaker-time (meeting-id uint) (speaker principal) (duration uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) err-meeting-not-found))
      (session (default-to
        { total-time: u0, tangent-count: u0, is-muted: false, last-activity: u0, warnings: u0 }
        (map-get? speaker-sessions { meeting-id: meeting-id, speaker: speaker })
      ))
    )
    (asserts! (get is-active meeting) err-not-active)
    (asserts! (> duration u0) err-invalid-duration)
    (map-set speaker-sessions
      { meeting-id: meeting-id, speaker: speaker }
      {
        total-time: (+ (get total-time session) duration),
        tangent-count: (get tangent-count session),
        is-muted: (get is-muted session),
        last-activity: stacks-block-height,
        warnings: (get warnings session)
      }
    )
    (ok true)
  )
)

;; Detect if topic discussion is a tangent
(define-public (detect-tangent (meeting-id uint) (topic-id uint) (elapsed-time uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) err-meeting-not-found))
      (is-tangent (>= elapsed-time tangent-threshold))
    )
    (asserts! (get is-active meeting) err-not-active)
    (map-set topic-tracking
      { meeting-id: meeting-id, topic-id: topic-id }
      {
        topic-name: "detected-topic",
        allocated-time: tangent-threshold,
        elapsed-time: elapsed-time,
        is-tangent: is-tangent
      }
    )
    (ok is-tangent)
  )
)

;; Enforce mute on a speaker who has gone on a tangent
(define-public (enforce-mute (meeting-id uint) (speaker principal) (reason (string-ascii 100)))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) err-meeting-not-found))
      (session (unwrap! (map-get? speaker-sessions { meeting-id: meeting-id, speaker: speaker }) err-invalid-speaker))
    )
    (asserts! (get is-active meeting) err-not-active)
    (asserts! (not (get is-muted session)) err-already-muted)
    
    ;; Update speaker session
    (map-set speaker-sessions
      { meeting-id: meeting-id, speaker: speaker }
      (merge session { is-muted: true, tangent-count: (+ (get tangent-count session) u1) })
    )
    
    ;; Record the mute action
    (map-set mute-records
      { meeting-id: meeting-id, speaker: speaker, timestamp: stacks-block-height }
      {
        reason: reason,
        duration: tangent-threshold,
        enforced-by: tx-sender
      }
    )
    
    ;; Update meeting mutes count
    (map-set meetings meeting-id
      (merge meeting { mutes-count: (+ (get mutes-count meeting) u1) })
    )
    
    (var-set total-mutes-applied (+ (var-get total-mutes-applied) u1))
    (ok true)
  )
)

;; Unmute a speaker
(define-public (unmute-speaker (meeting-id uint) (speaker principal))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) err-meeting-not-found))
      (session (unwrap! (map-get? speaker-sessions { meeting-id: meeting-id, speaker: speaker }) err-invalid-speaker))
    )
    (asserts! (or (is-eq tx-sender (get organizer meeting)) (is-eq tx-sender contract-owner)) err-owner-only)
    (map-set speaker-sessions
      { meeting-id: meeting-id, speaker: speaker }
      (merge session { is-muted: false })
    )
    (ok true)
  )
)

;; End a meeting
(define-public (end-meeting (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings meeting-id) err-meeting-not-found))
    )
    (asserts! (or (is-eq tx-sender (get organizer meeting)) (is-eq tx-sender contract-owner)) err-owner-only)
    (asserts! (get is-active meeting) err-not-active)
    (map-set meetings meeting-id
      (merge meeting { is-active: false })
    )
    (var-set total-meetings-enforced (+ (var-get total-meetings-enforced) u1))
    (ok true)
  )
)

;; read only functions

;; Get meeting details
(define-read-only (get-meeting (meeting-id uint))
  (ok (map-get? meetings meeting-id))
)

;; Get speaker session data
(define-read-only (get-speaker-session (meeting-id uint) (speaker principal))
  (ok (map-get? speaker-sessions { meeting-id: meeting-id, speaker: speaker }))
)

;; Check if speaker is muted
(define-read-only (is-speaker-muted (meeting-id uint) (speaker principal))
  (match (map-get? speaker-sessions { meeting-id: meeting-id, speaker: speaker })
    session (ok (get is-muted session))
    (ok false)
  )
)

;; Get topic tracking info
(define-read-only (get-topic-info (meeting-id uint) (topic-id uint))
  (ok (map-get? topic-tracking { meeting-id: meeting-id, topic-id: topic-id }))
)

;; Get mute record
(define-read-only (get-mute-record (meeting-id uint) (speaker principal) (timestamp uint))
  (ok (map-get? mute-records { meeting-id: meeting-id, speaker: speaker, timestamp: timestamp }))
)

;; Get total statistics
(define-read-only (get-statistics)
  (ok {
    total-meetings: (var-get meeting-counter),
    total-meetings-enforced: (var-get total-meetings-enforced),
    total-mutes-applied: (var-get total-mutes-applied)
  })
)

;; Get meeting counter
(define-read-only (get-meeting-counter)
  (ok (var-get meeting-counter))
)
