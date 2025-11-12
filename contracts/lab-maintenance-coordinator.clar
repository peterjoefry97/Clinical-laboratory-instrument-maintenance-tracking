;; Lab Maintenance Coordinator Contract
;; Manages equipment maintenance scheduling, service documentation, performance tracking, 
;; repair coordination, and ensures analytical reliability for clinical laboratory instruments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-data (err u105))

;; Equipment status codes
(define-constant status-operational u1)
(define-constant status-under-maintenance u2)
(define-constant status-out-of-service u3)
(define-constant status-decommissioned u4)

;; Maintenance types
(define-constant maintenance-preventive u1)
(define-constant maintenance-calibration u2)
(define-constant maintenance-validation u3)
(define-constant maintenance-corrective u4)

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Repair status codes
(define-constant repair-pending u1)
(define-constant repair-in-progress u2)
(define-constant repair-completed u3)
(define-constant repair-cancelled u4)

;; Data Variables
(define-data-var equipment-id-nonce uint u0)
(define-data-var service-id-nonce uint u0)
(define-data-var repair-id-nonce uint u0)
(define-data-var performance-id-nonce uint u0)

;; Data Maps

;; Equipment Registry
(define-map equipment
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    manufacturer: (string-ascii 50),
    model: (string-ascii 50),
    serial-number: (string-ascii 50),
    department: (string-ascii 50),
    installation-date: uint,
    criticality-level: uint,
    status: uint,
    owner: principal,
    created-at: uint
  }
)

;; Maintenance Schedules
(define-map maintenance-schedule
  { equipment-id: uint }
  {
    maintenance-type: uint,
    frequency-days: uint,
    last-performed: uint,
    next-due: uint,
    assigned-technician: principal,
    is-active: bool
  }
)

;; Service Records
(define-map service-records
  { service-id: uint }
  {
    equipment-id: uint,
    service-date: uint,
    service-type: uint,
    technician: principal,
    actions-performed: (string-ascii 500),
    parts-replaced: (string-ascii 200),
    duration-minutes: uint,
    post-service-status: uint,
    recorded-by: principal
  }
)

;; Performance Logs
(define-map performance-logs
  { performance-id: uint }
  {
    equipment-id: uint,
    log-date: uint,
    metric-type: (string-ascii 50),
    measured-value: uint,
    min-acceptable: uint,
    max-acceptable: uint,
    passed: bool,
    corrective-action: (string-ascii 200),
    logged-by: principal
  }
)

;; Repair Requests
(define-map repair-requests
  { repair-id: uint }
  {
    equipment-id: uint,
    issue-description: (string-ascii 500),
    priority: uint,
    request-date: uint,
    requested-by: principal,
    assigned-provider: (optional principal),
    repair-status: uint,
    completion-date: (optional uint),
    estimated-cost: uint,
    actual-cost: uint
  }
)

;; Authorization mapping for technicians and coordinators
(define-map authorized-users
  { user: principal }
  { authorized: bool, role: (string-ascii 20) }
)

;; Equipment service history tracking
(define-map equipment-service-history
  { equipment-id: uint, service-id: uint }
  { recorded: bool }
)

;; Equipment performance history tracking
(define-map equipment-performance-history
  { equipment-id: uint, performance-id: uint }
  { recorded: bool }
)

;; Read-only functions

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-maintenance-schedule (equipment-id uint))
  (map-get? maintenance-schedule { equipment-id: equipment-id })
)

(define-read-only (get-service-record (service-id uint))
  (map-get? service-records { service-id: service-id })
)

(define-read-only (get-performance-log (performance-id uint))
  (map-get? performance-logs { performance-id: performance-id })
)

(define-read-only (get-repair-request (repair-id uint))
  (map-get? repair-requests { repair-id: repair-id })
)

(define-read-only (is-authorized (user principal))
  (default-to false (get authorized (map-get? authorized-users { user: user })))
)

(define-read-only (get-user-role (user principal))
  (get role (map-get? authorized-users { user: user }))
)

(define-read-only (get-equipment-id-nonce)
  (var-get equipment-id-nonce)
)

(define-read-only (get-service-id-nonce)
  (var-get service-id-nonce)
)

(define-read-only (get-repair-id-nonce)
  (var-get repair-id-nonce)
)

(define-read-only (get-performance-id-nonce)
  (var-get performance-id-nonce)
)

;; Private functions

(define-private (is-owner-or-authorized)
  (or (is-eq tx-sender contract-owner) (is-authorized tx-sender))
)

;; Public functions

;; Authorization management
(define-public (authorize-user (user principal) (role (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-users
      { user: user }
      { authorized: true, role: role }
    ))
  )
)

(define-public (revoke-authorization (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-users
      { user: user }
      { authorized: false, role: "" }
    ))
  )
)

;; Equipment management
(define-public (register-equipment
  (name (string-ascii 100))
  (manufacturer (string-ascii 50))
  (model (string-ascii 50))
  (serial-number (string-ascii 50))
  (department (string-ascii 50))
  (installation-date uint)
  (criticality-level uint)
)
  (let
    (
      (equipment-id (+ (var-get equipment-id-nonce) u1))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (asserts! (> criticality-level u0) err-invalid-data)
    (asserts! (<= criticality-level u5) err-invalid-data)
    (map-set equipment
      { equipment-id: equipment-id }
      {
        name: name,
        manufacturer: manufacturer,
        model: model,
        serial-number: serial-number,
        department: department,
        installation-date: installation-date,
        criticality-level: criticality-level,
        status: status-operational,
        owner: tx-sender,
        created-at: block-height
      }
    )
    (var-set equipment-id-nonce equipment-id)
    (ok equipment-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status uint))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (asserts! (or (is-eq new-status status-operational)
                  (is-eq new-status status-under-maintenance)
                  (is-eq new-status status-out-of-service)
                  (is-eq new-status status-decommissioned)) err-invalid-status)
    (ok (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { status: new-status })
    ))
  )
)

;; Maintenance scheduling
(define-public (create-maintenance-schedule
  (equipment-id uint)
  (maintenance-type uint)
  (frequency-days uint)
  (assigned-technician principal)
)
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (asserts! (or (is-eq maintenance-type maintenance-preventive)
                  (is-eq maintenance-type maintenance-calibration)
                  (is-eq maintenance-type maintenance-validation)
                  (is-eq maintenance-type maintenance-corrective)) err-invalid-data)
    (ok (map-set maintenance-schedule
      { equipment-id: equipment-id }
      {
        maintenance-type: maintenance-type,
        frequency-days: frequency-days,
        last-performed: block-height,
        next-due: (+ block-height frequency-days),
        assigned-technician: assigned-technician,
        is-active: true
      }
    ))
  )
)

(define-public (update-maintenance-schedule
  (equipment-id uint)
  (frequency-days uint)
  (assigned-technician principal)
)
  (let
    (
      (schedule-data (unwrap! (map-get? maintenance-schedule { equipment-id: equipment-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (ok (map-set maintenance-schedule
      { equipment-id: equipment-id }
      (merge schedule-data {
        frequency-days: frequency-days,
        assigned-technician: assigned-technician,
        next-due: (+ (get last-performed schedule-data) frequency-days)
      })
    ))
  )
)

;; Service documentation
(define-public (document-service
  (equipment-id uint)
  (service-type uint)
  (actions-performed (string-ascii 500))
  (parts-replaced (string-ascii 200))
  (duration-minutes uint)
  (post-service-status uint)
)
  (let
    (
      (service-id (+ (var-get service-id-nonce) u1))
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
      (schedule-data (map-get? maintenance-schedule { equipment-id: equipment-id }))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (map-set service-records
      { service-id: service-id }
      {
        equipment-id: equipment-id,
        service-date: block-height,
        service-type: service-type,
        technician: tx-sender,
        actions-performed: actions-performed,
        parts-replaced: parts-replaced,
        duration-minutes: duration-minutes,
        post-service-status: post-service-status,
        recorded-by: tx-sender
      }
    )
    (map-set equipment-service-history
      { equipment-id: equipment-id, service-id: service-id }
      { recorded: true }
    )
    ;; Update maintenance schedule if exists
    (match schedule-data
      schedule
      (map-set maintenance-schedule
        { equipment-id: equipment-id }
        (merge schedule {
          last-performed: block-height,
          next-due: (+ block-height (get frequency-days schedule))
        })
      )
      true
    )
    ;; Update equipment status
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { status: post-service-status })
    )
    (var-set service-id-nonce service-id)
    (ok service-id)
  )
)

;; Performance monitoring
(define-public (log-performance
  (equipment-id uint)
  (metric-type (string-ascii 50))
  (measured-value uint)
  (min-acceptable uint)
  (max-acceptable uint)
  (corrective-action (string-ascii 200))
)
  (let
    (
      (performance-id (+ (var-get performance-id-nonce) u1))
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
      (passed (and (>= measured-value min-acceptable) (<= measured-value max-acceptable)))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (map-set performance-logs
      { performance-id: performance-id }
      {
        equipment-id: equipment-id,
        log-date: block-height,
        metric-type: metric-type,
        measured-value: measured-value,
        min-acceptable: min-acceptable,
        max-acceptable: max-acceptable,
        passed: passed,
        corrective-action: corrective-action,
        logged-by: tx-sender
      }
    )
    (map-set equipment-performance-history
      { equipment-id: equipment-id, performance-id: performance-id }
      { recorded: true }
    )
    (var-set performance-id-nonce performance-id)
    (ok performance-id)
  )
)

;; Repair coordination
(define-public (create-repair-request
  (equipment-id uint)
  (issue-description (string-ascii 500))
  (priority uint)
  (estimated-cost uint)
)
  (let
    (
      (repair-id (+ (var-get repair-id-nonce) u1))
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (asserts! (or (is-eq priority priority-low)
                  (is-eq priority priority-medium)
                  (is-eq priority priority-high)
                  (is-eq priority priority-critical)) err-invalid-data)
    (map-set repair-requests
      { repair-id: repair-id }
      {
        equipment-id: equipment-id,
        issue-description: issue-description,
        priority: priority,
        request-date: block-height,
        requested-by: tx-sender,
        assigned-provider: none,
        repair-status: repair-pending,
        completion-date: none,
        estimated-cost: estimated-cost,
        actual-cost: u0
      }
    )
    ;; Update equipment status to out-of-service if critical
    (if (is-eq priority priority-critical)
      (map-set equipment
        { equipment-id: equipment-id }
        (merge equipment-data { status: status-out-of-service })
      )
      true
    )
    (var-set repair-id-nonce repair-id)
    (ok repair-id)
  )
)

(define-public (assign-repair-provider (repair-id uint) (provider principal))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (ok (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data {
        assigned-provider: (some provider),
        repair-status: repair-in-progress
      })
    ))
  )
)

(define-public (complete-repair (repair-id uint) (actual-cost uint))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
      (equipment-data (unwrap! (map-get? equipment { equipment-id: (get equipment-id repair-data) }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (asserts! (is-eq (get repair-status repair-data) repair-in-progress) err-invalid-status)
    (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data {
        repair-status: repair-completed,
        completion-date: (some block-height),
        actual-cost: actual-cost
      })
    )
    ;; Update equipment status back to operational
    (ok (map-set equipment
      { equipment-id: (get equipment-id repair-data) }
      (merge equipment-data { status: status-operational })
    ))
  )
)

(define-public (cancel-repair (repair-id uint))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
    )
    (asserts! (is-owner-or-authorized) err-unauthorized)
    (ok (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data { repair-status: repair-cancelled })
    ))
  )
)


;; title: lab-maintenance-coordinator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

