;; title: free-trial-amnesia-scheduler
;; version: 1.0.0
;; summary: Predicts the exact day you'll forget to unsubscribe from free trials
;; description: A smart contract that tracks subscriptions, calculates amnesia risk scores,
;;              and predicts when users will forget to cancel their free trials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Days in a typical free trial period
(define-constant default-trial-days u30)
(define-constant days-per-month u30)
(define-constant max-risk-score u100)

;; Data Variables
(define-data-var total-subscriptions uint u0)
(define-data-var total-forgotten uint u0)
(define-data-var global-amnesia-rate uint u75) ;; 75% forget to cancel

;; Data Maps
(define-map subscriptions
  { user: principal, subscription-id: uint }
  {
    service-name: (string-ascii 64),
    start-date: uint,
    trial-days: uint,
    cost-per-month: uint,
    reminder-enabled: bool,
    reminder-days-before: uint,
    status: (string-ascii 20),
    risk-score: uint,
    predicted-amnesia-date: uint,
    notification-count: uint
  }
)

(define-map user-subscription-count
  { user: principal }
  { count: uint }
)

(define-map subscription-history
  { user: principal, history-id: uint }
  {
    subscription-id: uint,
    event-type: (string-ascii 32),
    event-date: uint,
    details: (string-ascii 128)
  }
)

;; Private Functions
(define-private (calculate-amnesia-date (start-date uint) (trial-days uint) (notification-count uint))
  (let
    (
      (base-end-date (+ start-date trial-days))
      (notification-factor (if (> notification-count u10) u2 u1))
    )
    (- base-end-date notification-factor)
  )
)

(define-private (calculate-risk-score (trial-days uint) (cost uint) (notification-count uint))
  (let
    (
      (time-factor (if (> trial-days u14) u20 u40))
      (cost-factor (if (> cost u1000) u30 u20))
      (notification-factor (if (< notification-count u3) u25 u10))
      (base-risk (+ time-factor (+ cost-factor notification-factor)))
    )
    (if (> base-risk max-risk-score)
      max-risk-score
      base-risk
    )
  )
)

(define-private (get-user-sub-count (user principal))
  (default-to u0
    (get count (map-get? user-subscription-count { user: user }))
  )
)

;; Public Functions
(define-public (register-subscription
    (service-name (string-ascii 64))
    (start-date uint)
    (trial-days uint)
    (cost-per-month uint)
    (reminder-days-before uint)
  )
  (let
    (
      (user tx-sender)
      (current-count (get-user-sub-count user))
      (subscription-id (+ current-count u1))
      (risk (calculate-risk-score trial-days cost-per-month u0))
      (amnesia-date (calculate-amnesia-date start-date trial-days u0))
    )
    (asserts! (> trial-days u0) err-invalid-input)
    (asserts! (> cost-per-month u0) err-invalid-input)
    (asserts!
      (is-none (map-get? subscriptions { user: user, subscription-id: subscription-id }))
      err-already-exists
    )
    
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      {
        service-name: service-name,
        start-date: start-date,
        trial-days: trial-days,
        cost-per-month: cost-per-month,
        reminder-enabled: true,
        reminder-days-before: reminder-days-before,
        status: "active",
        risk-score: risk,
        predicted-amnesia-date: amnesia-date,
        notification-count: u0
      }
    )
    
    (map-set user-subscription-count
      { user: user }
      { count: subscription-id }
    )
    
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))
    (ok subscription-id)
  )
)

(define-public (update-reminder
    (subscription-id uint)
    (enabled bool)
    (days-before uint)
  )
  (let
    (
      (user tx-sender)
      (subscription (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found))
    )
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription {
        reminder-enabled: enabled,
        reminder-days-before: days-before
      })
    )
    (ok true)
  )
)

(define-public (increment-notification-count (subscription-id uint))
  (let
    (
      (user tx-sender)
      (subscription (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found))
      (new-count (+ (get notification-count subscription) u1))
      (new-risk (calculate-risk-score
        (get trial-days subscription)
        (get cost-per-month subscription)
        new-count
      ))
      (new-amnesia-date (calculate-amnesia-date
        (get start-date subscription)
        (get trial-days subscription)
        new-count
      ))
    )
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription {
        notification-count: new-count,
        risk-score: new-risk,
        predicted-amnesia-date: new-amnesia-date
      })
    )
    (ok new-count)
  )
)

(define-public (cancel-subscription (subscription-id uint))
  (let
    (
      (user tx-sender)
      (subscription (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found))
    )
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription { status: "cancelled" })
    )
    (ok true)
  )
)

(define-public (mark-as-forgotten (subscription-id uint))
  (let
    (
      (user tx-sender)
      (subscription (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found))
    )
    (map-set subscriptions
      { user: user, subscription-id: subscription-id }
      (merge subscription { status: "forgotten" })
    )
    (var-set total-forgotten (+ (var-get total-forgotten) u1))
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-subscription (user principal) (subscription-id uint))
  (ok (map-get? subscriptions { user: user, subscription-id: subscription-id }))
)

(define-read-only (get-subscription-status (user principal) (subscription-id uint))
  (ok (get status (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found)))
)

(define-read-only (predict-amnesia-date (user principal) (subscription-id uint))
  (ok (get predicted-amnesia-date (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found)))
)

(define-read-only (calculate-risk-score-external (user principal) (subscription-id uint))
  (ok (get risk-score (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found)))
)

(define-read-only (get-user-subscription-count (user principal))
  (ok (get-user-sub-count user))
)

(define-read-only (get-total-subscriptions)
  (ok (var-get total-subscriptions))
)

(define-read-only (get-total-forgotten)
  (ok (var-get total-forgotten))
)

(define-read-only (get-global-amnesia-rate)
  (ok (var-get global-amnesia-rate))
)

(define-read-only (get-cost-projection (user principal) (subscription-id uint) (months uint))
  (let
    (
      (subscription (unwrap! (map-get? subscriptions { user: user, subscription-id: subscription-id }) err-not-found))
      (monthly-cost (get cost-per-month subscription))
    )
    (ok (* monthly-cost months))
  )
)

