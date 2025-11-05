;; subscription-amnesia-auditor.clar
;; Finds trials you married by accident
;; Monitors and tracks subscription services, especially free trial conversions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-status (err u205))

;; Subscription status codes
(define-constant status-trial "trial")
(define-constant status-active "active")
(define-constant status-cancelled "cancelled")
(define-constant status-expired "expired")

;; Thresholds and limits
(define-constant trial-warning-blocks u1008) ;; ~7 days
(define-constant max-cost-threshold u10000000) ;; 100 STX in microSTX
(define-constant high-cost-threshold u5000000) ;; 50 STX in microSTX

;; Data variables
(define-data-var total-subscriptions uint u0)
(define-data-var total-trials-converted uint u0)
(define-data-var total-revenue-tracked uint u0)
(define-data-var contract-enabled bool true)

;; Data maps
(define-map subscriptions
  { user: principal, subscription-id: uint }
  {
    service-name: (string-ascii 128),
    cost-per-period: uint,
    billing-cycle: uint,
    status: (string-ascii 20),
    trial-start-block: uint,
    trial-end-block: uint,
    conversion-block: uint,
    cancellation-block: uint,
    auto-renew: bool,
    total-paid: uint,
    payment-count: uint
  }
)

(define-map user-subscription-data
  { user: principal }
  {
    total-subscriptions: uint,
    active-count: uint,
    trial-count: uint,
    cancelled-count: uint,
    total-monthly-cost: uint,
    total-spent: uint,
    forgotten-trials: uint,
    last-activity-block: uint
  }
)

(define-map subscription-reminders
  { user: principal, reminder-id: uint }
  {
    subscription-id: uint,
    reminder-type: (string-ascii 50),
    scheduled-block: uint,
    sent: bool,
    acknowledged: bool
  }
)

(define-map subscription-notes
  { user: principal, subscription-id: uint, note-id: uint }
  {
    content: (string-ascii 256),
    created-at: uint
  }
)

;; Private functions
(define-private (get-user-data-or-default (user principal))
  (default-to
    {
      total-subscriptions: u0,
      active-count: u0,
      trial-count: u0,
      cancelled-count: u0,
      total-monthly-cost: u0,
      total-spent: u0,
      forgotten-trials: u0,
      last-activity-block: u0
    }
    (map-get? user-subscription-data { user: user })
  )
)

(define-private (is-trial-ending-soon (trial-end-block uint))
  (and
    (> trial-end-block stacks-block-height)
    (<= (- trial-end-block stacks-block-height) trial-warning-blocks)
  )
)

(define-private (calculate-health-score (user principal))
  (let
    (
      (data (get-user-data-or-default user))
      (monthly-cost (get total-monthly-cost data))
      (forgotten (get forgotten-trials data))
    )
    (if (>= monthly-cost max-cost-threshold)
      u25
      (if (> forgotten u0)
        u50
        (if (>= monthly-cost high-cost-threshold)
          u75
          u100
        )
      )
    )
  )
)

(define-private (is-valid-status (status (string-ascii 20)))
  (or
    (is-eq status status-trial)
    (is-eq status status-active)
    (is-eq status status-cancelled)
    (is-eq status status-expired)
  )
)

;; Read-only functions
(define-read-only (get-subscription (user principal) (subscription-id uint))
  (map-get? subscriptions { user: user, subscription-id: subscription-id })
)

(define-read-only (get-user-data (user principal))
  (ok (get-user-data-or-default user))
)

(define-read-only (get-subscription-status (user principal) (subscription-id uint))
  (ok (get status (unwrap! (get-subscription user subscription-id) err-not-found)))
)

(define-read-only (calculate-total-cost (user principal))
  (let
    (
      (data (get-user-data-or-default user))
    )
    (ok {
      monthly-cost: (get total-monthly-cost data),
      annual-cost: (* (get total-monthly-cost data) u12),
      total-spent: (get total-spent data)
    })
  )
)

(define-read-only (get-health-score (user principal))
  (ok (calculate-health-score user))
)

(define-read-only (get-active-subscriptions-count (user principal))
  (ok (get active-count (get-user-data-or-default user)))
)

(define-read-only (get-trial-subscriptions-count (user principal))
  (ok (get trial-count (get-user-data-or-default user)))
)

(define-read-only (check-trial-ending (user principal) (subscription-id uint))
  (let
    (
      (subscription (unwrap! (get-subscription user subscription-id) err-not-found))
      (trial-end (get trial-end-block subscription))
    )
    (ok {
      is-ending-soon: (is-trial-ending-soon trial-end),
      blocks-remaining: (if (> trial-end stacks-block-height) (- trial-end stacks-block-height) u0),
      trial-end-block: trial-end
    })
  )
)

(define-read-only (get-reminder (user principal) (reminder-id uint))
  (map-get? subscription-reminders { user: user, reminder-id: reminder-id })
)

(define-read-only (get-contract-stats)
  (ok {
    total-subscriptions: (var-get total-subscriptions),
    trials-converted: (var-get total-trials-converted),
    revenue-tracked: (var-get total-revenue-tracked),
    contract-enabled: (var-get contract-enabled)
  })
)

;; Public functions
(define-public (register-trial 
    (service-name (string-ascii 128))
    (cost-per-period uint)
    (billing-cycle uint)
    (trial-duration-blocks uint)
  )
  (let
    (
      (user tx-sender)
      (user-data (get-user-data-or-default user))
      (subscription-id (get total-subscriptions user-data))
      (trial-end (+ stacks-block-height trial-duration-blocks))
    )
    ;; Validate inputs
    (asserts! (var-get contract-enabled) (err u206))
    (asserts! (> (len service-name) u0) err-invalid-input)
    (asserts! (> cost-per-period u0) err-invalid-input)
    (asserts! (> billing-cycle u0) err-invalid-input)
    (asserts! (> trial-duration-blocks u0) err-invalid-input)

    ;; Create subscription record
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      {
        service-name: service-name,
        cost-per-period: cost-per-period,
        billing-cycle: billing-cycle,
        status: status-trial,
        trial-start-block: stacks-block-height,
        trial-end-block: trial-end,
        conversion-block: u0,
        cancellation-block: u0,
        auto-renew: true,
        total-paid: u0,
        payment-count: u0
      }
    )

    ;; Update user data
    (map-set user-subscription-data
      { user: user }
      {
        total-subscriptions: (+ subscription-id u1),
        active-count: (get active-count user-data),
        trial-count: (+ (get trial-count user-data) u1),
        cancelled-count: (get cancelled-count user-data),
        total-monthly-cost: (get total-monthly-cost user-data),
        total-spent: (get total-spent user-data),
        forgotten-trials: (get forgotten-trials user-data),
        last-activity-block: stacks-block-height
      }
    )

    ;; Update global counter
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))

    (ok subscription-id)
  )
)

(define-public (convert-to-paid (subscription-id uint))
  (let
    (
      (user tx-sender)
      (user-data (get-user-data-or-default user))
      (subscription (unwrap! (get-subscription user subscription-id) err-not-found))
    )
    ;; Validate status
    (asserts! (is-eq (get status subscription) status-trial) err-invalid-status)

    ;; Update subscription
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription {
        status: status-active,
        conversion-block: stacks-block-height
      })
    )

    ;; Check if trial was forgotten (converted after trial end)
    (let
      (
        (was-forgotten (> stacks-block-height (get trial-end-block subscription)))
        (new-forgotten (if was-forgotten (+ (get forgotten-trials user-data) u1) (get forgotten-trials user-data)))
      )
      ;; Update user data
      (map-set user-subscription-data
        { user: user }
        {
          total-subscriptions: (get total-subscriptions user-data),
          active-count: (+ (get active-count user-data) u1),
          trial-count: (- (get trial-count user-data) u1),
          cancelled-count: (get cancelled-count user-data),
          total-monthly-cost: (+ (get total-monthly-cost user-data) (get cost-per-period subscription)),
          total-spent: (get total-spent user-data),
          forgotten-trials: new-forgotten,
          last-activity-block: stacks-block-height
        }
      )
    )

    ;; Update global counter
    (var-set total-trials-converted (+ (var-get total-trials-converted) u1))

    (ok true)
  )
)

(define-public (cancel-subscription (subscription-id uint))
  (let
    (
      (user tx-sender)
      (user-data (get-user-data-or-default user))
      (subscription (unwrap! (get-subscription user subscription-id) err-not-found))
      (current-status (get status subscription))
    )
    ;; Validate status
    (asserts! (or (is-eq current-status status-trial) (is-eq current-status status-active)) err-invalid-status)

    ;; Update subscription
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription {
        status: status-cancelled,
        cancellation-block: stacks-block-height,
        auto-renew: false
      })
    )

    ;; Update user data
    (let
      (
        (was-active (is-eq current-status status-active))
        (was-trial (is-eq current-status status-trial))
      )
      (map-set user-subscription-data
        { user: user }
        {
          total-subscriptions: (get total-subscriptions user-data),
          active-count: (if was-active (- (get active-count user-data) u1) (get active-count user-data)),
          trial-count: (if was-trial (- (get trial-count user-data) u1) (get trial-count user-data)),
          cancelled-count: (+ (get cancelled-count user-data) u1),
          total-monthly-cost: (if was-active (- (get total-monthly-cost user-data) (get cost-per-period subscription)) (get total-monthly-cost user-data)),
          total-spent: (get total-spent user-data),
          forgotten-trials: (get forgotten-trials user-data),
          last-activity-block: stacks-block-height
        }
      )
    )

    (ok true)
  )
)

(define-public (record-payment (subscription-id uint) (amount uint))
  (let
    (
      (user tx-sender)
      (user-data (get-user-data-or-default user))
      (subscription (unwrap! (get-subscription user subscription-id) err-not-found))
    )
    ;; Validate
    (asserts! (is-eq (get status subscription) status-active) err-invalid-status)
    (asserts! (> amount u0) err-invalid-input)

    ;; Update subscription
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription {
        total-paid: (+ (get total-paid subscription) amount),
        payment-count: (+ (get payment-count subscription) u1)
      })
    )

    ;; Update user data
    (map-set user-subscription-data
      { user: user }
      (merge user-data {
        total-spent: (+ (get total-spent user-data) amount),
        last-activity-block: stacks-block-height
      })
    )

    ;; Update global revenue
    (var-set total-revenue-tracked (+ (var-get total-revenue-tracked) amount))

    (ok true)
  )
)

(define-public (toggle-auto-renew (subscription-id uint) (enabled bool))
  (let
    (
      (user tx-sender)
      (subscription (unwrap! (get-subscription user subscription-id) err-not-found))
    )
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription { auto-renew: enabled })
    )
    (ok enabled)
  )
)

(define-public (add-note (subscription-id uint) (note-id uint) (content (string-ascii 256)))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-some (get-subscription user subscription-id)) err-not-found)
    (asserts! (> (len content) u0) err-invalid-input)

    (map-set subscription-notes
      { user: user, subscription-id: subscription-id, note-id: note-id }
      {
        content: content,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)
