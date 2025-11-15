;; Drug Take-Back Event Coordinator Smart Contract
;; Manages pharmaceutical collection events, volunteers, and disposal tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-event-full (err u105))
(define-constant err-invalid-quantity (err u106))
(define-constant err-event-not-active (err u107))
(define-constant err-already-assigned (err u108))

;; Event status constants
(define-constant status-planned u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var event-counter uint u0)
(define-data-var volunteer-counter uint u0)
(define-data-var collection-counter uint u0)
(define-data-var total-collected-weight uint u0)

;; Data Maps
(define-map events
  uint
  {
    organizer: principal,
    location: (string-ascii 100),
    event-date: uint,
    capacity: uint,
    status: uint,
    total-weight-collected: uint,
    volunteer-count: uint,
    disposal-facility: (optional (string-ascii 100)),
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map volunteers
  uint
  {
    wallet: principal,
    name: (string-ascii 50),
    contact: (string-ascii 100),
    training-completed: bool,
    events-participated: uint,
    total-hours: uint,
    registered-at: uint,
    active: bool
  }
)

(define-map volunteer-assignments
  { event-id: uint, volunteer-id: uint }
  {
    assigned-at: uint,
    hours-worked: uint,
    checked-in: bool
  }
)

(define-map collections
  uint
  {
    event-id: uint,
    recorded-by: principal,
    weight-collected: uint,
    medication-type: (string-ascii 50),
    recorded-at: uint,
    disposal-method: (string-ascii 100)
  }
)

(define-map volunteer-lookup
  principal
  uint
)

(define-map event-collections-count
  uint
  uint
)

;; Private Functions
(define-private (is-event-organizer (event-id uint) (caller principal))
  (match (map-get? events event-id)
    event (is-eq (get organizer event) caller)
    false
  )
)

;; Public Functions

;; Create a new drug take-back event
(define-public (create-event (location (string-ascii 100)) (event-date uint) (capacity uint))
  (let
    (
      (new-event-id (+ (var-get event-counter) u1))
    )
    (asserts! (> capacity u0) err-invalid-quantity)
    (map-set events new-event-id
      {
        organizer: tx-sender,
        location: location,
        event-date: event-date,
        capacity: capacity,
        status: status-planned,
        total-weight-collected: u0,
        volunteer-count: u0,
        disposal-facility: none,
        created-at: block-height,
        completed-at: none
      }
    )
    (var-set event-counter new-event-id)
    (ok new-event-id)
  )
)

;; Register a new volunteer
(define-public (register-volunteer (name (string-ascii 50)) (contact (string-ascii 100)))
  (let
    (
      (new-volunteer-id (+ (var-get volunteer-counter) u1))
    )
    (asserts! (is-none (map-get? volunteer-lookup tx-sender)) err-already-exists)
    (map-set volunteers new-volunteer-id
      {
        wallet: tx-sender,
        name: name,
        contact: contact,
        training-completed: false,
        events-participated: u0,
        total-hours: u0,
        registered-at: block-height,
        active: true
      }
    )
    (map-set volunteer-lookup tx-sender new-volunteer-id)
    (var-set volunteer-counter new-volunteer-id)
    (ok new-volunteer-id)
  )
)

;; Update volunteer training status
(define-public (complete-training (volunteer-id uint))
  (let
    (
      (volunteer (unwrap! (map-get? volunteers volunteer-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get wallet volunteer))) err-unauthorized)
    (map-set volunteers volunteer-id
      (merge volunteer { training-completed: true })
    )
    (ok true)
  )
)

;; Assign volunteer to an event
(define-public (assign-volunteer (event-id uint) (volunteer-id uint))
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
      (volunteer (unwrap! (map-get? volunteers volunteer-id) err-not-found))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status event) status-planned) err-invalid-status)
    (asserts! (get active volunteer) err-unauthorized)
    (asserts! (is-none (map-get? volunteer-assignments { event-id: event-id, volunteer-id: volunteer-id })) err-already-assigned)
    
    (map-set volunteer-assignments 
      { event-id: event-id, volunteer-id: volunteer-id }
      {
        assigned-at: block-height,
        hours-worked: u0,
        checked-in: false
      }
    )
    (map-set events event-id
      (merge event { volunteer-count: (+ (get volunteer-count event) u1) })
    )
    (ok true)
  )
)

;; Volunteer check-in for event
(define-public (volunteer-check-in (event-id uint))
  (let
    (
      (volunteer-id (unwrap! (map-get? volunteer-lookup tx-sender) err-not-found))
      (assignment (unwrap! (map-get? volunteer-assignments { event-id: event-id, volunteer-id: volunteer-id }) err-not-found))
      (event (unwrap! (map-get? events event-id) err-not-found))
    )
    (asserts! (is-eq (get status event) status-active) err-event-not-active)
    (map-set volunteer-assignments
      { event-id: event-id, volunteer-id: volunteer-id }
      (merge assignment { checked-in: true })
    )
    (ok true)
  )
)

;; Activate an event
(define-public (activate-event (event-id uint))
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status event) status-planned) err-invalid-status)
    (map-set events event-id
      (merge event { status: status-active })
    )
    (ok true)
  )
)

;; Record medication collection
(define-public (record-collection 
  (event-id uint) 
  (weight uint) 
  (medication-type (string-ascii 50))
  (disposal-method (string-ascii 100))
)
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
      (new-collection-id (+ (var-get collection-counter) u1))
      (current-count (default-to u0 (map-get? event-collections-count event-id)))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status event) status-active) err-event-not-active)
    (asserts! (> weight u0) err-invalid-quantity)
    
    (map-set collections new-collection-id
      {
        event-id: event-id,
        recorded-by: tx-sender,
        weight-collected: weight,
        medication-type: medication-type,
        recorded-at: block-height,
        disposal-method: disposal-method
      }
    )
    (map-set events event-id
      (merge event { total-weight-collected: (+ (get total-weight-collected event) weight) })
    )
    (map-set event-collections-count event-id (+ current-count u1))
    (var-set collection-counter new-collection-id)
    (var-set total-collected-weight (+ (var-get total-collected-weight) weight))
    (ok new-collection-id)
  )
)

;; Complete event with disposal documentation
(define-public (complete-event (event-id uint) (disposal-facility (string-ascii 100)))
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status event) status-active) err-invalid-status)
    (map-set events event-id
      (merge event { 
        status: status-completed,
        disposal-facility: (some disposal-facility),
        completed-at: (some block-height)
      })
    )
    (ok true)
  )
)

;; Cancel event
(define-public (cancel-event (event-id uint))
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status event) status-planned) err-invalid-status)
    (map-set events event-id
      (merge event { status: status-cancelled })
    )
    (ok true)
  )
)

;; Update volunteer hours after event
(define-public (update-volunteer-hours (event-id uint) (volunteer-id uint) (hours uint))
  (let
    (
      (event (unwrap! (map-get? events event-id) err-not-found))
      (volunteer (unwrap! (map-get? volunteers volunteer-id) err-not-found))
      (assignment (unwrap! (map-get? volunteer-assignments { event-id: event-id, volunteer-id: volunteer-id }) err-not-found))
    )
    (asserts! (is-event-organizer event-id tx-sender) err-unauthorized)
    (map-set volunteer-assignments
      { event-id: event-id, volunteer-id: volunteer-id }
      (merge assignment { hours-worked: hours })
    )
    (map-set volunteers volunteer-id
      (merge volunteer { 
        total-hours: (+ (get total-hours volunteer) hours),
        events-participated: (+ (get events-participated volunteer) u1)
      })
    )
    (ok true)
  )
)

;; Deactivate volunteer
(define-public (deactivate-volunteer (volunteer-id uint))
  (let
    (
      (volunteer (unwrap! (map-get? volunteers volunteer-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get wallet volunteer))) err-unauthorized)
    (map-set volunteers volunteer-id
      (merge volunteer { active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get event details
(define-read-only (get-event-details (event-id uint))
  (ok (map-get? events event-id))
)

;; Get volunteer information
(define-read-only (get-volunteer-info (volunteer-id uint))
  (ok (map-get? volunteers volunteer-id))
)

;; Get volunteer by wallet
(define-read-only (get-volunteer-by-wallet (wallet principal))
  (match (map-get? volunteer-lookup wallet)
    volunteer-id (ok (map-get? volunteers volunteer-id))
    (ok none)
  )
)

;; Get volunteer assignment
(define-read-only (get-volunteer-assignment (event-id uint) (volunteer-id uint))
  (ok (map-get? volunteer-assignments { event-id: event-id, volunteer-id: volunteer-id }))
)

;; Get collection details
(define-read-only (get-collection-details (collection-id uint))
  (ok (map-get? collections collection-id))
)

;; Get event collection count
(define-read-only (get-event-collection-count (event-id uint))
  (ok (default-to u0 (map-get? event-collections-count event-id)))
)

;; Get total system statistics
(define-read-only (get-system-stats)
  (ok {
    total-events: (var-get event-counter),
    total-volunteers: (var-get volunteer-counter),
    total-collections: (var-get collection-counter),
    total-weight-collected: (var-get total-collected-weight)
  })
)

;; Get current counters
(define-read-only (get-event-counter)
  (ok (var-get event-counter))
)

(define-read-only (get-volunteer-counter)
  (ok (var-get volunteer-counter))
)

(define-read-only (get-collection-counter)
  (ok (var-get collection-counter))
)

(define-read-only (get-total-collected-weight)
  (ok (var-get total-collected-weight))
)


;; title: drug-take-back-event-coordinator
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

