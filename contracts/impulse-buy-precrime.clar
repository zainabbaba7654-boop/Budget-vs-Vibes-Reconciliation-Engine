;; impulse-buy-precrime.clar
;; Flags items described as 'little treat' three times in a row
;; A preventive system that identifies patterns of impulse buying behavior

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-invalid-description (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-unauthorized (err u105))

;; Pattern detection thresholds
(define-constant little-treat-threshold u3)
(define-constant impulse-amount-threshold u5000000) ;; 50 STX in microSTX
(define-constant alert-cooldown-blocks u144) ;; ~24 hours

;; Data variables
(define-data-var total-purchases uint u0)
(define-data-var total-alerts-triggered uint u0)
(define-data-var contract-active bool true)

;; Data maps
(define-map purchases
  { user: principal, purchase-id: uint }
  {
    description: (string-ascii 256),
    amount: uint,
    block-height: uint,
    is-flagged: bool,
    timestamp: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-purchases: uint,
    little-treat-count: uint,
    consecutive-treats: uint,
    last-purchase-block: uint,
    total-spent: uint,
    alert-count: uint,
    last-alert-block: uint
  }
)

(define-map user-alerts
  { user: principal, alert-id: uint }
  {
    triggered-at: uint,
    purchase-ids: (list 10 uint),
    severity: (string-ascii 20),
    acknowledged: bool
  }
)

;; Private functions
(define-private (is-little-treat (description (string-ascii 256)))
  (or
    (is-eq description "little treat")
    (is-eq description "just a little treat")
    (is-eq description "treating myself")
    (is-eq description "small treat")
  )
)

(define-private (get-user-stats-or-default (user principal))
  (default-to
    {
      total-purchases: u0,
      little-treat-count: u0,
      consecutive-treats: u0,
      last-purchase-block: u0,
      total-spent: u0,
      alert-count: u0,
      last-alert-block: u0
    }
    (map-get? user-stats { user: user })
  )
)

(define-private (should-trigger-alert (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (consecutive (get consecutive-treats stats))
    )
    (>= consecutive little-treat-threshold)
  )
)

(define-private (calculate-severity (consecutive-count uint) (total-amount uint))
  (if (>= consecutive-count u5)
    "critical"
    (if (>= total-amount impulse-amount-threshold)
      "high"
      "medium"
    )
  )
)

;; Read-only functions
(define-read-only (get-purchase (user principal) (purchase-id uint))
  (map-get? purchases { user: user, purchase-id: purchase-id })
)

(define-read-only (get-user-statistics (user principal))
  (ok (get-user-stats-or-default user))
)

(define-read-only (get-purchase-count (user principal))
  (ok (get total-purchases (get-user-stats-or-default user)))
)

(define-read-only (get-consecutive-treats (user principal))
  (ok (get consecutive-treats (get-user-stats-or-default user)))
)

(define-read-only (get-alert (user principal) (alert-id uint))
  (map-get? user-alerts { user: user, alert-id: alert-id })
)

(define-read-only (get-alert-status (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
    )
    (ok {
      has-active-alert: (should-trigger-alert user),
      total-alerts: (get alert-count stats),
      last-alert-block: (get last-alert-block stats)
    })
  )
)

(define-read-only (check-pattern (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (consecutive (get consecutive-treats stats))
    )
    (ok {
      pattern-detected: (>= consecutive little-treat-threshold),
      consecutive-count: consecutive,
      threshold: little-treat-threshold
    })
  )
)

(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

(define-read-only (get-total-purchases)
  (ok (var-get total-purchases))
)

(define-read-only (get-total-alerts)
  (ok (var-get total-alerts-triggered))
)

;; Public functions
(define-public (track-purchase (description (string-ascii 256)) (amount uint))
  (let
    (
      (user tx-sender)
      (stats (get-user-stats-or-default user))
      (purchase-id (get total-purchases stats))
      (is-treat (is-little-treat description))
      (new-consecutive (if is-treat (+ (get consecutive-treats stats) u1) u0))
      (new-treat-count (if is-treat (+ (get little-treat-count stats) u1) (get little-treat-count stats)))
    )
    ;; Validate inputs
    (asserts! (var-get contract-active) (err u106))
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> (len description) u0) err-invalid-description)

    ;; Store purchase
    (map-set purchases
      { user: user, purchase-id: purchase-id }
      {
        description: description,
        amount: amount,
        block-height: stacks-block-height,
        is-flagged: is-treat,
        timestamp: stacks-block-height
      }
    )

    ;; Update user stats
    (map-set user-stats
      { user: user }
      {
        total-purchases: (+ purchase-id u1),
        little-treat-count: new-treat-count,
        consecutive-treats: new-consecutive,
        last-purchase-block: stacks-block-height,
        total-spent: (+ (get total-spent stats) amount),
        alert-count: (get alert-count stats),
        last-alert-block: (get last-alert-block stats)
      }
    )

    ;; Update global counter
    (var-set total-purchases (+ (var-get total-purchases) u1))

    ;; Trigger alert if threshold reached
    (if (should-trigger-alert user)
      (begin
        (unwrap! (trigger-alert user) (ok purchase-id))
        (ok purchase-id)
      )
      (ok purchase-id)
    )
  )
)

(define-public (trigger-alert (user principal))
  (let
    (
      (stats (get-user-stats-or-default user))
      (alert-id (get alert-count stats))
      (severity (calculate-severity (get consecutive-treats stats) (get total-spent stats)))
    )
    ;; Store alert
    (map-set user-alerts
      { user: user, alert-id: alert-id }
      {
        triggered-at: stacks-block-height,
        purchase-ids: (list),
        severity: severity,
        acknowledged: false
      }
    )

    ;; Update user stats
    (map-set user-stats
      { user: user }
      {
        total-purchases: (get total-purchases stats),
        little-treat-count: (get little-treat-count stats),
        consecutive-treats: u0,
        last-purchase-block: (get last-purchase-block stats),
        total-spent: (get total-spent stats),
        alert-count: (+ alert-id u1),
        last-alert-block: stacks-block-height
      }
    )

    ;; Update global alert counter
    (var-set total-alerts-triggered (+ (var-get total-alerts-triggered) u1))

    (ok alert-id)
  )
)

(define-public (acknowledge-alert (alert-id uint))
  (let
    (
      (user tx-sender)
      (alert (unwrap! (map-get? user-alerts { user: user, alert-id: alert-id }) err-not-found))
    )
    (asserts! (not (get acknowledged alert)) (err u107))

    (map-set user-alerts
      { user: user, alert-id: alert-id }
      (merge alert { acknowledged: true })
    )

    (ok true)
  )
)

(define-public (reset-user-stats)
  (let
    (
      (user tx-sender)
    )
    (map-set user-stats
      { user: user }
      {
        total-purchases: u0,
        little-treat-count: u0,
        consecutive-treats: u0,
        last-purchase-block: u0,
        total-spent: u0,
        alert-count: u0,
        last-alert-block: u0
      }
    )
    (ok true)
  )
)

(define-public (toggle-contract (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active active)
    (ok active)
  )
)
