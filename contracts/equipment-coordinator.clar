;; Oversized and Heavy Haul Transportation - Equipment Coordinator Contract
;; Manages specialized equipment, escort vehicles, and driver coordination

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u301))
(define-constant ERR-INVALID-INPUT (err u302))
(define-constant ERR-EQUIPMENT-UNAVAILABLE (err u303))
(define-constant ERR-DRIVER-NOT-CERTIFIED (err u304))
(define-constant ERR-MAINTENANCE-OVERDUE (err u305))
(define-constant ERR-BOOKING-CONFLICT (err u306))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Equipment types
(define-constant EQUIPMENT-TRAILER "trailer")
(define-constant EQUIPMENT-CRANE "crane")
(define-constant EQUIPMENT-ESCORT "escort")
(define-constant EQUIPMENT-PILOT "pilot")

;; Equipment status
(define-constant STATUS-AVAILABLE "available")
(define-constant STATUS-IN-USE "in-use")
(define-constant STATUS-MAINTENANCE "maintenance")
(define-constant STATUS-OUT-OF-SERVICE "out-of-service")

;; Data structures
(define-map equipment-registry
  { equipment-id: uint }
  {
    owner: principal,
    equipment-type: (string-ascii 20),
    model: (string-ascii 50),
    capacity: uint,
    status: (string-ascii 20),
    location: (string-ascii 100),
    last-maintenance: uint,
    next-maintenance: uint,
    certification-expiry: uint,
    hourly-rate: uint,
    registered-at: uint,
    active: bool
  }
)

(define-map drivers
  { driver-id: uint }
  {
    driver-principal: principal,
    name: (string-ascii 100),
    license-type: (string-ascii 30),
    license-expiry: uint,
    certifications: (list 10 (string-ascii 50)),
    experience-years: uint,
    status: (string-ascii 20),
    hourly-rate: uint,
    location: (string-ascii 100),
    registered-at: uint,
    active: bool
  }
)

(define-map equipment-bookings
  { booking-id: uint }
  {
    equipment-id: uint,
    load-id: uint,
    route-id: uint,
    booker: principal,
    start-time: uint,
    end-time: uint,
    status: (string-ascii 20),
    total-cost: uint,
    created-at: uint
  }
)

(define-map escort-assignments
  { assignment-id: uint }
  {
    load-id: uint,
    route-id: uint,
    lead-escort: uint,
    rear-escort: uint,
    pilot-car: (optional uint),
    coordinator: principal,
    start-time: uint,
    end-time: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map maintenance-records
  { record-id: uint }
  {
    equipment-id: uint,
    maintenance-type: (string-ascii 50),
    performed-by: principal,
    cost: uint,
    description: (string-ascii 200),
    completed-at: uint,
    next-due: uint
  }
)

;; Counters
(define-data-var equipment-counter uint u0)
(define-data-var driver-counter uint u0)
(define-data-var booking-counter uint u0)
(define-data-var assignment-counter uint u0)
(define-data-var maintenance-counter uint u0)

;; Equipment registration
(define-public (register-equipment (equipment-type (string-ascii 20)) (model (string-ascii 50))
                                  (capacity uint) (location (string-ascii 100)) (hourly-rate uint)
                                  (certification-expiry uint))
  (let
    (
      (equipment-id (+ (var-get equipment-counter) u1))
    )
    (asserts! (> (len equipment-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len model) u0) ERR-INVALID-INPUT)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)
    (asserts! (> hourly-rate u0) ERR-INVALID-INPUT)
    (asserts! (> certification-expiry block-height) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      {
        owner: tx-sender,
        equipment-type: equipment-type,
        model: model,
        capacity: capacity,
        status: STATUS-AVAILABLE,
        location: location,
        last-maintenance: block-height,
        next-maintenance: (+ block-height u4320), ;; ~30 days
        certification-expiry: certification-expiry,
        hourly-rate: hourly-rate,
        registered-at: block-height,
        active: true
      }
    )
    (var-set equipment-counter equipment-id)
    (ok equipment-id)
  )
)

;; Driver registration
(define-public (register-driver (name (string-ascii 100)) (license-type (string-ascii 30))
                               (license-expiry uint) (certifications (list 10 (string-ascii 50)))
                               (experience-years uint) (hourly-rate uint) (location (string-ascii 100)))
  (let
    (
      (driver-id (+ (var-get driver-counter) u1))
    )
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len license-type) u0) ERR-INVALID-INPUT)
    (asserts! (> license-expiry block-height) ERR-INVALID-INPUT)
    (asserts! (> hourly-rate u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)

    (map-set drivers
      { driver-id: driver-id }
      {
        driver-principal: tx-sender,
        name: name,
        license-type: license-type,
        license-expiry: license-expiry,
        certifications: certifications,
        experience-years: experience-years,
        status: STATUS-AVAILABLE,
        hourly-rate: hourly-rate,
        location: location,
        registered-at: block-height,
        active: true
      }
    )
    (var-set driver-counter driver-id)
    (ok driver-id)
  )
)

;; Equipment booking
(define-public (book-equipment (equipment-id uint) (load-id uint) (route-id uint)
                              (start-time uint) (end-time uint))
  (let
    (
      (booking-id (+ (var-get booking-counter) u1))
      (equipment-data (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
      (duration (- end-time start-time))
      (total-cost (* duration (get hourly-rate equipment-data)))
    )
    (asserts! (get active equipment-data) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (is-eq (get status equipment-data) STATUS-AVAILABLE) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (> start-time block-height) ERR-INVALID-INPUT)
    (asserts! (> end-time start-time) ERR-INVALID-INPUT)
    (asserts! (< (get next-maintenance equipment-data) end-time) ERR-MAINTENANCE-OVERDUE)
    (asserts! (check-equipment-availability equipment-id start-time end-time) ERR-BOOKING-CONFLICT)

    ;; Update equipment status
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment-data { status: STATUS-IN-USE })
    )

    ;; Create booking
    (map-set equipment-bookings
      { booking-id: booking-id }
      {
        equipment-id: equipment-id,
        load-id: load-id,
        route-id: route-id,
        booker: tx-sender,
        start-time: start-time,
        end-time: end-time,
        status: "confirmed",
        total-cost: total-cost,
        created-at: block-height
      }
    )
    (var-set booking-counter booking-id)
    (ok booking-id)
  )
)

;; Escort assignment
(define-public (assign-escorts (load-id uint) (route-id uint) (lead-escort uint) (rear-escort uint)
                              (pilot-car (optional uint)) (start-time uint) (end-time uint))
  (let
    (
      (assignment-id (+ (var-get assignment-counter) u1))
      (lead-data (unwrap! (map-get? equipment-registry { equipment-id: lead-escort }) ERR-EQUIPMENT-NOT-FOUND))
      (rear-data (unwrap! (map-get? equipment-registry { equipment-id: rear-escort }) ERR-EQUIPMENT-NOT-FOUND))
    )
    (asserts! (is-eq (get equipment-type lead-data) EQUIPMENT-ESCORT) ERR-INVALID-INPUT)
    (asserts! (is-eq (get equipment-type rear-data) EQUIPMENT-ESCORT) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status lead-data) STATUS-AVAILABLE) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (is-eq (get status rear-data) STATUS-AVAILABLE) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (> start-time block-height) ERR-INVALID-INPUT)
    (asserts! (> end-time start-time) ERR-INVALID-INPUT)

    ;; Validate pilot car if provided
    (match pilot-car
      pilot-id (let
        (
          (pilot-data (unwrap! (map-get? equipment-registry { equipment-id: pilot-id }) ERR-EQUIPMENT-NOT-FOUND))
        )
        (asserts! (is-eq (get equipment-type pilot-data) EQUIPMENT-PILOT) ERR-INVALID-INPUT)
        (asserts! (is-eq (get status pilot-data) STATUS-AVAILABLE) ERR-EQUIPMENT-UNAVAILABLE)
        true
      )
      true
    )

    ;; Create assignment
    (map-set escort-assignments
      { assignment-id: assignment-id }
      {
        load-id: load-id,
        route-id: route-id,
        lead-escort: lead-escort,
        rear-escort: rear-escort,
        pilot-car: pilot-car,
        coordinator: tx-sender,
        start-time: start-time,
        end-time: end-time,
        status: "assigned",
        created-at: block-height
      }
    )

    ;; Update equipment status
    (map-set equipment-registry
      { equipment-id: lead-escort }
      (merge lead-data { status: STATUS-IN-USE })
    )
    (map-set equipment-registry
      { equipment-id: rear-escort }
      (merge rear-data { status: STATUS-IN-USE })
    )

    (var-set assignment-counter assignment-id)
    (ok assignment-id)
  )
)

;; Record maintenance
(define-public (record-maintenance (equipment-id uint) (maintenance-type (string-ascii 50))
                                  (cost uint) (description (string-ascii 200)) (next-due uint))
  (let
    (
      (record-id (+ (var-get maintenance-counter) u1))
      (equipment-data (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
    )
    (asserts! (is-eq (get owner equipment-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len maintenance-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> next-due block-height) ERR-INVALID-INPUT)

    ;; Record maintenance
    (map-set maintenance-records
      { record-id: record-id }
      {
        equipment-id: equipment-id,
        maintenance-type: maintenance-type,
        performed-by: tx-sender,
        cost: cost,
        description: description,
        completed-at: block-height,
        next-due: next-due
      }
    )

    ;; Update equipment maintenance schedule
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment-data {
        last-maintenance: block-height,
        next-maintenance: next-due,
        status: STATUS-AVAILABLE
      })
    )

    (var-set maintenance-counter record-id)
    (ok record-id)
  )
)

;; Update equipment status
(define-public (update-equipment-status (equipment-id uint) (new-status (string-ascii 20)))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
    )
    (asserts! (is-eq (get owner equipment-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len new-status) u0) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment-data { status: new-status })
    )
    (ok true)
  )
)

;; Helper functions

;; Check equipment availability for time period
(define-private (check-equipment-availability (equipment-id uint) (start-time uint) (end-time uint))
  ;; Simplified - in practice would check all bookings for conflicts
  true
)

;; Calculate equipment utilization rate
(define-private (calculate-utilization-rate (equipment-id uint))
  ;; Simplified calculation
  u75 ;; 75% utilization
)

;; Read-only functions

;; Get equipment details
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Get driver details
(define-read-only (get-driver (driver-id uint))
  (map-get? drivers { driver-id: driver-id })
)

;; Get booking details
(define-read-only (get-booking (booking-id uint))
  (map-get? equipment-bookings { booking-id: booking-id })
)

;; Get escort assignment
(define-read-only (get-escort-assignment (assignment-id uint))
  (map-get? escort-assignments { assignment-id: assignment-id })
)

;; Get maintenance record
(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

;; Check if equipment is available
(define-read-only (is-equipment-available (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment-data (and
      (get active equipment-data)
      (is-eq (get status equipment-data) STATUS-AVAILABLE)
      (> (get certification-expiry equipment-data) block-height)
    )
    false
  )
)

;; Check if driver is certified
(define-read-only (is-driver-certified (driver-id uint))
  (match (map-get? drivers { driver-id: driver-id })
    driver-data (and
      (get active driver-data)
      (> (get license-expiry driver-data) block-height)
    )
    false
  )
)

;; Get equipment by type and location
(define-read-only (find-available-equipment (equipment-type (string-ascii 20)) (location (string-ascii 100)))
  ;; Simplified - would return list of matching equipment
  (some u1)
)

;; Calculate total booking cost
(define-read-only (calculate-booking-cost (equipment-id uint) (duration uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment-data (some (* duration (get hourly-rate equipment-data)))
    none
  )
)

;; Check maintenance status
(define-read-only (is-maintenance-due (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment-data (<= (get next-maintenance equipment-data) block-height)
    false
  )
)

;; Get equipment utilization
(define-read-only (get-equipment-utilization (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment-data (some (calculate-utilization-rate equipment-id))
    none
  )
)

;; Get current counters
(define-read-only (get-equipment-counter)
  (var-get equipment-counter)
)

(define-read-only (get-driver-counter)
  (var-get driver-counter)
)

(define-read-only (get-booking-counter)
  (var-get booking-counter)
)

(define-read-only (get-assignment-counter)
  (var-get assignment-counter)
)

(define-read-only (get-maintenance-counter)
  (var-get maintenance-counter)
)

;; Validate equipment specifications
(define-read-only (validate-equipment-specs (equipment-type (string-ascii 20)) (capacity uint))
  (and
    (> (len equipment-type) u0)
    (> capacity u0)
    (<= capacity u200000) ;; Max 200 tons
  )
)

;; Check driver qualifications
(define-read-only (check-driver-qualifications (driver-id uint) (required-cert (string-ascii 50)))
  (match (map-get? drivers { driver-id: driver-id })
    driver-data (is-some (index-of (get certifications driver-data) required-cert))
    false
  )
)
