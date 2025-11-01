;; title: value-per-notification-calculator
;; version: 1.0.0
;; summary: Converts push alerts into monthly burn rate
;; description: A smart contract that tracks notifications, calculates their value,
;;              and determines the monthly cost associated with subscription alerts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-already-exists (err u204))

;; Default values
(define-constant default-notification-value u10) ;; microstacks
(define-constant high-frequency-threshold u100)
(define-constant days-per-month u30)
(define-constant max-notifications-per-day u50)

;; Data Variables
(define-data-var total-notifications-tracked uint u0)
(define-data-var global-average-value uint u15)
(define-data-var total-services uint u0)

;; Data Maps
(define-map notification-services
  { user: principal, service-id: uint }
  {
    service-name: (string-ascii 64),
    subscription-cost: uint,
    registration-date: uint,
    total-notifications: uint,
    notification-value: uint,
    status: (string-ascii 20),
    last-notification-date: uint
  }
)

(define-map notification-events
  { user: principal, service-id: uint, event-id: uint }
  {
    notification-date: uint,
    notification-type: (string-ascii 32),
    value-assigned: uint,
    engagement-score: uint
  }
)

(define-map user-service-count
  { user: principal }
  { count: uint }
)

(define-map monthly-statistics
  { user: principal, month: uint }
  {
    total-notifications: uint,
    total-cost: uint,
    average-value: uint,
    roi-percentage: uint
  }
)

(define-map user-notification-count
  { user: principal, service-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (calculate-notification-value
    (subscription-cost uint)
    (total-notifications uint)
    (engagement-score uint)
  )
  (if (is-eq total-notifications u0)
    default-notification-value
    (let
      (
        (base-value (/ subscription-cost total-notifications))
        (engagement-multiplier (if (> engagement-score u50) u2 u1))
      )
      (/ (* base-value engagement-multiplier) u100)
    )
  )
)

(define-private (calculate-monthly-burn-rate
    (notification-count uint)
    (average-value uint)
  )
  (let
    (
      (daily-notifications (/ notification-count days-per-month))
      (daily-cost (* daily-notifications average-value))
    )
    (* daily-cost days-per-month)
  )
)

(define-private (calculate-roi
    (total-cost uint)
    (total-notifications uint)
    (engagement uint)
  )
  (if (is-eq total-cost u0)
    u0
    (let
      (
        (value-generated (* total-notifications engagement))
        (roi-ratio (/ (* value-generated u100) total-cost))
      )
      roi-ratio
    )
  )
)

(define-private (get-user-service-count-internal (user principal))
  (default-to u0
    (get count (map-get? user-service-count { user: user }))
  )
)

(define-private (get-notification-count-internal (user principal) (service-id uint))
  (default-to u0
    (get count (map-get? user-notification-count { user: user, service-id: service-id }))
  )
)

;; Public Functions
(define-public (register-service
    (service-name (string-ascii 64))
    (subscription-cost uint)
    (registration-date uint)
  )
  (let
    (
      (user tx-sender)
      (current-count (get-user-service-count-internal user))
      (service-id (+ current-count u1))
    )
    (asserts! (> subscription-cost u0) err-invalid-input)
    (asserts!
      (is-none (map-get? notification-services { user: user, service-id: service-id }))
      err-already-exists
    )
    
    (map-set notification-services
      { user: user, service-id: service-id }
      {
        service-name: service-name,
        subscription-cost: subscription-cost,
        registration-date: registration-date,
        total-notifications: u0,
        notification-value: default-notification-value,
        status: "active",
        last-notification-date: u0
      }
    )
    
    (map-set user-service-count
      { user: user }
      { count: service-id }
    )
    
    (var-set total-services (+ (var-get total-services) u1))
    (ok service-id)
  )
)

(define-public (register-notification
    (service-id uint)
    (notification-date uint)
    (notification-type (string-ascii 32))
    (engagement-score uint)
  )
  (let
    (
      (user tx-sender)
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
      (event-count (get-notification-count-internal user service-id))
      (event-id (+ event-count u1))
      (new-total (+ (get total-notifications service) u1))
      (new-value (calculate-notification-value
        (get subscription-cost service)
        new-total
        engagement-score
      ))
    )
    (asserts! (<= engagement-score u100) err-invalid-input)
    
    ;; Update notification event
    (map-set notification-events
      { user: user, service-id: service-id, event-id: event-id }
      {
        notification-date: notification-date,
        notification-type: notification-type,
        value-assigned: new-value,
        engagement-score: engagement-score
      }
    )
    
    ;; Update service
    (map-set notification-services
      { user: user, service-id: service-id }
      (merge service {
        total-notifications: new-total,
        notification-value: new-value,
        last-notification-date: notification-date
      })
    )
    
    ;; Update event count
    (map-set user-notification-count
      { user: user, service-id: service-id }
      { count: event-id }
    )
    
    (var-set total-notifications-tracked (+ (var-get total-notifications-tracked) u1))
    (ok event-id)
  )
)

(define-public (update-service-status
    (service-id uint)
    (new-status (string-ascii 20))
  )
  (let
    (
      (user tx-sender)
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
    )
    (map-set notification-services
      { user: user, service-id: service-id }
      (merge service { status: new-status })
    )
    (ok true)
  )
)

(define-public (record-monthly-stats
    (month uint)
    (total-notifications uint)
    (total-cost uint)
  )
  (let
    (
      (user tx-sender)
      (average-val (if (is-eq total-notifications u0) u0 (/ total-cost total-notifications)))
      (roi (calculate-roi total-cost total-notifications u50))
    )
    (map-set monthly-statistics
      { user: user, month: month }
      {
        total-notifications: total-notifications,
        total-cost: total-cost,
        average-value: average-val,
        roi-percentage: roi
      }
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-service (user principal) (service-id uint))
  (ok (map-get? notification-services { user: user, service-id: service-id }))
)

(define-read-only (get-notification-event (user principal) (service-id uint) (event-id uint))
  (ok (map-get? notification-events { user: user, service-id: service-id, event-id: event-id }))
)

(define-read-only (calculate-value-per-notification (user principal) (service-id uint))
  (let
    (
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
    )
    (ok (get notification-value service))
  )
)

(define-read-only (get-monthly-burn-rate (user principal) (service-id uint))
  (let
    (
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
      (total-notifs (get total-notifications service))
      (avg-value (get notification-value service))
    )
    (ok (calculate-monthly-burn-rate total-notifs avg-value))
  )
)

(define-read-only (analyze-roi (user principal) (service-id uint))
  (let
    (
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
      (cost (get subscription-cost service))
      (notifications (get total-notifications service))
    )
    (ok (calculate-roi cost notifications u50))
  )
)

(define-read-only (get-notification-stats (user principal) (service-id uint))
  (let
    (
      (service (unwrap! (map-get? notification-services { user: user, service-id: service-id }) err-not-found))
      (event-count (get-notification-count-internal user service-id))
    )
    (ok {
      total-notifications: (get total-notifications service),
      total-events: event-count,
      average-value: (get notification-value service),
      last-notification: (get last-notification-date service)
    })
  )
)

(define-read-only (get-monthly-statistics (user principal) (month uint))
  (ok (map-get? monthly-statistics { user: user, month: month }))
)

(define-read-only (get-user-service-count (user principal))
  (ok (get-user-service-count-internal user))
)

(define-read-only (get-total-services)
  (ok (var-get total-services))
)

(define-read-only (get-total-notifications-tracked)
  (ok (var-get total-notifications-tracked))
)

(define-read-only (get-global-average-value)
  (ok (var-get global-average-value))
)

